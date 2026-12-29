# Her DEMON, crossed with a succubus (the Sara set; sara_set.gd gates it, sara_body.gd is her face, hair and figure).
# Bad-ass and whimsical, fully covered, every slot doing something small:
#   head   - rose-gold heart earrings that swing as she moves.
#   upper  - a fitted plum satin corset (sweetheart top, criss-cross lacing front and back, boning seams, rose-gold
#            piping) under a cropped black leather jacket (lapels and cuffs piped in rose gold), a dark mock-neck
#            with a fine net under it; leather shoulder caps with three rose-gold studs; a little heart clasp at the
#            neckline whose stone beats like a heart, and a fine chain swaying across her chest between the lapels.
#   lower  - high-waisted plum-black trousers, a studded belt whose heart buckle beats in time with the clasp, a
#            chain swag swaying at her hip, tall laced patent boots with turned cuffs and buckled straps, a tiny heart
#            charm swinging from each cuff, and a slender tail with a heart-shaped spade that sways and, now and
#            then, flicks.
#   crown  - glossy swept-back horns, ridged and curling at the tips; a shimmer creeps up the ridges every few
#            seconds and a rose-gold hoop with a heart charm swings from the left one.
#   wings  - sleek succubus bat wings: fine plum bones with rose-gold rings and claws, the membrane a soft rose-to-
#            violet with heart-shaped spots of light in it that glow one after another.
#   trail  - "sara_hearts": violet-rose flying flames that now and then curl into little hearts (effects.gd).
# Everything that sits on her is measured on the meshes actually worn (rays / their own triangles): the clothes are
# shells copied from the body's own triangles (skinned like it, lifted a hair along the welded normal) and drawn by
# OUTFIT_SHADER from each point's REST position, so they follow every bend exactly. Bits (buckles, chains, charms,
# studs) are built in model space at the rest pose and hung on the bone they ride with. Nothing moves by script:
# swaying, beating, shimmering and the tail are vertex / fragment shader work on TIME (no particles, no instance
# uniforms). Model space: KayKit units, +Z her front, +X her left, feet at 0.
extends RefCounted

const SM = preload("res://scripts/skin_details/skeleton_mage.gd")
const MK = preload("res://scripts/skin_details/mage.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")
const Graphics = preload("res://scripts/graphics.gd")

# Colours as seen (the shaders turn them linear).
const PLUM := Color(0.36, 0.1, 0.32)
const DEEP_PLUM := Color(0.2, 0.05, 0.19)
const LEATHER := Color(0.075, 0.055, 0.075)
const ROSE_GOLD := Color(0.93, 0.64, 0.55)
const ROSE := Color(1.0, 0.45, 0.66)
const VIOLET := Color(0.58, 0.34, 0.92)
const HEART := Color(0.95, 0.16, 0.42)
const SKIN := "#f2dcc8"      # her demon skin: pale, the Wardrobe's "Fair" (Dec 17; was a lilac-rose #e3b7cf) (sara_body.gd reads palette())
const HAIR := "#8f4fd0"      # the purple of her hair, a touch deeper and cooler for the demon

# Bits: the vertex colour's alpha says what a surface is (BITS_SHADER)
const K_GOLD := 1.0
const K_LEATHER := 0.8
const K_GEM := 0.6
const K_SATIN := 0.4
const K_HORN := 0.2

static var _cache := {}


# Colours she wants on her base (sara_set.palette -> sara_body.gd)
static func palette(_role := "demon") -> Dictionary:
	return {"skin": SKIN, "hair": HAIR, "hair_dark": "#3f1f66", "hair_light": "#c79bf2", "lips": "#b8506e", "blush": "#e98aa6",
		"ribbon": "#2a1028", "ribbon_dots": "#f2a08f", "top": "#2a0f28", "trim": "#eea38d", "legs": "#1f0d1f", "boots": "#140a14",
		"soles": "#0d080d"}


# ================================================================ head

static func head(sk: Skeleton3D, att: BoneAttachment3D, _role: String, _bare: bool) -> void:
	var heads: Array = _worn(sk)["head"]
	if heads.is_empty():
		return
	var piv := MK.pivot(sk, att)
	var mi: MeshInstance3D = heads[0]
	var key := "ears|%d" % mi.mesh.get_instance_id()
	if not _cache.has(key):
		_cache[key] = _ear_spots(mi, sk)
	for e in _cache[key]:
		_earring(piv, e)


# Where earrings hang: the bottom of each ear, found on the head's own triangles (the outermost point at ear height,
# then the lowest point of that ear). [] when there are no ears to find (hair over them).
static func _ear_spots(mi: MeshInstance3D, sk: Skeleton3D) -> Array:
	var hy := SM.rest(sk, "head").origin.y
	var verts := PackedVector3Array()
	for s in mi.mesh.get_surface_count():
		for v in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			verts.append(mi.transform * v)
	var out := []
	for side in [1.0, -1.0]:
		var best := Vector3.ZERO
		var far := 0.0
		for v in verts:
			if v.y > hy + 0.2 and v.y < hy + 0.55 and absf(v.z) < 0.16 and v.x * side > far:
				far = v.x * side
				best = v
		if far < 0.3:
			continue
		var low := best
		for v in verts:
			if v.x * side > far - 0.05 and absf(v.z - best.z) < 0.08 and v.y < low.y and v.y > hy + 0.05:
				low = v
		out.append(low + Vector3(-0.012 * side, 0.004, 0.0))
	return out


# A rose-gold earring: a tiny hoop through the lobe, a heart hanging from it, swinging (BITS_SHADER sway)
static func _earring(piv: Node3D, at: Vector3) -> void:
	var node := Node3D.new()
	node.name = "SaraEarring"
	node.position = at
	piv.add_child(node)
	var g := _geo(ROSE_GOLD, K_GOLD)
	SM.tube(g, _ring_pts(Vector3(0, -0.028, 0), 0.028, Vector3.RIGHT, Vector3.UP, 12), 0.0055, 6, true)
	var h := _heart_outline(0.07, 20)
	SM.extrude(g, h, 0.018, Transform3D(Basis(), Vector3(0, -0.098, 0)), 0.005)
	var gem := _geo(HEART, K_GEM)
	SM.extrude(gem, _heart_outline(0.038, 16), 0.02, Transform3D(Basis(), Vector3(0, -0.094, 0)), 0.004)
	_put(node, g, _bits_mat(1, Vector3.RIGHT, 0.32, 2.1))
	_put(node, gem, _bits_mat(1, Vector3.RIGHT, 0.32, 2.1, 0.5))


# ================================================================ upper

static func upper(sk: Skeleton3D, att: BoneAttachment3D, _role: String, bare: bool) -> void:
	var w := _worn(sk)
	var mat := outfit_mat(sk, not bare)
	var wrist := SM.rest(sk, "wrist.l").origin.x
	var no_hands := func(c: Vector3, _n: Vector3, _uv: Vector2) -> bool: return absf(c.x) < wrist + 0.012
	for mi in w["torso"] + w["arms"]:
		_shell(sk, mi, no_hands, mat, "outfit")
	var tm := _surface(w["torso"] + w["arms"])
	if tm == null:
		return
	var piv := MK.pivot(sk, att)
	var lm := landmarks(sk)
	_neck_clasp(piv, tm, lm)
	if not bare:
		_lapel_chain(piv, tm, lm)


# The heart clasp in the dip of the sweetheart neckline: a rose-gold heart, its stone beating
static func _neck_clasp(piv: Node3D, tm: TriangleMesh, lm: Dictionary) -> void:
	var y: float = lm["chest"] + 0.035
	var h := SM.hit(tm, Vector3(0, y, 1.5), Vector3(0, 0, -1))
	if h.is_empty():
		return
	var n: Vector3 = h[1]
	var at: Vector3 = (h[0] as Vector3) + n * (0.009 + 0.012)
	var b := _facing(n)
	var g := _geo(ROSE_GOLD, K_GOLD)
	SM.extrude(g, _heart_outline(0.085, 24), 0.022, Transform3D(b, at), 0.006)
	var gem := _geo(HEART, K_GEM)
	SM.extrude(gem, _heart_outline(0.05, 20), 0.022, Transform3D(b, at + n * 0.007), 0.005)
	_put(piv, g, _bits_mat())
	_put(piv, gem, _bits_mat(0, Vector3.ZERO, 0.0, 0.0, 1.0))


# A fine rose-gold chain swaying across her chest between the jacket's lapels
static func _lapel_chain(piv: Node3D, tm: TriangleMesh, lm: Dictionary) -> void:
	var y: float = lm["chest"] + 0.07
	var ends := []
	for side in [1.0, -1.0]:
		var x: float = _lapel_x(lm, y) * side + 0.008 * side
		var h := SM.hit(tm, Vector3(x, y, 1.5), Vector3(0, 0, -1))
		if h.is_empty():
			return
		ends.append((h[0] as Vector3) + (h[1] as Vector3) * 0.024)
	_chain(piv, ends[0], ends[1], 0.06, Vector3(0, 0, 1), 0.026, 0.0045, 0.3, tm, 0.012)
	# a stud at each end, sewn on the lapel
	var g := _geo(ROSE_GOLD, K_GOLD)
	for e in ends:
		SM.sphere(g, 0.012, Transform3D(Basis(), (e as Vector3) - Vector3(0, 0, 0.006)), 8, 5)
	_put(piv, g, _bits_mat())


# ================================================================ lower

static func lower(sk: Skeleton3D, att: BoneAttachment3D, _role: String, _bare: bool) -> void:
	var w := _worn(sk)
	var mat := outfit_mat(sk, true)
	var all := func(_c: Vector3, _n: Vector3, _uv: Vector2) -> bool: return true
	for mi in w["legs"]:
		_shell(sk, mi, all, mat, "outfit")
	var lm := landmarks(sk)
	var piv := MK.pivot(sk, att)
	var torso := _surface(w["torso"])
	if torso != null:
		_belt_buckle(piv, torso, lm)
		_hip_chain(piv, torso, lm)
	var legs := _surface(w["legs"])
	for side in [1.0, -1.0]:
		var leg: Array = w["legs"].filter(func(m): return (m as MeshInstance3D).get_aabb().get_center().x * side > 0.0)
		var ltm := _surface(leg if not leg.is_empty() else w["legs"])
		if ltm != null:
			_boot_charm(sk, ltm, lm, side)
	var body := _surface(w["torso"] + w["legs"])
	if body != null:
		_tail(piv, body, lm)


# The belt's heart buckle, its stone beating in time with the clasp
static func _belt_buckle(piv: Node3D, tm: TriangleMesh, lm: Dictionary) -> void:
	var y: float = lm["waist"] - 0.016
	var h := SM.hit(tm, Vector3(0, y, 1.5), Vector3(0, 0, -1))
	if h.is_empty():
		return
	# facing the way the belt faces there (a few rays round the spot, leaning to straight ahead)
	var n := Vector3(0, 0, 1)
	for o in [Vector2(-0.05, 0), Vector2(0.05, 0), Vector2(0, -0.015), Vector2(0, 0.015), Vector2.ZERO]:
		var q := SM.hit(tm, Vector3(o.x, y + o.y, 1.5), Vector3(0, 0, -1))
		if not q.is_empty():
			n += q[1]
	n = Vector3(n.x, 0.0, n.z).normalized()
	var at: Vector3 = (h[0] as Vector3) + n * (0.013 + 0.012)
	var b := _facing(n)
	var g := _geo(ROSE_GOLD, K_GOLD)
	var outer := _heart_outline(0.13, 28)
	var inner := _heart_outline(0.075, 24)
	SM.extrude(g, outer, 0.02, Transform3D(b, at), 0.006)
	var gem := _geo(HEART, K_GEM)
	SM.extrude(gem, inner, 0.02, Transform3D(b, at + n * 0.009), 0.006)
	_put(piv, g, _bits_mat())
	_put(piv, gem, _bits_mat(0, Vector3.ZERO, 0.0, 0.0, 1.0))


# A chain swag from the belt at her left front round to her left hip, swaying
static func _hip_chain(piv: Node3D, tm: TriangleMesh, lm: Dictionary) -> void:
	var y: float = lm["waist"] - 0.02
	var ends := []
	for dir in [Vector3(0.55, 0, 1).normalized(), Vector3(1, 0, -0.25).normalized()]:
		var h := SM.hit(tm, Vector3(0, y, 0) + dir * 1.5, -dir)
		if h.is_empty():
			return
		ends.append((h[0] as Vector3) + (h[1] as Vector3) * 0.028)
	var out: Vector3 = ((ends[0] as Vector3) + (ends[1] as Vector3)) * 0.5
	out = Vector3(out.x, 0, out.z).normalized()
	_chain(piv, ends[0], ends[1], 0.12, out, 0.03, 0.005, 0.35, tm, 0.008)
	var g := _geo(ROSE_GOLD, K_GOLD)
	for e in ends:
		SM.extrude(g, SM.rrect(0.026, 0.03, 0.008), 0.01, Transform3D(_facing(out), e), 0.003)
	_put(piv, g, _bits_mat())


# A tiny heart charm swinging from the outside of each boot cuff (on the shin, so it goes where the leg goes)
static func _boot_charm(sk: Skeleton3D, tm: TriangleMesh, lm: Dictionary, side: float) -> void:
	var leg_x: float = lm["leg_x"] * side
	var y: float = lm["boot_top"] - 0.03
	var h := SM.hit(tm, Vector3(leg_x + side * 1.0, y, 0.0), Vector3(-side, 0, 0))
	if h.is_empty():
		return
	var bone := "lowerleg.l" if side > 0 else "lowerleg.r"
	var hold := SM._bone_att(sk, bone)
	hold.name = "SaraBootCharm"
	var piv := Node3D.new()
	piv.transform = SM.rest(sk, bone).affine_inverse()
	hold.add_child(piv)
	var node := Node3D.new()
	node.position = (h[0] as Vector3) + (h[1] as Vector3) * 0.026
	piv.add_child(node)
	var g := _geo(ROSE_GOLD, K_GOLD)
	SM.tube(g, _ring_pts(Vector3(0, -0.012, 0), 0.014, Vector3(0, 0, 1), Vector3.UP, 10), 0.004, 5, true)
	SM.extrude(g, _heart_outline(0.055, 18), 0.014, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, -0.058, 0)), 0.004)
	_put(node, g, _bits_mat(1, Vector3(1, 0, 0), 0.38, 2.6))


# ---------------------------------------------------------------- the tail

const TAIL_PATH := [Vector3(0, 0, 0), Vector3(0.0, -0.035, -0.1), Vector3(0.02, -0.05, -0.23), Vector3(0.05, -0.01, -0.36),
	Vector3(0.09, 0.08, -0.46), Vector3(0.12, 0.21, -0.51), Vector3(0.14, 0.34, -0.5)]


# A slender tail from the small of her back, ending in a heart-shaped spade. Built at rest on the hips; TAIL mode of
# BITS_SHADER sways it from the root (more toward the tip) and every few seconds gives it a quick flick.
static func _tail(piv: Node3D, tm: TriangleMesh, lm: Dictionary) -> void:
	var y: float = lm["hips"] + 0.12
	var h := SM.hit(tm, Vector3(0, y, -1.5), Vector3(0, 0, 1))
	if h.is_empty():
		return
	var r0 := 0.036
	var root: Vector3 = (h[0] as Vector3) - (h[1] as Vector3) * r0 * 0.6
	var node := Node3D.new()
	node.name = "SaraTail"
	node.position = root
	piv.add_child(node)
	if not _cache.has("tail_mesh"):
		_cache["tail_mesh"] = _tail_mesh(r0)
	var mi := MeshInstance3D.new()
	mi.name = "Tail"
	mi.mesh = _cache["tail_mesh"]
	mi.material_override = _bits_mat(2, Vector3.UP, 0.0, 0.0)
	node.add_child(mi)


static func _tail_mesh(r0: float) -> ArrayMesh:
	var q: int = Graphics.quality
	var pts: Array = DemonWings._curve(TAIL_PATH, [18, 26, 34][q])
	var n := pts.size()
	var total := 0.0
	var along := [0.0]
	for i in range(1, n):
		total += (pts[i] as Vector3).distance_to(pts[i - 1])
		along.append(total)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides: int = [7, 9, 10][q]
	# the tube: a slender taper, a little swelling where it leaves her back; its t (0 root .. 1 tip) rides in UV.x
	var rings := []
	var frame := Vector3.RIGHT
	for i in n:
		var t: float = along[i] / total
		var tg: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		frame = (frame - tg * frame.dot(tg)).normalized()
		var bi := tg.cross(frame)
		var r := lerpf(r0, 0.012, pow(t, 0.8)) * (1.0 + 0.25 * exp(-t * 18.0))
		var ring := []
		for j in sides + 1:
			var a := TAU * j / sides
			var d := frame * cos(a) + bi * sin(a)
			ring.append([(pts[i] as Vector3) + d * r, d, t])
		rings.append(ring)
	var dark := Color(0.16, 0.05, 0.15, K_HORN)
	for i in n - 1:
		for j in sides:
			var quad := [rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1]]
			for tri in [[0, 1, 2], [0, 2, 3]]:
				var A: Array = quad[tri[0]]
				var B: Array = quad[tri[1]]
				var C: Array = quad[tri[2]]
				var order := [A, B, C]
				if ((B[0] as Vector3) - (A[0] as Vector3)).cross((C[0] as Vector3) - (A[0] as Vector3)).dot(A[1]) > 0.0:
					order = [A, C, B]
				for v: Array in order:
					st.set_color(dark)
					st.set_uv(Vector2(v[2], 0.0))
					st.set_normal(v[1])
					st.add_vertex(v[0])
	var m := st.commit()
	# a rose-gold cuff near the tip, and the spade: a puffed heart pointing on along the tail, the tail into its notch
	var tip: Vector3 = pts[n - 1]
	var tdir: Vector3 = ((pts[n - 1] as Vector3) - (pts[n - 3] as Vector3)).normalized()
	var g := _geo(ROSE_GOLD, K_GOLD, 1.0)
	var ci := int(n * 0.86)
	var ct: Vector3 = ((pts[ci + 1] as Vector3) - (pts[ci - 1] as Vector3)).normalized()
	var cr := lerpf(r0, 0.012, pow(float(along[ci]) / total, 0.8))
	SM.tube(g, _ring_pts(pts[ci], cr + 0.004, ct.cross(Vector3.RIGHT).normalized(), ct.cross(ct.cross(Vector3.RIGHT)).normalized(), 12), 0.006, 6, true)
	var spade := _geo(Color(0.55, 0.1, 0.38), K_SATIN, 1.0)
	# heart: its point along tdir, its face turned 45 degrees between her side and her back
	var face := Vector3(0.3, 0.1, -1.0).normalized()
	face = (face - tdir * face.dot(tdir)).normalized()
	var x_axis := face.cross(tdir).normalized()   # (right-handed with -tdir and face: the extrusion stays outward)
	var b := Basis(x_axis, -tdir, face)   # (the outline's +y is the notch: it points back down the tail)
	SM.extrude(spade, _heart_outline(0.21, 32), 0.032, Transform3D(b, tip + tdir * 0.1), 0.012)
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	st2.append_from(m, 0, Transform3D.IDENTITY)
	var gm := g.mesh()
	var sm := spade.mesh()
	st2.append_from(gm, 0, Transform3D.IDENTITY)
	st2.append_from(sm, 0, Transform3D.IDENTITY)
	# every vertex of the cuff and the spade takes the t of the nearest point on the tail, so they turn with it
	var arr := st2.commit().surface_get_arrays(0)
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	for i in vs.size():
		if cols[i].a > 0.25:
			var best := INF
			var bt := 1.0
			for k in n:
				var d := vs[i].distance_squared_to(pts[k])
				if d < best:
					best = d
					bt = float(along[k]) / total
			uv[i] = Vector2(bt, 0.0)
	arr[Mesh.ARRAY_TEX_UV] = uv
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


# ================================================================ crown

# Horns in the head bone's space (KayKit units), rooted in the head's own surface (`hull`: Characters.head_hull),
# the same way HornCrowns.make roots its horns: each root moved to just inside the surface in the direction it
# was drawn from the head's centre.
const HORN_SCALE := 1.3
const HORN_PATH := [Vector3(0.2, -0.07, 0.1), Vector3(0.23, -0.01, 0.05), Vector3(0.26, 0.025, -0.03),
	Vector3(0.29, 0.04, -0.12), Vector3(0.32, 0.05, -0.21), Vector3(0.35, 0.09, -0.28), Vector3(0.37, 0.16, -0.31)]


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "SaraHorns"
	var top := 1.15
	var root := Node3D.new()
	root.position.y = top - 0.1
	root.scale = Vector3.ONE * HORN_SCALE
	n.add_child(root)
	var pts: Array = DemonWings._curve(HORN_PATH, 40)
	for side: float in [-1.0, 1.0]:
		var off := _horn_root_shift(pts, root.position, hull, side)
		var mi := MeshInstance3D.new()
		mi.name = "Horn"
		mi.mesh = _horn_mesh(side)
		mi.material_override = horn_mat()
		mi.position = off
		root.add_child(mi)
		if side > 0.0:
			# the charm hangs from a piercing on the underside, 58% of the way along
			var k := int(pts.size() * 0.58)
			var c: Vector3 = pts[k]
			var r := _horn_radius(float(k) / (pts.size() - 1))
			var tg: Vector3 = ((pts[k + 1] as Vector3) - (pts[k - 1] as Vector3)).normalized()
			var down := (Vector3.DOWN - tg * Vector3.DOWN.dot(tg)).normalized()
			var hook := root.position + (c + off + down * r * 0.75) * HORN_SCALE
			_horn_charm(n, hook, tg)
	return n


static func _horn_root_shift(pts: Array, origin: Vector3, hull: PackedVector3Array, side: float) -> Vector3:
	if hull.is_empty():
		return Vector3.ZERO
	var box := AABB(hull[0], Vector3.ZERO)
	for v in hull:
		box = box.expand(v)
	var centre := box.get_center()
	var p0: Vector3 = pts[0]
	var at := origin + Vector3(p0.x * side, p0.y, p0.z) * HORN_SCALE
	var dir := (at - centre).normalized()
	var reach := -1.0
	for v in hull:
		var d := v - centre
		var al := d.dot(dir)
		if al > 0.0 and al > d.length() * 0.94 and al > reach:
			reach = al
	if reach <= 0.0:
		return Vector3.ZERO
	var anchor := centre + dir * (reach - _horn_radius(0.0) * HORN_SCALE * 0.8)
	return (anchor - at) / HORN_SCALE


static func _horn_radius(u: float) -> float:
	return 0.046 * pow(1.0 - u, 0.85) + 0.004


# One horn (right; mirrored for the left): a swept tube with growth ridges, a gentle twist, a keel along its top.
# UV.y = along (0 root .. 1 tip), UV.x = round.
static func _horn_mesh(side: float) -> ArrayMesh:
	var q: int = Graphics.quality
	var key := "horn_%d_%d" % [int(side), q]
	if _cache.has(key):
		return _cache[key]
	var pts: Array = DemonWings._curve(HORN_PATH, [20, 32, 44][q])
	var segs := pts.size() - 1
	var sides: int = [8, 11, 14][q]
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var t0: Vector3 = ((pts[1] as Vector3) - (pts[0] as Vector3)).normalized()
	var nrm := (Vector3.UP - t0 * t0.dot(Vector3.UP)).normalized()
	for i in segs + 1:
		var u := float(i) / segs
		var c: Vector3 = pts[i]
		var tg: Vector3 = ((pts[mini(i + 1, segs)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		nrm = (nrm - tg * nrm.dot(tg)).normalized()
		var bin := tg.cross(nrm)
		var ridge := 1.0 + 0.022 * pow(0.5 + 0.5 * cos(TAU * u * RINGS), 4.0) * (1.0 - smoothstep(0.82, 0.96, u))
		var tw := u * PI * 0.6
		for j in sides:
			var ph := TAU * j / sides
			var shape := 1.0 - 0.14 * cos(2.0 * (ph - tw)) + 0.16 * pow(maxf(cos(ph - tw), 0.0), 6.0)
			verts.append(c + (nrm * cos(ph) + bin * sin(ph)) * _horn_radius(u) * ridge * shape)
			uvs.append(Vector2(float(j) / sides, u))
	for i in segs:
		for j in sides:
			var a := i * sides + j
			var b := i * sides + (j + 1) % sides
			idx.append_array([a, a + sides, b, b, a + sides, b + sides])
	var tip := verts.size()
	var last: Vector3 = pts[segs]
	verts.append(last + ((pts[segs] as Vector3) - (pts[segs - 1] as Vector3)).normalized() * 0.012)
	uvs.append(Vector2(0.5, 1.0))
	for j in sides:
		idx.append_array([segs * sides + j, tip, segs * sides + (j + 1) % sides])
	var root := verts.size()
	verts.append((pts[0] as Vector3) - t0 * 0.02)
	uvs.append(Vector2(0.5, 0.0))
	for j in sides:
		idx.append_array([j, (j + 1) % sides, root])
	if side < 0.0:
		for i in verts.size():
			verts[i].x = -verts[i].x
		for t in range(0, idx.size(), 3):
			var tmp := idx[t + 1]
			idx[t + 1] = idx[t + 2]
			idx[t + 2] = tmp
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in verts.size():
		st.set_uv(uvs[i])
		st.add_vertex(verts[i])
	for i in idx:
		st.add_index(i)
	st.generate_normals()
	_cache[key] = st.commit()
	return _cache[key]


const RINGS := 12.0

const HORN_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform float rings = 15.0;
varying vec3 lp;
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() { lp = VERTEX; }
void fragment() {
	float u = UV.y;
	float ring = 0.5 + 0.5 * cos(6.28318 * u * rings);
	float ridge = pow(ring, 5.0) * (1.0 - smoothstep(0.8, 0.96, u));
	float groove = smoothstep(0.3, 0.0, ring) * (1.0 - smoothstep(0.8, 0.96, u));
	float g = n3(lp * 30.0);
	float fine = 0.5 + 0.5 * sin(u * 150.0 + g * 4.0);
	// deep glossy plum-black, the ridge crests a lighter plum, blushing rose toward the tip
	vec3 base = vec3(0.07, 0.025, 0.075);
	vec3 crest = vec3(0.34, 0.13, 0.36);
	vec3 col = base * (0.8 + 0.4 * g);
	col = mix(col, crest, ridge * 0.22);
	col *= (1.0 - groove * 0.15) * (0.94 + 0.06 * fine);
	col = mix(col, vec3(0.42, 0.1, 0.3), smoothstep(0.55, 1.0, u) * 0.7);
	// the shimmer: a soft band of rose-gold light that creeps up the ridges every few seconds (each horn its own time)
	float ph = fract(TIME / 5.5 + step(0.0, lp.x) * 0.37);
	float s = ph * 1.5 - 0.2;
	float bd = (u - s) * 9.0;
	float band = exp(-bd * bd);
	float glint = band * (0.35 + 0.4 * ridge) * smoothstep(0.0, 0.1, u);
	// a polished face: the room's light, faked from the reflected view (a mirror indoors has nothing to show)
	vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float sky = smoothstep(-0.2, 0.9, rv.y);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2)) * (0.85 + 0.3 * sky);
	EMISSION = vec3(1.0, 0.55, 0.62) * glint * 0.35 + vec3(0.9, 0.3, 0.6) * pow(smoothstep(0.75, 1.0, u), 3.0) * 0.12;
	ROUGHNESS = mix(0.3, 0.14, ridge);
	SPECULAR = 0.75;
	RIM = 0.25;
	RIM_TINT = 0.6;
	float height = fine * 0.0008 - groove * 0.003 + n3(lp * 90.0) * 0.0008;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad);
}
"""


static func horn_mat() -> ShaderMaterial:
	if not _cache.has("horn_mat"):
		var sh := Shader.new()
		sh.code = HORN_SHADER
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("rings", RINGS)
		_cache["horn_mat"] = m
	return _cache["horn_mat"]


# A rose-gold hoop through a piercing in the horn and a little heart swinging from it, about the horn's own line
static func _horn_charm(n: Node3D, hook: Vector3, along: Vector3) -> void:
	var node := Node3D.new()
	node.name = "HornCharm"
	node.position = hook
	n.add_child(node)
	var side := along.cross(Vector3.UP).normalized()
	var g := _geo(ROSE_GOLD, K_GOLD)
	SM.tube(g, _ring_pts(Vector3(0, -0.04, 0), 0.04, side, Vector3.UP, 14), 0.008, 6, true)
	var hb := Basis.looking_at(side, Vector3.UP)
	SM.extrude(g, _heart_outline(0.1, 24), 0.024, Transform3D(hb, Vector3(0, -0.138, 0)), 0.007)
	var gem := _geo(VIOLET, K_GEM)
	SM.extrude(gem, _heart_outline(0.056, 18), 0.026, Transform3D(hb, Vector3(0, -0.133, 0)), 0.006)
	var ax := along.normalized()
	_put(node, g, _bits_mat(1, ax, 0.42, 1.9))
	_put(node, gem, _bits_mat(1, ax, 0.42, 1.9, 0.35))


# ================================================================ wings

# Succubus wings (model space, the same layout as Characters._wings: a "Wings" node holding "L" and "R", each at its
# root on her back and lying flat in its own XY plane, reaching out along +X / -X; character_rig.gd swings them
# about Y and Z to fold, tuck and beat).
const WS := Vector3(0.0, 0.0, 0.0)
const WE := Vector3(0.32, 0.34, -0.08)
const WW := Vector3(0.64, 0.62, -0.05)
const WFINGERS := [
	[Vector3(0.3, 0.22, 0.0), Vector3(0.6, 0.34, -0.04)],
	[Vector3(0.36, 0.0, -0.01), Vector3(0.74, -0.12, -0.06)],
	[Vector3(0.29, -0.27, -0.01), Vector3(0.58, -0.58, -0.06)],
	[Vector3(0.11, -0.46, -0.01), Vector3(0.17, -0.96, -0.05)],
]


static func wings(_skin := "sara") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	for side in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(0.14 * side, 1.12, -0.36)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Wing"
		mi.mesh = _wing_mesh(side)
		mi.set_surface_override_material(0, membrane_mat())
		mi.set_surface_override_material(1, _bits_mat())
		wing.add_child(mi)
	return n


static func _wing_mesh(side: float) -> ArrayMesh:
	var q: int = Graphics.quality
	var key := "wing_%d_%d" % [int(side), q]
	if _cache.has(key):
		return _cache[key]
	var m := Vector3(side, 1.0, 1.0)
	var skin := SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bone := SurfaceTool.new()
	bone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var arm: Array = DemonWings._curve([WW, WE, WS], 10)
	var fingers := []
	for f in WFINGERS:
		fingers.append(DemonWings._curve([WW, WW + f[0], WW + f[1]], 10))
	var ribs: Array = fingers + [arm]
	for i in ribs.size() - 1:
		var inner := i == ribs.size() - 2
		DemonWings._panel(skin, ribs[i], ribs[i + 1], -0.5 if inner else 0.26, float(i), m, side)
	skin.generate_normals()
	var out := skin.commit()
	# bones: slender, plum-black and glossy (BITS_SHADER's horn finish), rose-gold rings at the joints and claws
	var dark := Color(0.17, 0.06, 0.16, K_HORN)
	var gold := Color(ROSE_GOLD.r, ROSE_GOLD.g, ROSE_GOLD.b, K_GOLD)
	var sides: int = [6, 8, 9][q]
	var root_pts: Array = DemonWings._curve([Vector3(-0.1, -0.04, 0.07), Vector3(-0.02, 0.0, 0.0), WE * 0.45], 6)
	DemonWings._tube(bone, root_pts, [0.09, 0.08, 0.068, 0.058, 0.05, 0.046, 0.042], dark, m, side, sides + 2)
	var up: Array = DemonWings._curve([WE * 0.4, WE * 0.75, WE], 6)
	DemonWings._tube(bone, up, DemonWings._taper(up.size(), 0.045, 0.032, 0.0), dark, m, side, sides)
	var fore: Array = DemonWings._curve([WE, WE.lerp(WW, 0.5) + Vector3(0, 0.02, 0.01), WW], 8)
	DemonWings._tube(bone, fore, DemonWings._taper(fore.size(), 0.036, 0.027, 0.008), dark, m, side, sides)
	for f in fingers:
		DemonWings._tube(bone, f, DemonWings._taper((f as Array).size(), 0.021, 0.0065, 0.005), dark, m, side, sides - 1)
	# rose-gold rings at the elbow and wrist, little claws at the tips, a hooked thumb
	for j in [[WE, (WW - WE).normalized(), 0.04], [WW, (WW - WE).normalized(), 0.033]]:
		var c: Vector3 = j[0]
		var d: Vector3 = j[1]
		DemonWings._tube(bone, DemonWings._curve([c - d * 0.022, c + d * 0.022], 3), [(j[2] as float) * 0.9, j[2], (j[2] as float) * 0.9], gold, m, side, sides + 2)
	DemonWings._tube(bone, DemonWings._curve([WW + Vector3(0.0, 0.03, 0.02), WW + Vector3(0.02, 0.11, 0.05), WW + Vector3(0.065, 0.15, 0.025)], 6),
			[0.022, 0.019, 0.014, 0.01, 0.005, 0.0], gold, m, side, sides)
	for f in WFINGERS:
		var tip: Vector3 = WW + f[1]
		var dir: Vector3 = (f[1] - f[0]).normalized()
		DemonWings._tube(bone, DemonWings._curve([tip - dir * 0.01, tip + dir * 0.035 + Vector3(0, -0.008, -0.008), tip + dir * 0.05 + Vector3(0, -0.028, -0.016)], 4),
				[0.009, 0.0075, 0.004, 0.0], gold, m, side, sides - 1)
	bone.generate_normals()
	out = bone.commit(out)
	# (its joints, so wing_motion.gd skins it onto a little skeleton of its own and folds it like a bat's)
	WingMotion.tag(out, WingMotion.membrane(WS, WE, WW, WFINGERS))
	_cache[key] = out
	return out


# Where the hearts of light sit in the membrane (wing space, right wing; the shader mirrors with abs(x)): one or two a
# panel, between the bones. [x, y, size, order]
static func _heart_spots() -> PackedVector4Array:
	if _cache.has("heart_spots"):
		return _cache["heart_spots"]
	var arm: Array = DemonWings._curve([WW, WE, WS], 10)
	var fingers := []
	for f in WFINGERS:
		fingers.append(DemonWings._curve([WW, WW + f[0], WW + f[1]], 10))
	var ribs: Array = fingers + [arm]
	var out := PackedVector4Array()
	var spots := [[0, 0.62, 0.5, 0.05], [1, 0.45, 0.5, 0.045], [1, 0.78, 0.45, 0.055], [2, 0.55, 0.5, 0.06], [2, 0.86, 0.5, 0.04], [3, 0.6, 0.62, 0.07]]
	for i in spots.size():
		var s: Array = spots[i]
		var pa := DemonWings._at(ribs[s[0]], s[1])
		var pb := DemonWings._at(ribs[s[0] + 1], s[1])
		var p := pa.lerp(pb, s[2])
		out.append(Vector4(p.x, p.y, s[3], float(i)))
	_cache["heart_spots"] = out
	return out


const MEMBRANE_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform vec4 spots[6];
varying vec2 pv;     // x: along the fingers (0 at the wrist, 1 at the edge), y: panel + across (0..1)
varying float thin;  // 1 in the middle of a panel, 0 at the bones
varying vec2 wp;     // wing space (right wing)
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float sd_heart(vec2 p) {
	// a heart, point down, about 1 across (iq's)
	p.x = abs(p.x);
	p.y += 0.55;
	if (p.y + p.x > 1.0) {
		return sqrt(dot(p - vec2(0.25, 0.75), p - vec2(0.25, 0.75))) - sqrt(2.0) / 4.0;
	}
	return sqrt(min(dot(p - vec2(0.0, 1.0), p - vec2(0.0, 1.0)), dot(p - 0.5 * max(p.x + p.y, 0.0), p - 0.5 * max(p.x + p.y, 0.0)))) * sign(p.x - p.y);
}
void vertex() {
	pv = UV;
	thin = COLOR.r;
	// the rest position (wing_motion.gd skins the wing and puts it in CUSTOM0: VERTEX is skinned, the hearts would
	// slide); a copy that was never skinned (no CUSTOM0) uses VERTEX
	vec3 rp = dot(CUSTOM0.xyz, CUSTOM0.xyz) > 0.0 ? CUSTOM0.xyz : VERTEX;
	wp = vec2(abs(rp.x), rp.y);
}
void fragment() {
	float across = fract(pv.y);
	float panel = floor(pv.y);
	// rose by the body and the wrist, deepening to violet toward the edge
	vec3 rose = vec3(0.86, 0.36, 0.56);
	vec3 violet = vec3(0.42, 0.2, 0.7);
	float k = smoothstep(0.05, 0.95, pv.x * 0.8 + (1.0 - across) * 0.1 * step(2.5, panel) + panel * 0.04);
	vec3 c = mix(rose, violet, k);
	// fine branching veins and a soft satin mottle
	float nv = floor(2.0 + pv.x * 3.0);
	float w = across * nv + (n2(vec2(pv.x * 6.0, panel * 3.1 + across * 2.0)) - 0.5) * 0.9;
	float vein = 1.0 - smoothstep(0.0, 0.05 + 0.03 * (1.0 - pv.x), abs(fract(w) - 0.5) * 2.0);
	vein *= smoothstep(0.04, 0.2, pv.x) * smoothstep(0.0, 0.15, thin);
	float mott = n2(vec2(pv.x * 16.0, across * 12.0 + panel * 7.0));
	c *= 0.86 + 0.22 * mott;
	c = mix(c, vec3(0.16, 0.05, 0.17), (1.0 - smoothstep(0.0, 0.3, thin)) * 0.6);   // darker along the bones
	c = mix(c, vec3(0.22, 0.08, 0.32), smoothstep(0.88, 1.0, pv.x) * 0.55);           // and the scalloped edge
	c = mix(c, vec3(0.3, 0.06, 0.24), vein * 0.5);
	// the hearts of light: soft, a brighter rim, each glowing up in turn
	float glow = 0.0;
	float rimg = 0.0;
	for (int i = 0; i < 6; i++) {
		vec4 s = spots[i];
		float d = sd_heart((wp - s.xy) / s.z) * s.z;
		float inside = 1.0 - smoothstep(-0.004, 0.004, d);
		float pulse = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(TIME * 1.3 - s.w * 1.05), 3.0);
		glow += inside * pulse * (0.55 + 0.45 * smoothstep(0.0, -s.z * 0.35, d));
		rimg += (1.0 - smoothstep(0.0, 0.008, abs(d + 0.004))) * pulse;
	}
	vec3 hc = vec3(1.0, 0.62, 0.8);
	c = mix(c, hc, clamp(glow, 0.0, 1.0) * 0.55);
	vec3 lin = pow(max(c, vec3(0.0)), vec3(2.2));
	ALBEDO = lin;
	ROUGHNESS = 0.42 + 0.2 * mott;
	SPECULAR = 0.55;
	RIM = 0.3;
	RIM_TINT = 0.7;
	// light through the thin skin: rose, the veins dark against it
	BACKLIGHT = pow(vec3(1.0, 0.45, 0.7), vec3(2.2)) * thin * (1.0 - vein * 0.7) * 0.8;
	EMISSION = pow(hc, vec3(2.2)) * (glow * 0.85 + rimg * 0.5);
}
"""


static func membrane_mat() -> ShaderMaterial:
	if not _cache.has("membrane"):
		var sh := Shader.new()
		sh.code = MEMBRANE_SHADER
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("spots", _heart_spots())
		_cache["membrane"] = m
	return _cache["membrane"]


# ================================================================ the outfit (shells)

# The rig's landmarks (rest pose, model space), measured from the skeleton: everything in the outfit is drawn
# relative to these, so it fits whatever body is on the rig.
static func landmarks(sk: Skeleton3D) -> Dictionary:
	var y := func(b: String) -> float: return SM.rest(sk, b).origin.y
	var lm := {"hips": y.call("hips"), "waist": y.call("spine"), "chest": y.call("chest"), "shoulder": SM.rest(sk, "upperarm.l").origin.y,
		"neck": y.call("head"), "shoulder_x": absf(SM.rest(sk, "upperarm.l").origin.x), "wrist_x": absf(SM.rest(sk, "wrist.l").origin.x),
		"leg_x": absf(SM.rest(sk, "upperleg.l").origin.x), "knee": y.call("lowerleg.l")}
	lm["boot_top"] = lm["knee"] + 0.04
	# her own figure (sara_body.gd) has a real waist, higher than the rig's spine bone: the trousers come up to it
	if sk.has_node("Sara_Torso") and ResourceLoader.exists(SARA_BODY):
		var anchors: Dictionary = load(SARA_BODY).ANCHORS
		lm["waist"] = (anchors["waist"] as Vector3).y - 0.03
		lm["hips"] = (anchors["hips"] as Vector3).y - 0.1
	return lm


const SARA_BODY := "res://scripts/sara/sara_body.gd"


# How far either side of the middle the jacket's front opening reaches at height y (wide at the hem, closing in to
# the neck)
static func _lapel_x(lm: Dictionary, y: float) -> float:
	var hem: float = lm["chest"] - 0.005
	return lerpf(0.2, 0.085, smoothstep(hem, lm["neck"], y))


static func outfit_mat(sk: Skeleton3D, jacket: bool) -> ShaderMaterial:
	var lm := landmarks(sk)
	var key := "outfit|%s|%s" % [lm, jacket]
	if not _cache.has(key):
		if not _cache.has("outfit_shader"):
			var sh := Shader.new()
			sh.code = OUTFIT_SHADER
			_cache["outfit_shader"] = sh
		var m := ShaderMaterial.new()
		m.shader = _cache["outfit_shader"]
		for k in ["hips", "waist", "chest", "shoulder", "neck", "shoulder_x", "wrist_x", "leg_x", "knee", "boot_top"]:
			m.set_shader_parameter("lm_" + k, lm[k])
		m.set_shader_parameter("jacket", jacket)
		m.set_meta("key", key)
		_cache[key] = m
	return _cache[key]


const OUTFIT_SHADER := """
shader_type spatial;
render_mode cull_back, diffuse_burley;
uniform float lm_hips; uniform float lm_waist; uniform float lm_chest; uniform float lm_shoulder; uniform float lm_neck;
uniform float lm_shoulder_x; uniform float lm_wrist_x; uniform float lm_leg_x; uniform float lm_knee; uniform float lm_boot_top;
uniform bool jacket = true;
varying vec3 rp;
varying vec3 rn;
varying float zone;
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
// the outfit's zones from a rest position: 0 boot, 1 boot cuff, 2 trousers, 3 belt, 4 corset, 5 under-top, 6 jacket,
// 7 jacket cuff, 8 hand (not drawn)
float belt_lo() { return lm_waist - 0.04; }
float belt_hi() { return lm_waist + 0.008; }
bool on_arm(vec3 p) { return abs(p.x) > lm_shoulder_x + 0.07 && p.y > lm_chest - 0.12; }
float front_k(vec3 p) { return smoothstep(-0.08, 0.16, p.z); }
float hem_y(vec3 p) { return mix(lm_chest - 0.075, lm_chest - 0.005, front_k(p)); }
float lapel_x(float y) { return mix(0.2, 0.085, smoothstep(lm_chest - 0.005, lm_neck, y)); }
float corset_top(vec3 p) {
	// a sweetheart line at the front (two soft arcs, a dip in the middle), level at the back
	float ax = abs(p.x);
	float lb = clamp((ax - 0.095) / 0.1, -1.0, 1.0);
	float lobe = 1.0 - lb * lb;
	float front = lm_chest + 0.0 + 0.055 * lobe - 0.035 * (1.0 - smoothstep(0.0, 0.035, ax));
	return mix(lm_chest - 0.08, front, front_k(p));
}
float boot_top(vec3 p) { return lm_boot_top + 0.035 * smoothstep(-0.02, 0.1, p.z); }
float zone_of(vec3 p) {
	if (on_arm(p)) {
		if (abs(p.x) > lm_wrist_x + 0.01) { return 8.0; }
		if (!jacket) { return 8.0; }
		return abs(p.x) > lm_wrist_x - 0.075 ? 7.0 : 6.0;
	}
	if (p.y < boot_top(p)) { return p.y > boot_top(p) - 0.04 ? 1.0 : 0.0; }
	if (p.y < belt_lo()) { return 2.0; }
	if (p.y < belt_hi()) { return 3.0; }
	bool open_front = p.z > 0.04 && abs(p.x) < lapel_x(p.y);
	if (jacket && p.y > hem_y(p) && !open_front) { return 6.0; }
	if (p.y < corset_top(p)) { return 4.0; }
	return 5.0;
}
void vertex() {
	rp = CUSTOM0.xyz;
	rn = CUSTOM1.xyz;
	float z = zone_of(rp);
	zone = z;
	// each piece stands its own thickness off the body (KayKit units)
	float lift = z < 0.5 ? 0.011 : z < 1.5 ? 0.016 : z < 2.5 ? 0.006 : z < 3.5 ? 0.014 : z < 4.5 ? 0.009 : z < 5.5 ? 0.005 : z < 6.5 ? 0.015 : 0.018;
	VERTEX += TANGENT * lift;   // (TANGENT holds the welded normal: split vertices lift together, no cracks)
}
// a line `w` wide at distance d (anti-aliased)
float line(float d, float w) { float f = fwidth(d) + 1e-5; return 1.0 - smoothstep(w - f, w + f, abs(d)); }
// ---- a few sparkly green hearts (fixed spots on her outfit; the same on every screen)
float hh3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float sd_heart(vec2 p) {
	// tip at (0, 0), lobes up to about y = 1.1, about 1.2 wide
	p.x = abs(p.x);
	if (p.y + p.x > 1.0) { return length(p - vec2(0.25, 0.75)) - 0.35355; }
	vec2 a = p - vec2(0.0, 1.0);
	vec2 b = p - 0.5 * max(p.x + p.y, 0.0);
	return sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y);
}
// q: offset from the heart's middle (metres of rest space, x across, y up); s: its height. Returns colour and
// coverage; edge: its thin metal rim; glow: what it gives off (glitter flakes twinkling, each on its own beat)
vec4 green_heart(vec2 q, float s, vec3 at, out float edge, out vec3 glow) {
	float d = sd_heart(q / s + vec2(0.0, 0.55)) * s;
	float fw = max(fwidth(d), 1e-5);
	float cov = 1.0 - smoothstep(-fw, fw, d);
	edge = 0.0;
	glow = vec3(0.0);
	if (d > 0.01) { return vec4(0.0); }
	edge = 1.0 - smoothstep(0.0022 - fw, 0.0022 + fw, abs(d + 0.0022));
	float t = clamp(q.y / s + 0.55, 0.0, 1.0);
	vec3 base = mix(vec3(0.03, 0.4, 0.17), vec3(0.32, 0.92, 0.5), smoothstep(0.0, 0.9, t));
	vec3 gc = floor(at * 380.0);
	float r = hh3(gc);
	float near = 1.0 - smoothstep(0.4, 1.2, length(fwidth(at * 380.0)));
	float tw = pow(max(sin(TIME * (1.3 + 2.2 * r) + r * 40.0), 0.0), 14.0) * step(0.5, r) * near;
	vec3 c = base * (0.82 + 0.36 * hh3(gc + 7.0) * near) + vec3(0.75, 1.0, 0.82) * tw;
	glow = (pow(vec3(0.6, 1.0, 0.72), vec3(2.2)) * (tw * 2.2 + 0.05) + pow(base, vec3(2.2)) * 0.18) * cov;
	return vec4(c, cov);
}
void fragment() {
	vec3 p = rp;
	float z = zone_of(p);   // (per pixel: the zones' edges stay crisp)
	if (z > 7.5) { discard; }
	float near = 1.0 - smoothstep(0.004, 0.02, length(fwidth(rp)));
	float g1 = n3(p * 26.0);
	float g2 = n3(p * 120.0);
	vec3 col = vec3(0.0);
	float rough = 0.6;
	float spec = 0.45;
	float metal = 0.0;
	float height = 0.0;
	float rim = 0.0;
	vec3 emit = vec3(0.0);
	vec3 rosegold = vec3(0.93, 0.64, 0.55);
	float gold_w = 0.0;    // how much of this pixel is rose-gold piping / metal
	if (z < 0.5) {
		// tall patent boots: black with a plum sheen, laced up the front, two buckled straps, a stitched sole
		float lx = p.x - sign(p.x) * lm_leg_x;
		col = vec3(0.05, 0.03, 0.055) * (0.9 + 0.15 * g1);
		rough = 0.18 + 0.1 * g1;
		spec = 0.75;
		rim = 0.35;
		float sole = 1.0 - smoothstep(0.03, 0.036, p.y);
		col = mix(col, vec3(0.1, 0.08, 0.09), sole);
		rough = mix(rough, 0.75, sole);
		float welt = line(p.y - 0.038, 0.0035);
		col *= 1.0 - welt * 0.5;
		height -= welt * 0.002;
		// laces: criss-cross rose-gold cords between two rows of eyelets up the front
		float front = step(0.05, p.z) * step(0.07, p.y) * step(p.y, boot_top(p) - 0.05);
		float lane = step(abs(lx), 0.032) * front;
		float P = 0.034;
		float f = fract((p.y - 0.07) / P);
		float c1 = line(lx - (f - 0.5) * 0.05, 0.0045);
		float c2 = line(lx + (f - 0.5) * 0.05, 0.0045);
		float cord = max(c1, c2) * step(abs(lx), 0.026) * lane;
		col = mix(col, vec3(0.12, 0.05, 0.12), lane * 0.6);
		float eye = 0.0;
		for (float s = -1.0; s < 2.0; s += 2.0) {
			vec2 q = vec2(lx - s * 0.03, (fract((p.y - 0.07) / P + 0.5) - 0.5) * P);
			eye = max(eye, (1.0 - smoothstep(0.0045, 0.0065, length(q))) * front);
		}
		gold_w = max(gold_w, max(cord * 0.85, eye));
		height += cord * 0.003 + eye * 0.002;
		// buckled straps round the ankle and the shin: dark leather, a rose-gold buckle on the outside
		for (float sy = 0.0; sy < 2.0; sy += 1.0) {
			float yy = sy < 0.5 ? 0.115 : 0.215;
			float strap = line(p.y - yy, 0.012);
			col = mix(col, vec3(0.11, 0.05, 0.1), strap * (1.0 - lane));
			rough = mix(rough, 0.5, strap);
			float outside = step(0.0, lx * sign(p.x)) * smoothstep(0.03, 0.05, abs(lx));
			vec2 bq = vec2(p.z - 0.0, p.y - yy);
			float buckle = line(max(abs(bq.x) - 0.016, abs(bq.y) - 0.012), 0.0035) * outside * step(abs(lx), 0.2);
			gold_w = max(gold_w, buckle);
			height += strap * 0.0025 + buckle * 0.002;
		}
	} else if (z < 1.5) {
		// the boot's turned-down cuff: plum satin, rose-gold edged
		col = vec3(0.3, 0.07, 0.26) * (0.9 + 0.15 * g1);
		rough = 0.35;
		spec = 0.6;
		float top = boot_top(p);
		gold_w = max(line(p.y - top + 0.004, 0.004), line(p.y - top + 0.04, 0.0025));
		rim = 0.3;
	} else if (z < 2.5) {
		// high-waisted trousers: plum-black, soft leather, seams with stitching down the outside of each leg
		col = vec3(0.13, 0.05, 0.13) * (0.97 + 0.05 * g1);
		col *= 1.0 - 0.02 * g2 * near;
		rough = 0.5;
		spec = 0.45;
		rim = 0.2;
		height = g2 * 0.00012 * near;
		float seam = 0.0;
		if (p.y < lm_hips + 0.1) {
			float lx = p.x - sign(p.x) * lm_leg_x;
			seam = line(p.z, 0.003) * step(0.0, lx * sign(p.x));
		} else {
			seam = line(p.x, 0.003) * step(0.0, p.z);
		}
		float stitch = step(0.5, fract(p.y * 90.0)) * seam;
		col *= 1.0 - seam * 0.35;
		col = mix(col, vec3(0.55, 0.32, 0.4), stitch * 0.0);
		height -= seam * 0.002;
	} else if (z < 3.5) {
		// the belt: black leather, a rose-gold stud every few centimetres, piped edges
		col = vec3(0.06, 0.04, 0.05) * (0.9 + 0.2 * g1);
		rough = 0.4;
		spec = 0.6;
		float bm = (belt_lo() + belt_hi()) * 0.5;
		float a = atan(p.x, p.z) * 0.28;
		vec2 sq = vec2((fract(a / 0.045) - 0.5) * 0.045, p.y - bm);
		float stud = 1.0 - smoothstep(0.0055, 0.0075, length(sq));
		stud *= 1.0 - step(abs(p.x), 0.09) * step(0.0, p.z);   // (not behind the buckle)
		gold_w = max(gold_w, max(stud, max(line(p.y - belt_lo() - 0.003, 0.0022), line(p.y - belt_hi() + 0.003, 0.0022))));
		height += stud * 0.003;
		rim = 0.2;
	} else if (z < 4.5) {
		// the corset: plum satin with a soft sheen, boning seams, lacing up the front (and the back), piped edges
		col = vec3(0.34, 0.09, 0.3) * (0.88 + 0.22 * g1);
		float sheen = 0.5 + 0.5 * sin(p.x * 40.0 + p.y * 12.0 + g1 * 3.0);
		col *= 0.92 + 0.12 * sheen;
		rough = 0.3;
		spec = 0.7;
		rim = 0.35;
		float ax = abs(p.x);
		float back = step(p.z, -0.04);
		float boning = 0.0;
		for (float b = 0.0; b < 3.0; b += 1.0) {
			float bx = 0.09 + b * 0.085;
			boning = max(boning, line(ax - bx, 0.0035));
		}
		col *= 1.0 - boning * 0.35;
		height += boning * 0.0025;
		// lacing: the gap shows the dark under-top, rose-gold cords cross it between rows of eyelets
		float lane = step(ax, 0.034) * (step(0.04, p.z) + back);
		float P = 0.036;
		float y0 = belt_hi();
		float f = fract((p.y - y0) / P);
		float c1 = line(p.x - (f - 0.5) * 0.052, 0.0042);
		float c2 = line(p.x + (f - 0.5) * 0.052, 0.0042);
		float cord = max(c1, c2) * step(ax, 0.027) * lane;
		col = mix(col, vec3(0.08, 0.03, 0.08), step(ax, 0.026) * lane);
		float eye = 0.0;
		for (float s = -1.0; s < 2.0; s += 2.0) {
			vec2 q = vec2(p.x - s * 0.031, (fract((p.y - y0) / P + 0.5) - 0.5) * P);
			eye = max(eye, 1.0 - smoothstep(0.0045, 0.0065, length(q)));
		}
		eye *= lane;
		gold_w = max(gold_w, max(cord, eye));
		height += cord * 0.003 + eye * 0.0015;
		// rose-gold piping along the top and bottom edges
		float top = corset_top(p);
		gold_w = max(gold_w, max(line(p.y - top + 0.004, 0.004), line(p.y - belt_hi() - 0.003, 0.003)));
	} else if (z < 5.5) {
		// the under-top: a dark plum mock-neck with a fine diamond net woven in
		col = vec3(0.11, 0.035, 0.11) * (0.9 + 0.15 * g1);
		float n1 = line(fract((p.x + p.y) * 55.0) - 0.5, 0.06);
		float n2 = line(fract((p.x - p.y) * 55.0) - 0.5, 0.06);
		float net = max(n1, n2) * near;
		col = mix(col, vec3(0.03, 0.01, 0.03), net * 0.6);
		height = net * 0.001;
		rough = 0.8;
		spec = 0.3;
	} else {
		// the cropped jacket: black leather, a soft grain, seams, rose-gold piping on the hem, lapels and cuffs
		col = vec3(0.07, 0.05, 0.07) * (0.92 + 0.14 * g1);
		col *= 1.0 - 0.05 * g2 * near;
		rough = 0.4 + 0.08 * g1;
		spec = 0.5;
		rim = 0.3;
		height = g2 * 0.0002 * near;
		float ax = abs(p.x);
		if (on_arm(p)) {
			// sleeves: a seam round the shoulder and the elbow
			float s1 = line(ax - (lm_shoulder_x + 0.11), 0.003);
			float s2 = line(ax - (lm_shoulder_x + 0.25), 0.0025);
			col *= 1.0 - (s1 + s2) * 0.4;
			height -= (s1 + s2) * 0.002;
			if (z > 6.5) {
				// the cuff: plum satin turned back, rose-gold edged
				col = vec3(0.3, 0.07, 0.26) * (0.9 + 0.15 * g1);
				rough = 0.32;
				spec = 0.65;
				gold_w = max(line(ax - (lm_wrist_x - 0.075), 0.003), line(ax - (lm_wrist_x + 0.006), 0.004));
			}
		} else {
			float hem = hem_y(p);
			float lap = step(0.04, p.z) * line(ax - lapel_x(p.y), 0.0045) * step(hem - 0.005, p.y);
			float hemline = line(p.y - hem - 0.005, 0.0045) * (1.0 - step(0.04, p.z) * step(ax, lapel_x(p.y) - 0.006));
			gold_w = max(gold_w, max(lap, hemline));
			// a row of rose-gold studs along each shoulder, a seam over it and down the back
			float span = step(0.13, ax) * step(ax, lm_shoulder_x + 0.075) * step(lm_chest + 0.06, p.y);
			vec2 sq = vec2((fract(ax / 0.034) - 0.5) * 0.034, p.z + 0.035);
			float stud = (1.0 - smoothstep(0.0065, 0.0085, length(sq))) * span;
			gold_w = max(gold_w, stud);
			height += stud * 0.004;
			float sh = line(p.z + 0.06, 0.003) * step(lm_chest + 0.05, p.y);
			float bk = line(ax - 0.12, 0.003) * step(p.z, -0.05);
			col *= 1.0 - (sh + bk) * 0.4;
			height -= (sh + bk) * 0.002;
		}
	}
	// three sparkly green hearts: on the corset (left), on the right thigh, on the left forearm (the caps hide the upper arm)
	float fz = smoothstep(0.25, 0.5, rn.z);
	vec4 spots[3] = vec4[](vec4(0.13, lm_chest - 0.045, 0.05, fz * step(3.5, z) * step(z, 4.5)),
		vec4(-lm_leg_x - 0.01, lm_knee + 0.16, 0.05, fz * step(1.5, z) * step(z, 2.5)),
		vec4(lm_shoulder_x + 0.33, lm_shoulder - 0.005, 0.045, fz * step(5.5, z) * step(z, 6.5) * step(0.0, p.x)));
	for (int i = 0; i < 3; i++) {
		if (spots[i].w <= 0.0) { continue; }
		float ed;
		vec3 gl;
		vec4 hc = green_heart(p.xy - spots[i].xy, spots[i].z, p, ed, gl);
		float k = hc.a * spots[i].w;
		col = mix(col, hc.rgb, k);
		gold_w = mix(gold_w, ed, k);
		rough = mix(rough, 0.3, k);
		spec = mix(spec, 0.7, k);
		height = mix(height, 0.0015, k);
		emit += gl * spots[i].w;
	}
	// rose gold (piping, eyelets, cords, studs): polished, a little light of its own, faking the room in its shine
	if (gold_w > 0.001) {
		vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float sky = smoothstep(-0.3, 0.8, rv.y);
		vec3 gc = rosegold * (0.6 + 0.55 * sky);
		col = mix(col, gc, gold_w);
		metal = mix(metal, 0.7, gold_w);
		rough = mix(rough, 0.25, gold_w);
		spec = mix(spec, 0.8, gold_w);
		emit += pow(rosegold, vec3(2.2)) * 0.08 * gold_w;
		height += gold_w * 0.002;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	EMISSION = emit;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = spec;
	RIM = rim;
	RIM_TINT = 0.6;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad);
}
"""


# ================================================================ bits (metal, leather, stones, the tail)

const BITS_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;            // 0 still, 1 swinging about `axis` through the node's origin, 2 the tail, 3 swaying one way only
uniform vec3 axis = vec3(1.0, 0.0, 0.0);
uniform float amp = 0.0;
uniform float speed = 2.0;
uniform float beat = 0.0;        // how much the stones beat like a heart
varying vec4 vc;
varying vec3 lp;
mat3 rot(vec3 a, float t) {
	float c = cos(t), s = sin(t);
	return mat3(vec3(c + a.x * a.x * (1.0 - c), a.y * a.x * (1.0 - c) + a.z * s, a.z * a.x * (1.0 - c) - a.y * s),
		vec3(a.x * a.y * (1.0 - c) - a.z * s, c + a.y * a.y * (1.0 - c), a.z * a.y * (1.0 - c) + a.x * s),
		vec3(a.x * a.z * (1.0 - c) + a.y * s, a.y * a.z * (1.0 - c) - a.x * s, c + a.z * a.z * (1.0 - c)));
}
float hb(float t) {
	// lub-dub, about 70 a minute
	float p = fract(t / 0.86);
	float a = p * 16.0;
	float b = (p - 0.2) * 16.0;
	return exp(-a * a) + 0.65 * exp(-b * b);
}
void vertex() {
	vc = COLOR;
	lp = VERTEX;
	float ph = dot(NODE_POSITION_WORLD, vec3(3.1, 1.7, 2.3));
	if (mode == 1 || mode == 3) {
		float a = amp * (0.8 * sin(TIME * speed + ph) + 0.2 * sin(TIME * speed * 2.3 + ph * 1.7));
		if (mode == 3) { a = amp * (0.5 + 0.5 * sin(TIME * speed + ph)) * (0.8 + 0.2 * sin(TIME * speed * 2.3 + ph)); }
		mat3 r = rot(normalize(axis), a);
		VERTEX = r * VERTEX;
		NORMAL = r * NORMAL;
	} else if (mode == 2) {
		// the tail: everything turns about the root, more the further along (t in UV.x; the spade and cuff at the tip)
		float t = UV.x;
		float sway = sin(TIME * 1.4 + ph - t * 2.4) * 0.32 + sin(TIME * 0.63 + ph * 0.7) * 0.12;
		// now and then, a flick
		float P = 6.5;
		float k = floor((TIME + ph) / P);
		float tau = mod(TIME + ph, P) - fract(sin(k * 12.9898) * 43758.5453) * 3.0;
		float flick = tau > 0.0 ? exp(-tau * 2.6) * sin(tau * 13.0) * 0.75 : 0.0;
		float yaw = (sway + flick) * pow(max(t, 0.0), 1.2);
		float pitch = (sin(TIME * 0.9 + ph * 1.3 - t * 1.6) * 0.14 + flick * 0.3) * t;
		mat3 r = rot(vec3(0.0, 1.0, 0.0), yaw) * rot(vec3(1.0, 0.0, 0.0), pitch);
		VERTEX = r * VERTEX;
		NORMAL = r * NORMAL;
	}
}
void fragment() {
	vec3 c = pow(clamp(vc.rgb, 0.0, 1.0), vec3(2.2));   // (clamped: DemonWings._tube can light a colour a hair below 0, and pow of that is NaN)
	float kind = vc.a;
	vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float sky = smoothstep(-0.3, 0.85, rv.y);
	if (kind > 0.9) {
		// rose gold: polished, the room's light faked from the reflected view
		ALBEDO = c * (0.55 + 0.6 * sky);
		METALLIC = 0.7;
		ROUGHNESS = 0.3;
		SPECULAR = 0.8;
		EMISSION = c * 0.06;
	} else if (kind > 0.7) {
		// black leather
		float g = fract(sin(dot(floor(lp * 900.0), vec3(12.9898, 78.233, 37.719))) * 43758.5453);
		ALBEDO = c * (0.85 + 0.25 * g);
		ROUGHNESS = 0.45;
		SPECULAR = 0.5;
		RIM = 0.25;
	} else if (kind > 0.5) {
		// a stone: deep, lit from within, beating
		float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float pulse = 0.25 + (beat > 0.0 ? hb(TIME) * beat : 0.25 + 0.15 * sin(TIME * 2.0));
		ALBEDO = c * (0.35 + 0.4 * sky);
		ROUGHNESS = 0.08;
		SPECULAR = 0.9;
		EMISSION = c * (0.35 + 1.6 * pulse) * (0.5 + 0.5 * f);
	} else if (kind > 0.3) {
		// glossy satin plum (the spade): rose toward its rim
		float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		ALBEDO = mix(pow(vec3(0.85, 0.3, 0.55), vec3(2.2)), c, f) * (0.8 + 0.35 * sky);
		ROUGHNESS = 0.2;
		SPECULAR = 0.7;
		RIM = 0.4;
		RIM_TINT = 0.7;
	} else {
		// glossy plum-black (the tail, the wing bones)
		ALBEDO = c * (0.75 + 0.5 * sky);
		ROUGHNESS = 0.34;
		SPECULAR = 0.5;
		RIM = 0.3;
		RIM_TINT = 0.6;
	}
}
"""


static func _bits_mat(mode := 0, axis := Vector3.RIGHT, amp := 0.0, speed := 2.0, beat := 0.0) -> ShaderMaterial:
	var key := "bits|%d|%s|%.3f|%.3f|%.2f" % [mode, axis.snapped(Vector3.ONE * 0.001), amp, speed, beat]
	if not _cache.has(key):
		if not _cache.has("bits_shader"):
			var sh := Shader.new()
			sh.code = BITS_SHADER
			_cache["bits_shader"] = sh
		var m := ShaderMaterial.new()
		m.shader = _cache["bits_shader"]
		m.set_shader_parameter("mode", mode)
		m.set_shader_parameter("axis", axis.normalized() if axis.length() > 0.0 else Vector3.RIGHT)
		m.set_shader_parameter("amp", amp)
		m.set_shader_parameter("speed", speed)
		m.set_shader_parameter("beat", beat)
		_cache[key] = m
	return _cache[key]


# ================================================================ helpers

# The body parts actually worn on this skeleton, by kind (KayKit names first; anything else by where it sits)
static func _worn(sk: Skeleton3D) -> Dictionary:
	var out := {"head": [], "torso": [], "arms": [], "legs": []}
	for ch in sk.get_children():
		if not (ch is MeshInstance3D) or (ch as MeshInstance3D).mesh == null:
			continue
		var mi := ch as MeshInstance3D
		var nm := String(mi.name)
		if mi.has_meta("sara_demon") or nm == "Shell" or nm.contains("Eyes") or nm.contains("Jaw"):
			continue
		var k := ""
		if nm.contains("Head") or nm.contains("Skull") or nm.contains("Hair") or nm.contains("Face"):
			k = "head"
		elif nm.contains("Arm"):
			k = "arms"
		elif nm.contains("Leg"):
			k = "legs"
		elif nm.contains("Body") or nm.contains("Torso"):
			k = "torso"
		else:
			var b := mi.get_aabb()
			var c := b.get_center()
			if c.y > 1.3:
				k = "head"
			elif absf(c.x) > 0.3 and c.y > 0.8:
				k = "arms"
			elif b.end.y < 0.62:
				k = "legs"
			else:
				k = "torso"
		out[k].append(mi)
	return out


# One TriangleMesh of these worn meshes (model space, rest pose), cached per mesh set
static func _surface(mis: Array) -> TriangleMesh:
	if mis.is_empty():
		return null
	var ids := []
	for mi in mis:
		ids.append((mi as MeshInstance3D).mesh.get_instance_id())
	var key := "tm|%s" % [ids]
	if not _cache.has(key):
		var st := SurfaceTool.new()
		for mi in mis:
			var m := (mi as MeshInstance3D).mesh
			for s in m.get_surface_count():
				st.append_from(m, s, (mi as MeshInstance3D).transform)
		_cache[key] = st.commit().generate_triangle_mesh()
	return _cache[key]


# A copy of a worn part's triangles that keep(centre, normal, uv) accepts, skinned like it, each vertex's rest position
# and normal in CUSTOM0 / CUSTOM1 and the normal welded over split vertices in TANGENT (the lift: mage.gd's shell)
static func _shell(sk: Skeleton3D, src: MeshInstance3D, keep: Callable, mat: ShaderMaterial, tag: String) -> MeshInstance3D:
	var key := "shell|%d|%s" % [src.mesh.get_instance_id(), tag]
	var mesh: ArrayMesh = _cache.get(key)
	if mesh == null:
		mesh = ArrayMesh.new()
		var xf := src.transform
		for s in src.mesh.get_surface_count():
			var arr := src.mesh.surface_get_arrays(s)
			var src_v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var src_n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var bones = arr[Mesh.ARRAY_BONES]
			var weights = arr[Mesh.ARRAY_WEIGHTS]
			var per := 0
			if bones != null and src_v.size() > 0:
				per = (bones as PackedInt32Array).size() / src_v.size()
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(src_v.size()))
			var uvs = arr[Mesh.ARRAY_TEX_UV]
			var rest := PackedVector3Array()
			var rn := PackedVector3Array()
			for i in src_v.size():
				rest.append(xf * src_v[i])
				rn.append((xf.basis * src_n[i]).normalized())
			var welded := {}
			for i in rest.size():
				var wk := (rest[i] * 2000.0).round()
				welded[wk] = welded.get(wk, Vector3.ZERO) + rn[i]
			var remap := {}
			var v := PackedVector3Array()
			var nn := PackedVector3Array()
			var c0 := PackedFloat32Array()
			var c1 := PackedFloat32Array()
			var tg := PackedFloat32Array()
			var bo := PackedInt32Array()
			var we := PackedFloat32Array()
			var out_idx := PackedInt32Array()
			for t in range(0, idx.size(), 3):
				var a := rest[idx[t]]
				var b := rest[idx[t + 1]]
				var c := rest[idx[t + 2]]
				var fn := (rn[idx[t]] + rn[idx[t + 1]] + rn[idx[t + 2]]).normalized()
				var uv: Vector2 = (uvs as PackedVector2Array)[idx[t]] if uvs != null else Vector2.ZERO
				if not keep.call((a + b + c) / 3.0, fn, uv):
					continue
				for k in 3:
					var i := idx[t + k]
					if not remap.has(i):
						remap[i] = v.size()
						v.append(src_v[i])
						nn.append(src_n[i])
						c0.append_array([rest[i].x, rest[i].y, rest[i].z, 0.0])
						c1.append_array([rn[i].x, rn[i].y, rn[i].z, 0.0])
						var wn: Vector3 = welded[(rest[i] * 2000.0).round()]
						wn = (xf.basis.inverse() * wn).normalized() if wn.length() > 0.001 else src_n[i]
						tg.append_array([wn.x, wn.y, wn.z, 1.0])
						for j in per:
							bo.append(bones[i * per + j])
							we.append(weights[i * per + j])
					out_idx.append(remap[i])
			if out_idx.is_empty():
				continue
			var na := []
			na.resize(Mesh.ARRAY_MAX)
			na[Mesh.ARRAY_VERTEX] = v
			na[Mesh.ARRAY_NORMAL] = nn
			na[Mesh.ARRAY_CUSTOM0] = c0
			na[Mesh.ARRAY_CUSTOM1] = c1
			na[Mesh.ARRAY_TANGENT] = tg
			na[Mesh.ARRAY_INDEX] = out_idx
			var flags := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | \
				(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
			if per > 0:
				na[Mesh.ARRAY_BONES] = bo
				na[Mesh.ARRAY_WEIGHTS] = we
				if per == 8:
					flags |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, na, [], {}, flags)
		_cache[key] = mesh
	var mi := MeshInstance3D.new()
	mi.name = "SaraShell"
	mi.set_meta("sara_demon", true)
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sk.add_child(mi)
	mi.transform = src.transform
	mi.skeleton = NodePath("..")
	mi.skin = src.skin
	return mi


# A Geo whose vertices all carry this colour (rgb as seen, alpha = the kind of surface)
static func _geo(c: Color, kind: float, _unused := 0.0) -> SM.Geo:
	var g := SM.Geo.new()
	g.st.set_color(Color(c.r, c.g, c.b, kind))
	return g


static func _put(parent: Node3D, g: SM.Geo, mat: Material, xf := Transform3D()) -> MeshInstance3D:
	var mi := SM.put(parent, g, mat, xf)
	if mi != null:
		mi.name = "SaraBit"
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# A heart outline `w` across, its notch at +y and its point at -y, centred
static func _heart_outline(w: float, n := 24) -> PackedVector2Array:
	var out := PackedVector2Array()
	var raw := []
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i in n:
		var t := TAU * i / n
		var p := Vector2(16.0 * pow(sin(t), 3.0), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		raw.append(p)
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var c := (lo + hi) * 0.5
	var k := w / (hi.x - lo.x)
	for p in raw:
		out.append(((p as Vector2) - c) * k)
	# (counter-clockwise, as extrude expects either way; no repeated point)
	return out


static func _ring_pts(c: Vector3, r: float, a: Vector3, b: Vector3, n: int) -> Array:
	var out := []
	for i in n:
		var t := TAU * i / n
		out.append(c + (a * cos(t) + b * sin(t)) * r)
	return out


# A basis whose +z is n (a thing lying flat on a surface, facing out), +y as near up as it goes
static func _facing(n: Vector3) -> Basis:
	var z := n.normalized()
	var x := Vector3.UP.cross(z)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	return Basis(x, z.cross(x), z)


# A fine chain hanging from a to b, sagging `sag` (KayKit units) but draped over the body (`tm`, `gap` off it), swaying
# about the line through its ends: only ever lifting away from the body (`out`), never into it
static func _chain(piv: Node3D, a: Vector3, b: Vector3, sag: float, out: Vector3, link_l: float, link_r: float, amp: float,
		tm: TriangleMesh = null, gap := 0.012) -> void:
	var node := Node3D.new()
	node.name = "SaraChain"
	node.position = a
	piv.add_child(node)
	var g := _geo(ROSE_GOLD, K_GOLD)
	var pts := []
	var n := 40
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		# draped: never closer to the body than its own thickness (rays in along -out at every point)
		if tm != null:
			var h := SM.hit(tm, p + out * 1.0, -out)
			if not h.is_empty():
				var need: float = ((h[0] as Vector3) + (h[1] as Vector3) * (gap + link_r * 2.0) - p).dot(out)
				if need > 0.0:
					p += out * need
		pts.append(p - a)
	var lens := [0.0]
	for i in range(1, pts.size()):
		lens.append(lens[i - 1] + (pts[i] as Vector3).distance_to(pts[i - 1]))
	var total: float = lens[lens.size() - 1]
	var step := link_l - link_r * 2.6
	var count := int(total / step)
	var j := 0
	for k in count:
		var s := step * (k + 0.5)
		while j < lens.size() - 2 and lens[j + 1] < s:
			j += 1
		var f: float = (s - lens[j]) / maxf(lens[j + 1] - lens[j], 1e-5)
		var p: Vector3 = (pts[j] as Vector3).lerp(pts[j + 1], f)
		var t: Vector3 = ((pts[j + 1] as Vector3) - (pts[j] as Vector3)).normalized()
		var wide := out if k % 2 == 0 else t.cross(out)
		SM.link(g, p, t, wide, link_l, link_l * 0.62, link_r)
	var u := (b - a).normalized()
	var mid: Vector3 = pts[n / 2]
	var d := mid - u * mid.dot(u)
	if u.cross(d).dot(out) < 0.0:
		amp = -amp
	_put(node, g, _bits_mat(3, u, amp, 1.7))
