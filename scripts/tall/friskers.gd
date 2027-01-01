# Friskers (angel; Dec 10, Ted's note: "An animal-keeper/lover Angel named 'Friskers'"; then, the same night: "Friskers
# aka Sarge is female IRL ... Can you make a cute female version?": rebuilt as a woman, replacing the man). An ORIGINAL
# design (a tribute through theme only, never anyone's likeness): heaven's cheerful animal keeper, never without a
# pocketful of treats and a friend or three riding along. On the tall women's figure (tall_figure.gd, F):
#   - her head (friskers_head.gd, on woman_face.gd): a big warm grin, leaf-green eyes, freckles, a bouncy bob of auburn
#     curls with a little moss-green bow;
#   - a soft cream flannel shirt in a rust-and-sage check, a henley neck (a rolled band round it, two brass buttons),
#     its sleeves rolled up above the elbows (two fat rolls, the check's lighter inside showing) over bare forearms;
#   - a moss-green canvas keeper's apron: a bib on her chest on leather straps that cross over her back, a knee-length
#     skirt on Krampus's coat panels (krampus.gd CoatPanels: it swings off her thighs), cream topstitching all round;
#     a deep pocket in the middle of the bib (straight across her bust, as fitted cloth goes) with a bunny peeking
#     out of it, a little paw print stitched high on her left, two patch pockets on the skirt full of treats (a carrot with its greens, a bone-shaped biscuit
#     and a little fish treat poking out);
#   - a leather belt with a brass buckle at her waist over the apron, a leather treat pouch on her left hip (a paw
#     print tooled in its flap);
#   - sturdy brown work trousers (a darker patch on each knee) tucked into laced leather boots with a chunky sole;
#   - her companions (friskers_pets.gd: rigid on the chest bone, alive in their shader on their own clock): a ginger
#     kitten sitting on her left shoulder (re-seated where her narrower shoulder is: TallRig.WOMAN_IN), tail curled
#     round behind her neck, and the bunny in her pocket;
#   - her crown (crown(), "pawprint_halo", "Paw Prints": friskers_halo.gd): a gold halo set with paw prints and
#     little leaves, a bluebird perched on it;
#   - soft feathered wings, cream with warm honey bars and caramel tips (season_summer.gd's feather layout, rooted on
#     her back where the women's wings are, her own paint: WING_SHADER).
# The skin above her neckline is its own shadowless piece (Friskers_Bare, as F.split_bare: the head's neck takes no
# shadows either, so the two meet without a line), shaded as her head's neck is.
# Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her left, the T-pose), skinned by K's Bag; one
# shader (SHADER) paints everything but her face, her pets, her crown and her wings from the rest position, part id,
# COLOR and UVs.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/friskers_head.gd")
const KR = preload("res://scripts/tall/krampus.gd")
const SS = preload("res://scripts/tall/season_summer.gd")
const TallRigS = preload("res://scripts/tall_rig.gd")
const PETS = preload("res://scripts/tall/friskers_pets.gd")
const HALO = preload("res://scripts/tall/friskers_halo.gd")
const OverFit = preload("res://scripts/tall/over_fit.gd")
const APRON_MESHES := ["Friskers_Bib", "Friskers_Skirt", "Friskers_Belt"]
const APRON_HANG := 1.32       # below this the apron's skirt hangs free of her (over a full skirt it falls straight off it)

const NAME := "Friskers"
const LABEL := "Frisky Friend"
const ROLE := "angel"
const CROWN := "pawprint_halo"
const CROWN_LABEL := "Paw Prints"

# Colours as seen (the shaders turn them linear). Her skin is her head's.
const PALETTE := {
	"skin": "#efcaac",
	"shirt": "#f2e4c4", "shirt_shade": "#c9ae86", "check_a": "#b4532c", "check_b": "#6f8752",
	"apron": "#5d8a4c", "apron_dark": "#3b5e31", "stitch": "#f3e6c2",
	"leather": "#8a5530", "leather_dark": "#4e2d16",
	"brass": "#d6a548", "brass_dark": "#80581c", "brass_hi": "#fff0bf",
	"trouser": "#a8845a", "patch": "#80603c",
	"boot": "#80512d", "sole": "#2e2118", "lace": "#e8d6a8",
}

# Part ids (CUSTOM0.w, SHADER)
const P_SKIN := 0.0
const P_SHIRT := 1.0      # the shirt (the torso): skin above its neckline (neck_y)
const P_ARM := 2.0        # the arm: the sleeve's check in to SLEEVE_X, skin beyond
const P_ROLL := 3.0       # a rolled cuff or the collar's band (the check's lighter inside)
const P_APRON := 4.0      # canvas; UV over a panel, COLOR.rg its size (m) for the topstitching
const P_LEATHER := 5.0    # COLOR.a: 1 plain, 0.7 the pouch's flap (UV over it: a tooled paw print)
const P_BRASS := 6.0
const P_TROUSER := 7.0
const P_BOOT := 8.0       # COLOR.a: 1 the leather, 0.5 the sole
const P_PAINT := 9.0      # the treats: COLOR.rgb as seen

const SLEEVE_X := 0.548
const WAIST := 1.38            # the bib's bottom (under the belt)
const BIB_TOP := 1.785
const BELT_LO := 1.352
const BELT_HI := 1.405
const BELT_D := 0.017
const SKIRT_TOP := 1.405
const HEM_Y := 0.7
const BOOT_TOP := 0.37
const BIB_D := 0.007
# the bunny's pocket on her right breast (x from her middle, y)
const POCKET_X := Vector2(-0.058, 0.058)
const POCKET_Y := Vector2(1.548, 1.652)
const POCKET_OPEN := 0.026     # how far its top stands off the bib

# The legs keep a little less of their swing under the apron (as the Lantern Guide's coat skirt).
const LEG_SWING := {
	"keep": {"upperleg.l": 0.85, "upperleg.r": 0.85, "lowerleg.l": 0.85, "lowerleg.r": 0.85},
	"crouched": {"upperleg.l": 0.55, "upperleg.r": 0.55, "lowerleg.l": 0.7, "lowerleg.r": 0.7},
}

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)
	_add(sk, slot, role, skin_hex)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


static func _add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(H.PALETTE["skin"])
	var m := material(skin, false)
	var panels: bool = KR.CoatPanels.ensure_bones(sk)    # (before the first K.put makes the skin)
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
		"upper":
			K.put(sk, "Friskers_Body", _body_mesh(), m)
			K.put(sk, "Friskers_Bare", _bare_mesh(), material(skin, false, true))
			K.put(sk, "Friskers_Rolls", _rolls_mesh(), m)
			K.put(sk, "Friskers_Bib", _bib_mesh(), m)
			K.put(sk, "Friskers_Skirt", KR.CoatPanels.remapped(_skirt_mesh(), sk, panels), material(skin, true))
			K.put(sk, "Friskers_Belt", _belt_mesh(), m)
			# her kitten on her left shoulder, the bunny in her pocket
			PETS.add(sk, perch(), pocket_seat())
			if panels:
				var cp: SkeletonModifier3D = KR.CoatPanels.new()
				cp.name = "CoatPanels"
				sk.add_child(cp)
			var swing: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			swing.name = "ApronStride"
			swing.keep = LEG_SWING["keep"]
			swing.crouched = LEG_SWING["crouched"]
			sk.add_child(swing)
			# (Dec 17, Ted: the apron clipped into other sets' dresses: over another set's lower it is pushed out over
			# whatever that lower puts under it, once the body is built: over_fit.gd)
			OverFit.attach(sk, APRON_MESHES, "Friskers_", APRON_HANG)
		"lower":
			K.put(sk, "Friskers_Legs", _legs_mesh(), m)


static func hull() -> PackedVector3Array:
	return H.hull()


# Where the kitten sits (the top of her left shoulder, a little back of its ridge) and the bunny's pocket's middle
# at its opening (model space at rest).
static func perch() -> Vector3:
	var p := F.arm_point(1.0, 0.2, -0.2, 0.0)
	# (her shoulders are drawn WOMAN_IN nearer her middle than they are built: the skin there comes in by its arm share)
	var w: Dictionary = F.body_weights(p)
	return p - Vector3(TallRigS.WOMAN_IN * float(w.get("upperarm.l", 0.0)), 0.0, 0.0)


static func pocket_seat() -> Array:
	var x := (POCKET_X.x + POCKET_X.y) * 0.5
	var p := F.torso_front(POCKET_Y.y, x, BIB_D + POCKET_OPEN * 0.5, 1.0)
	var n := F.torso_normal(POCKET_Y.y, F.front_a(POCKET_Y.y, x), 1.0)
	return [p, n]


# ================================================================ small tools (season_summer.gd's)

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func _smaxf(a: float, b: float, k: float) -> float:
	return 0.5 * (a + b + sqrt((a - b) * (a - b) + k * k))


# A rounded tooth: 1 at each point, 0 between (f anywhere: its fraction counts).
static func _tooth(f: float) -> float:
	var u := f - floorf(f)
	return pow(1.0 - absf(2.0 * u - 1.0), 1.6)


# Two directions square to n (and to each other).
static func _across(n: Vector3) -> Array:
	var t1 := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	return [t1, t1.cross(n).normalized()]


# A lathe round `axis` through c: prof = [[r, h], ...] (bottom middle, out, up, back in at the top).
static func _lathe(b, c: Vector3, axis: Vector3, x0: Vector3, prof: Array, segs: int, local_uv := false) -> void:
	var ax := axis.normalized()
	var xa := (x0 - ax * x0.dot(ax)).normalized()
	var ya := ax.cross(xa)
	var base: int = b.v.size()
	var m := prof.size()
	var rmax := 0.0
	for e in prof:
		rmax = maxf(rmax, float(e[0]))
	for i in m:
		for j in segs:
			var a := TAU * j / segs
			var r := float(prof[i][0])
			var uv := Vector2(cos(a), sin(a)) * r / maxf(rmax, 1e-5) if local_uv else Vector2(float(j) / segs, float(i) / (m - 1))
			b.add(c + ax * float(prof[i][1]) + (xa * cos(a) + ya * sin(a)) * r, uv)
	for i in m - 1:
		var dr := float(prof[i + 1][0]) - float(prof[i][0])
		var dh := float(prof[i + 1][1]) - float(prof[i][1])
		for j in segs:
			var j2 := (j + 1) % segs
			var a := TAU * (j + 0.5) / segs
			var o := (xa * cos(a) + ya * sin(a)) * dh - ax * dr
			b.tri(base + i * segs + j, base + i * segs + j2, base + (i + 1) * segs + j2, o)
			b.tri(base + i * segs + j, base + (i + 1) * segs + j2, base + (i + 1) * segs + j, o)


# An ellipsoid at c in the frame `bs` (its columns the axes), radii r.
static func _ellipsoid(b, c: Vector3, bs: Basis, r: Vector3, lat := 6, lon := 10) -> void:
	b.blob(c, lat, lon, func(d: Vector3) -> Vector3: return bs * (d * r))


# A section carried round a CLOSED loop (no point repeated), so there is no seam where it starts.
static func _loop_sweep(b, path: Array, up_of: Callable, sec_n: int, sec: Callable) -> void:
	var n := path.size()
	var rings := []
	for i in n + 1:
		var k := i % n
		var p: Vector3 = path[k]
		var t: Vector3 = ((path[(k + 1) % n] as Vector3) - (path[(k + n - 1) % n] as Vector3)).normalized()
		var up: Vector3 = up_of.call(p)
		up = (up - t * up.dot(t)).normalized()
		var side := t.cross(up).normalized()
		var ring := []
		for j in sec_n:
			var q: Vector2 = sec.call(k, j)
			ring.append(p + side * q.x + up * q.y)
		rings.append(ring)
	b.tube(rings, false)


# A round boss on a surface: centre c, facing n, radius r, standing h proud (a shallow dome with a rolled edge).
# UV: (-1..1 over its face).
static func _boss(b, c: Vector3, n: Vector3, r: float, h: float, segs := 16) -> void:
	var ax: Array = _across(n)
	var prof := [[0.0, 1.0], [0.3, 0.97], [0.6, 0.86], [0.82, 0.66], [0.95, 0.38], [1.0, 0.12], [1.0, -0.15]]
	var rows := []
	var uvs := []
	for k in prof.size():
		var row := []
		var uvr := []
		for j in segs:
			var a := TAU * j / segs
			var rr: float = float(prof[k][0]) * r
			row.append(c + ((ax[0] as Vector3) * cos(a) + (ax[1] as Vector3) * sin(a)) * rr + n * (float(prof[k][1]) * h))
			uvr.append(Vector2(cos(a), sin(a)) * float(prof[k][0]))
		rows.append(row)
		uvs.append(uvr)
	var below := c - n * r
	b.grid(rows, func(p: Vector3) -> Vector3: return p - below, true, uvs)


# The edge of a plate: a strip from its face (top[k]) down to the turned-in edge (low[k]); `inner[k]` a point a
# little inside the plate there (which way is out).
static func _edge_strip(b, top: Array, low: Array, inner: Array) -> void:
	var n := top.size()
	var base: int = b.v.size()
	for k in n:
		b.add(top[k], Vector2(float(k) / maxf(n - 1, 1), 0.0))
	for k in n:
		b.add(low[k], Vector2(float(k) / maxf(n - 1, 1), 1.0))
	for k in n - 1:
		var o: Vector3 = ((top[k] as Vector3) + (top[k + 1] as Vector3)) * 0.5 - ((inner[k] as Vector3) + (inner[k + 1] as Vector3)) * 0.5
		b.tri(base + k, base + k + 1, base + n + k + 1, o)
		b.tri(base + k, base + n + k + 1, base + n + k, o)


# A plate over a surface: f(u, v, lift) -> its point (u, v 0..1 over it), `lift` off its face; its four edges turned
# down by `lip` (edge strips), so it shows a thickness. UV = (u, v).
static func _plate(b, nu: int, nv: int, f: Callable, out: Callable, lip: float, edges := [true, true, true, true]) -> void:
	var rows := []
	var uvs := []
	for i in nv + 1:
		var v := float(i) / nv
		var row := []
		var uvr := []
		for j in nu + 1:
			var u := float(j) / nu
			row.append(f.call(u, v, 0.0))
			uvr.append(Vector2(u, v))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, out, false, uvs)
	# the edges: v = 0, v = 1, u = 0, u = 1
	var col: Color = b.cur_col
	b.paint(Color(col.r, col.g, col.b, 1.0), b.cur_part)
	for e in 4:
		if not edges[e]:
			continue
		var top := []
		var low := []
		var inner := []
		var n := nu if e < 2 else nv
		for k in n + 1:
			var t := float(k) / n
			var u := t if e < 2 else (0.0 if e == 2 else 1.0)
			var v := t if e >= 2 else (0.0 if e == 0 else 1.0)
			var ui := u if e < 2 else (0.06 if e == 2 else 0.94)
			var vi := v if e >= 2 else (0.06 if e == 0 else 0.94)
			top.append(f.call(u, v, 0.0))
			low.append(f.call(u, v, -lip))
			inner.append(f.call(ui, vi, 0.0))
		b.group()
		_edge_strip(b, top, low, inner)
	b.paint(col, b.cur_part)


# A box: centre c, half-axes ax, ay, az (each a vector), its six faces.
static func _box(b, c: Vector3, ax: Vector3, ay: Vector3, az: Vector3) -> void:
	var cs := []
	for i in 8:
		cs.append(c + ax * (1.0 if i & 1 else -1.0) + ay * (1.0 if i & 2 else -1.0) + az * (1.0 if i & 4 else -1.0))
	var quads := [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]
	for q: Array in quads:
		b.group()
		var ids := []
		for k in q:
			ids.append(b.add(cs[k]))
		var mid := Vector3.ZERO
		for k in q:
			mid += (cs[k] as Vector3) * 0.25
		var o := mid - c
		b.tri(ids[0], ids[1], ids[2], o)
		b.tri(ids[0], ids[2], ids[3], o)


# A flat band laid along a surface: pts and their outward normals; w its half width, h its half thickness.
static func _band(b, pts: Array, nrms: Array, w: float, h: float) -> void:
	var rings := []
	var n := pts.size()
	for i in n:
		var p: Vector3 = pts[i]
		var t: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var nn: Vector3 = nrms[i]
		nn = (nn - t * nn.dot(t)).normalized()
		var s := t.cross(nn).normalized()
		rings.append([p + s * w + nn * h, p - s * w + nn * h, p - s * w - nn * h * 0.4, p + s * w - nn * h * 0.4])
	b.tube(rings, true)


# The neckline's height by the angle round her (0 her front): the henley's soft scoop. The shader's neck_y is the same.
static func neck_y(th: float) -> float:
	return 1.902 - 0.042 * exp(-(th / 0.62) * (th / 0.62))


# The torso's point at height y that lies at the plain angle th round her (atan2(x, z): what the shader measures).
static func _at_angle(y: float, th: float, d: float) -> Vector3:
	var t := th
	for i in 5:
		var p := F.torso_th(y, t, d, 1.0)
		t += wrapf(th - atan2(p.x, p.z), -PI, PI)
	return F.torso_th(y, t, d, 1.0)


# ================================================================ the body: shirt, arms, hands, rolled cuffs, collar

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SHIRT)
	F.torso(b, 48, 1.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_ARM)
		F.arm(b, side, P_SHIRT)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SKIN)
		F.hand(b, side)
	var both := _split_bare(_fold_normals(F.true_normals(b, b.commit(), true)))
	var body: ArrayMesh = both[0]
	_cache["bare"] = both[1]
	# the rolled sleeves, the collar's band and the buttons (their own bag: true_normals is for the figure's surface)
	var c := K.Bag.new()
	c.use(F.rule())
	c.paint(Color(1, 1, 1, 1), P_ROLL)
	for side: float in [-1.0, 1.0]:
		c.group()
		var rings := []
		var n := 14
		for i in n + 1:
			var x := lerpf(0.52, 0.58, float(i) / n)
			var r1 := cos(clampf((x - 0.5365) / 0.0165, -1.0, 1.0) * PI * 0.5)
			var r2 := cos(clampf((x - 0.5625) / 0.0165, -1.0, 1.0) * PI * 0.5)
			var d := 0.0015 + 0.0115 * pow(r1, 0.7) + 0.0105 * pow(r2, 0.7)
			var ring := []
			for j in 22:
				var phi := TAU * j / 22.0
				# (a little looser under the arm, where the cloth bunches)
				ring.append(F.arm_point(side, x, phi, d + 0.002 * smoothstep(0.3, -0.9, cos(phi)) * maxf(r1, r2)))
			rings.append(ring)
		c.tube(rings, false)
	# the collar's band: a soft rolled edge round the neckline
	c.group()
	var path := []
	for k in 56:
		var th := -PI + TAU * k / 56.0
		path.append(_at_angle(neck_y(th), th, 0.0035))
	_loop_sweep(c, path, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.01).normalized() + Vector3.UP * 0.3,
			8, func(_k: int, j: int) -> Vector2:
				var a := TAU * j / 8.0
				return Vector2(cos(a) * 0.0058, sin(a) * 0.0068))
	# two brass buttons down the placket
	for y: float in [1.818, 1.793]:
		c.group()
		c.paint(Color(1, 1, 1, 1), P_BRASS)
		var p := F.torso_front(y, 0.0, 0.002, 1.0)
		_boss(c, p, F.torso_normal(y, PI * 0.5, 1.0), 0.0058, 0.0032, 12)
	var extra := c.commit()
	# (two meshes: Friskers_Body and Friskers_Rolls)
	_cache["body"] = body
	_cache["body_extra"] = extra
	return body


static func _bare_mesh() -> ArrayMesh:
	_body_mesh()
	return _cache["bare"]


# (Dec 14, Ted's note 17: "Something is clipping through Friskers' butt creases. 2 light colored little patches.") Nothing
# poked through: a few corners of the figure's seat, where each cheek's fold tucks in over the back of the thigh, came
# out of tall_figure.gd with shading normals pointing up and FORWARD (one pair a side, at about (0.08, 0.98, -0.09)),
# while their faces look back and down. Lit as if they faced the sky, they showed as two pale specks in the crease
# under each cheek. Behind her, low on the seat, a corner whose normal turns away from its own faces (welded by
# position, area-weighted) takes the faces' normal instead: everywhere else the figure's shading is untouched.
static func _fold_normals(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var key := func(p: Vector3) -> Vector3i: return Vector3i(roundi(p.x * 20000.0), roundi(p.y * 20000.0), roundi(p.z * 20000.0))
	var geo := {}
	for t in idx.size() / 3:
		var a := v[idx[t * 3]]
		# (Godot's front faces wind clockwise: the right-handed cross points in, hence the minus)
		var fn := -(v[idx[t * 3 + 1]] - a).cross(v[idx[t * 3 + 2]] - a)
		for k in 3:
			var q: Vector3i = key.call(v[idx[t * 3 + k]])
			geo[q] = geo.get(q, Vector3.ZERO) + fn
	var fixed := 0
	for i in v.size():
		var p := v[i]
		if p.y > 1.06 or p.z > -0.03 or absf(p.x) > 0.25:
			continue
		var gn: Vector3 = geo.get(key.call(p), Vector3.ZERO)
		if gn.length() < 1e-9:
			continue
		gn = gn.normalized()
		if n[i].dot(gn) < 0.0:
			n[i] = gn
			fixed += 1
	if fixed == 0:
		return m
	arr[Mesh.ARRAY_NORMAL] = n
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


# The shirt's skin above its neckline (and the torso's top up the neck) as its own mesh (F.split_bare's way, on the
# henley's own line): [the rest, the bare skin].
static func _split_bare(m: ArrayMesh) -> Array:
	var arr := m.surface_get_arrays(0)
	var custom: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var bare := PackedByteArray()
	bare.resize(custom.size() / 4)
	for i in bare.size():
		var p := Vector3(custom[i * 4], custom[i * 4 + 1], custom[i * 4 + 2])
		var ok := absf(custom[i * 4 + 3] - P_SHIRT) < 0.5 and (p.y > 1.897 or neck_y(atan2(p.x, p.z)) - p.y < 0.005)
		bare[i] = 1 if ok else 0
	var keep := PackedInt32Array()
	var skin := PackedInt32Array()
	for t in idx.size() / 3:
		if bare[idx[t * 3]] + bare[idx[t * 3 + 1]] + bare[idx[t * 3 + 2]] > 0:
			skin.append_array([idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]])
		else:
			keep.append_array([idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]])
	var out := []
	for list: PackedInt32Array in [keep, skin]:
		arr[Mesh.ARRAY_INDEX] = list
		var mm := ArrayMesh.new()
		mm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		out.append(mm)
	return out


static func _rolls_mesh() -> ArrayMesh:
	_body_mesh()
	return _cache["body_extra"]


# ================================================================ the apron: bib, straps, the bunny's pocket

static func _bib_pt(u: float, v: float, lift: float) -> Vector3:
	var y := lerpf(WAIST, BIB_TOP, v)
	var hw := lerpf(0.158, 0.1, smoothstep(0.0, 0.9, v))
	return F.torso_front(y, lerpf(-hw, hw, u), BIB_D + lift, 1.0)


# The bunny's pocket's outline at (u, v): sewn by hand (Dec 11, Ted: the pockets were "sewn in too perfect of straight
# lines"): its bottom a little lower on her right, its sides leaning and bowing a few millimetres; the top kept level
# (the bunny sits on it, and the shader's dark inside stops at it).
static func _pk_xy(u: float, v: float) -> Vector2:
	var y := lerpf(POCKET_Y.x - 0.0045 * (1.0 - u) + 0.0012 * sin(u * 9.0 + 1.3), POCKET_Y.y, v)
	var x := lerpf(POCKET_X.x, POCKET_X.y, u) + (u - 0.5) * 0.004 * sin(PI * v) + 0.0025 * (1.0 - v) * (1.0 - u)
	return Vector2(x, y)


static func _pocket_pt(u: float, v: float, lift: float) -> Vector3:
	var xy := _pk_xy(u, v)
	var y := xy.y
	var x := xy.x
	var open := POCKET_OPEN * pow(v, 1.4) * pow(maxf(1.0 - pow(2.0 * u - 1.0, 4.0), 0.0), 0.6) + 0.006 * sin(PI * u) * sin(PI * v)
	return F.torso_front(y, x, BIB_D + 0.0035 + open + lift, 1.0)


static func _front_out(p: Vector3) -> Vector3:
	return Vector3(p.x * 0.6, 0.0, 1.0)


static func _bib_mesh() -> ArrayMesh:
	if _cache.has("bib"):
		return _cache["bib"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.group()
	b.paint(Color(0.3, BIB_TOP - WAIST, 1.0, 0.97), P_APRON)
	_plate(b, 16, 18, _bib_pt, _front_out, 0.0032)
	# the bunny's pocket: deep, its top standing open off the bib, its sides closed by little gussets
	b.group()
	b.paint(Color(POCKET_X.y - POCKET_X.x, POCKET_Y.y - POCKET_Y.x, 1.0, 0.8), P_APRON)
	_plate(b, 12, 10, _pocket_pt, _front_out, 0.003, [false, true, true, true])
	for u: float in [0.0, 1.0]:
		b.group()
		var rows := [[], []]
		for k in 9:
			var v := float(k) / 8.0
			rows[0].append(_pocket_pt(u, v, 0.0))
			var xy := _pk_xy(u, v)
			rows[1].append(_bib_pt(inverse_lerp(-0.158, 0.158, xy.x), inverse_lerp(WAIST, BIB_TOP, xy.y), 0.0005))
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(-1.0 if u == 0.0 else 1.0, 0.0, 0.0), false)
	# the straps: from the bib's top corners over her shoulders, crossing on her back to the belt
	b.paint(Color(1, 1, 1, 1), P_LEATHER)
	var ctrl := [Vector2(BIB_TOP - 0.022, 0.62), Vector2(1.83, 0.72), Vector2(1.885, 0.95), Vector2(1.912, 1.3),
			Vector2(1.912, 1.8), Vector2(1.87, 2.22), Vector2(1.78, 2.58), Vector2(1.66, 3.14),
			Vector2(1.52, 3.6), Vector2(1.385, 3.88)]
	for side: float in [-1.0, 1.0]:
		var c3 := []
		for cp: Vector2 in ctrl:
			c3.append(Vector3(cp.x, cp.y * side, 0.0))
		var pts := []
		var nrms := []
		var dd := 0.0085 if side > 0.0 else 0.0115     # (her left strap under the right where they cross)
		for s: Vector3 in K.spline(c3, 48):
			var p := _at_angle(s.x, s.y, dd)
			pts.append(p)
			nrms.append(F.torso_normal(s.x, PI * 0.5 - s.y, 1.0))
		b.group()
		_band(b, pts, nrms, 0.0125, 0.0022)
		# a brass rivet where it meets the bib
		b.group()
		b.paint(Color(1, 1, 1, 1), P_BRASS)
		var rp: Vector3 = pts[2]
		_boss(b, rp + (nrms[2] as Vector3) * 0.002, nrms[2], 0.0052, 0.003, 10)
		b.paint(Color(1, 1, 1, 1), P_LEATHER)
	_cache["bib"] = b.commit()
	return _cache["bib"]


# ================================================================ the apron's skirt (on the coat panels), pockets, treats

const RX := 0.3
const RZ := 0.17
const Z0 := -0.015


static func _skirt_hw(y: float) -> float:
	# (most of the way round her front: her torso's own half width down to her hips, held below them)
	return F.torso_point(clampf(y, F.HIP_Y, 1.4), 0.0, 1.0).x * 0.9 + 0.012 * smoothstep(F.HIP_Y, 0.8, y)


static func _skirt_pt(u: float, v: float, lift: float) -> Vector3:
	var y := lerpf(SKIRT_TOP, HEM_Y, v)
	var x := lerpf(-1.0, 1.0, u) * _skirt_hw(y)
	var yt := maxf(y, 1.0)
	var pt := F.torso_front(yt, x, 0.0095, 1.0)
	var ze := Z0 + RZ * sqrt(maxf(1.0 - (x / RX) * (x / RX), 0.0))
	var t := smoothstep(1.34, 1.05, y)
	var z := lerpf(pt.z, ze, t)
	if y >= 1.0:
		z = maxf(z, pt.z)
	# soft folds, deepening toward the hem
	z += (0.0045 * sin(u * TAU * 2.2 + 0.7) + 0.002 * sin(u * TAU * 4.7 + 2.0)) * smoothstep(1.15, 0.75, y)
	var p := Vector3(lerpf(pt.x, x, t), y, z)
	var nrm := Vector3(x / (RX * RX), 0.0, maxf(z - Z0, 0.01) / (RZ * RZ)).normalized()
	return p + nrm * lift


static func _skirt_weights(p: Vector3) -> Dictionary:
	var h := smoothstep(1.36, 1.02, p.y)
	var sl := smoothstep(-0.16, 0.16, p.x)
	var out := {}
	var base := F.body_weights(p)
	for k in base:
		out[k] = base[k] * (1.0 - h)
	var st: Array = KR.CoatPanels.STANDINS
	out[st[0]] = h * sl + 0.0001
	out[st[1]] = h * (1.0 - sl) + 0.0001
	return F._top4(out)


static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.use(_skirt_weights)
	b.group()
	b.paint(Color(0.4, SKIRT_TOP - HEM_Y, 1.0, 0.9), P_APRON)
	_plate(b, 20, 20, _skirt_pt, _front_out, 0.0035, [false, true, true, true])
	# the two patch pockets (SKIRT_POCKETS), sewn by hand: a little crooked, their mouths standing open
	for pk: Array in SKIRT_POCKETS:
		var f := func(pu: float, pv: float, lift: float) -> Vector3: return _skirt_pocket_pt(pk, pu, pv, lift)
		var a := _skirt_pt(pk[0], pk[2], 0.0)
		var e := _skirt_pt(pk[1], pk[3], 0.0)
		b.group()
		b.paint(Color(absf(e.x - a.x), absf(a.y - e.y), 1.0, 0.8), P_APRON)
		_plate(b, 8, 8, f, _front_out, 0.0028)
	_treats(b)
	_cache["skirt"] = b.commit()
	return _cache["skirt"]


# The skirt's patch pockets: [u0, u1 across, v0 their top, v1 their bottom, tilt (how much lower the top is at u1 than
# at u0), seed]. The left one (her left, +x) holds the carrot, the right one the bone biscuit and the fish.
const SKIRT_POCKETS := [[0.58, 0.88, 0.36, 0.58, 0.012, 1.7], [0.12, 0.42, 0.365, 0.585, -0.009, 4.1]]
const SKIRT_POCKET_OPEN := 0.02     # how far its mouth stands off the skirt at its middle (the treats sit in there)


# Where its top is at pu (the skirt's v), so the shader and the treats agree with the mesh.
static func _skirt_pocket_top(pk: Array, pu: float) -> float:
	return float(pk[2]) + float(pk[4]) * (pu - 0.5)


static func _skirt_pocket_pt(pk: Array, pu: float, pv: float, lift: float) -> Vector3:
	var sd: float = pk[5]
	var vt := _skirt_pocket_top(pk, pu)
	var vb: float = float(pk[3]) + 0.35 * float(pk[4]) * (pu - 0.5) + 0.004 * sin(pu * 6.0 + sd)
	# its sides bow and lean a little (hand-sewn), the bottom corners eased round
	var u := lerpf(float(pk[0]), float(pk[1]), pu) + 0.006 * sin(PI * pv) * (pu - 0.5) * 2.0 * sin(sd) \
			+ 0.004 * (1.0 - pv) * (0.5 - pu)
	var open := SKIRT_POCKET_OPEN * pow(sin(PI * pu), 0.7) * pow(pv, 1.4) + 0.004 * sin(PI * pu) * sin(PI * pv)
	return _skirt_pt(u, lerpf(vb, vt, pv), 0.0035 + open + lift)


# A point in a pocket's mouth: across at pu, `depth` (skirt v) down from its top, `into` (0 the skirt .. 1 the pocket's
# front) between the two.
static func _in_pocket(pk: Array, pu: float, depth: float, into: float) -> Vector3:
	var vt := _skirt_pocket_top(pk, pu)
	var v_pk := clampf(1.0 - depth / (float(pk[3]) - float(pk[2])), 0.0, 1.0)
	var open := SKIRT_POCKET_OPEN * pow(sin(PI * pu), 0.7) * pow(v_pk, 1.4) + 0.004 * sin(PI * pu) * sin(PI * v_pk)
	return _skirt_pt(lerpf(float(pk[0]), float(pk[1]), pu), vt + depth, 0.0035 + open * into)


# The treats in her skirt pockets (Dec 11, Ted: "I'm unclear of what the bone, fish and carrot are supposed to be...
# They're just floating there"): each sits down IN a pocket, between the skirt and the pocket's front, and peeks out of
# its mouth, so the pocket's front hides its lower half: a carrot with its greens (her left), a bone-shaped dog biscuit
# and a little fish treat (her right).
static func _treats(b) -> void:
	var pl: Array = SKIRT_POCKETS[0]
	var pr: Array = SKIRT_POCKETS[1]
	var out := Vector3(0, 0, 1)
	# ---- the carrot: deep in the pocket, its shoulders and greens out of the mouth
	var mouth := _in_pocket(pl, 0.55, 0.0, 0.5)
	var ax := Vector3(0.2, 1.0, 0.04).normalized()
	var L := 0.052
	var cc := mouth - ax * 0.012
	var cx := ax.cross(out).normalized()
	var cz := cx.cross(ax).normalized()
	b.group()
	b.paint(Color("#ef7f22"), P_PAINT)
	b.blob(cc, 7, 10, func(d: Vector3) -> Vector3:
		# widest near its top, tapering to a point; a little flattened front to back (it lies in the pocket)
		var t := (d.y + 1.0) * 0.5
		var w := 0.019 * (0.12 + 0.88 * pow(smoothstep(0.0, 0.85, t), 0.8))
		var ring := 1.0 + 0.04 * sin(t * 40.0)
		return cx * d.x * w * ring + ax * d.y * L + cz * d.z * w * 0.62 * ring)
	b.paint(Color("#4f9a2e"), P_PAINT)
	var tip := cc + ax * L * 0.97
	for k in 5:
		b.group()
		var ang := -0.85 + 0.425 * k
		var dir := (ax * cos(ang) + cx * sin(ang) + out * 0.12 * float(k % 2)).normalized()
		var len := 0.058 + 0.014 * float(k % 3)
		var across := dir.cross(out).normalized()
		var rows := []
		for i in 6:
			var t := float(i) / 5.0
			var c := tip + dir * len * t + Vector3(0, -0.014 * t * t, 0) * absf(ang) + out * 0.004 * t
			var w := 0.0065 * sin(PI * minf(t * 1.1 + 0.05, 1.0))
			rows.append([c - across * w, c + out * 0.0015, c + across * w])
		b.grid(rows, func(_p: Vector3) -> Vector3: return out, false)
	# ---- the bone biscuit (a tan, baked look): half out of the right pocket, leaning out to her right
	var bm := _in_pocket(pr, 0.3, 0.0, 0.5)
	var bax := Vector3(-0.38, 1.0, 0.04).normalized()
	var bc := bm + bax * 0.012
	var bs := Basis(bax.cross(out).normalized(), bax, out)
	b.paint(Color("#d9a866"), P_PAINT)
	b.group()
	_ellipsoid(b, bc, bs, Vector3(0.013, 0.046, 0.0072), 6, 10)
	for e: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			b.group()
			_ellipsoid(b, bc + bax * 0.046 * e + bs.x * 0.0115 * s, bs, Vector3(0.0145, 0.0145, 0.0082), 5, 8)
	# ---- the fish treat (salmon pink): head up out of the pocket, an eye and a mouth, its tail down inside
	var fm := _in_pocket(pr, 0.7, 0.0, 0.5)
	var fax := Vector3(0.3, 1.0, 0.03).normalized()
	var fs := Basis(fax.cross(out).normalized(), fax, out)
	var fc := fm + fax * 0.01
	b.paint(Color("#f08f78"), P_PAINT)
	b.group()
	_ellipsoid(b, fc, fs, Vector3(0.017, 0.034, 0.0058), 6, 10)
	b.group()
	var t0 := fc - fax * 0.03
	var i0: int = b.add(t0)
	var i1: int = b.add(t0 - fax * 0.02 + fs.x * 0.014)
	var i2: int = b.add(t0 - fax * 0.02 - fs.x * 0.014)
	b.tri(i0, i2, i1, out)
	# (an eye, and a little dark line of a mouth at its nose)
	b.group()
	b.paint(Color("#3a1d14"), P_PAINT)
	_ellipsoid(b, fc + fax * 0.017 + fs.x * 0.005 + out * 0.0054, fs, Vector3(0.0022, 0.0022, 0.0013), 4, 6)
	b.group()
	_ellipsoid(b, fc + fax * 0.032 + out * 0.004, fs, Vector3(0.0035, 0.0009, 0.0012), 4, 6)


# ================================================================ the belt, its buckle, the treat pouch

const POUCH_TH := 1.2          # round from her front toward her left
const POUCH_Y := 1.29


static func _belt_mesh() -> ArrayMesh:
	if _cache.has("belt"):
		return _cache["belt"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.group()
	b.paint(Color(1, 1, 1, 1), P_LEATHER)
	var prof := [[0.0, -0.003], [0.08, -0.0005], [0.2, 0.0], [0.8, 0.0], [0.92, -0.0005], [1.0, -0.003]]
	var rows := []
	var uvs := []
	var segs := 60
	for k in prof.size():
		var y := lerpf(BELT_LO, BELT_HI, float(prof[k][0]))
		var row := []
		var uvr := []
		for j in segs:
			var a := TAU * j / segs - PI * 0.5
			row.append(F.torso_out(y, a, BELT_D + float(prof[k][1]), 1.0))
			uvr.append(Vector2(float(j) / segs, float(prof[k][0])))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), true, uvs)
	# the buckle: a brass frame and its prong, the belt's end through it
	var yc := (BELT_LO + BELT_HI) * 0.5
	var c := F.torso_out(yc, PI * 0.5, BELT_D + 0.004, 1.0)
	var n := F.torso_normal(yc, PI * 0.5, 1.0)
	var sx := Vector3(1, 0, 0)
	var sy := n.cross(sx).normalized() * -1.0
	b.paint(Color(1, 1, 1, 1), P_BRASS)
	var hw := 0.027
	var hh := 0.031
	var t := 0.0042
	_box(b, c + sy * (hh - t), sx * hw, sy * t, n * 0.0028)
	_box(b, c - sy * (hh - t), sx * hw, sy * t, n * 0.0028)
	_box(b, c + sx * (hw - t), sx * t, sy * hh, n * 0.0028)
	_box(b, c - sx * (hw - t), sx * t, sy * hh, n * 0.0028)
	_box(b, c + sx * 0.002, sx * 0.0018, sy * (hh - 0.004), n * 0.0034)
	# the pouch on her left hip: a stiff leather box, its flap over the front with a tooled paw print, a brass stud
	b.use(["hips"])
	var pn := F.torso_normal(POUCH_Y, PI * 0.5 - POUCH_TH, 1.0)
	pn = Vector3(pn.x, 0.0, pn.z).normalized()
	var pc := F.torso_th(POUCH_Y, POUCH_TH, 0.0, 1.0) + pn * 0.04
	var pside := Vector3.UP.cross(pn).normalized()
	var pb := Basis(pside, Vector3.UP, pn)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_LEATHER)
	b.blob(pc, 10, 16, func(d: Vector3) -> Vector3:
		var q := pb.inverse() * d
		var e := 6.0
		var r := pow(pow(absf(q.x) / 0.048, e) + pow(absf(q.y) / 0.056, e) + pow(absf(q.z) / 0.024, e), -1.0 / e)
		return pb * (q * r))
	b.group()
	b.paint(Color(1, 1, 1, 0.7), P_LEATHER)
	var flap := func(u: float, v: float, lift: float) -> Vector3:
		var x := lerpf(-0.05, 0.05, u)
		var yy := lerpf(-0.012 - 0.012 * (1.0 - pow(2.0 * u - 1.0, 2.0)), 0.058, v)
		var zz := 0.0265 - 0.02 * smoothstep(0.042, 0.062, yy) + lift
		return pc + pside * x + Vector3.UP * yy + pn * zz
	_plate(b, 10, 8, flap, func(_p: Vector3) -> Vector3: return pn, 0.003)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BRASS)
	_boss(b, pc + Vector3.UP * -0.004 + pn * 0.0285, pn, 0.0068, 0.004, 12)
	_cache["belt"] = b.commit()
	return _cache["belt"]


# ================================================================ legs: work trousers, laced boots (the Lantern Guide's)

static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_TROUSER)
		var rings := []
		for y: float in F.leg_ys(F.LEG_TOP, BOOT_TOP - 0.05):
			var ring := []
			for j in 18:
				ring.append(F.leg_point(side, y, TAU * j / 18.0, (lerpf(0.0055, 0.01, smoothstep(1.03, 0.9, y)) + 0.008 * smoothstep(0.9, 0.6, y)) * lerpf(0.6, 1.0, smoothstep(BOOT_TOP - 0.01, BOOT_TOP + 0.01, y)) + 0.014 * g(y - BOOT_TOP - 0.04, 0.03) * smoothstep(BOOT_TOP, BOOT_TOP + 0.02, y)))
			rings.append(ring)
		b.tube(rings, false)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_BOOT)
		var shaft := []
		var ys := [BOOT_TOP + 0.008, BOOT_TOP + 0.006, BOOT_TOP, 0.34, 0.3, 0.26, 0.22, 0.17, 0.13, 0.1, 0.075]
		var dd := [0.004, 0.019, 0.021, 0.019, 0.016, 0.015, 0.014, 0.013, 0.013, 0.012, 0.011]
		for k in ys.size():
			var ring := []
			var y: float = ys[k]
			for j in 18:
				var a := TAU * j / 18.0
				var yy := y + (0.012 * (0.5 + 0.5 * cos(a)) if k < 3 else 0.0)
				ring.append(F.leg_point(side, yy, a, float(dd[k])))
			shaft.append(ring)
		b.tube(shaft, false)
		_boot_foot(b, side)
	_cache["legs"] = b.commit()
	return _cache["legs"]



# The boot's foot (the Pearly-gates Bouncer's shoe, a touch fuller): rings round it, the sole a slab under it with a
# raised heel and a gap under the arch.
const SHOE_Z0 := -0.13
const SHOE_Z1 := 0.212
const SHOE_W := [[0.0, 0.033], [0.2, 0.037], [0.45, 0.044], [0.62, 0.047], [0.78, 0.044], [0.9, 0.037], [1.0, 0.025]]
const SHOE_TOP := [[0.0, 0.11], [0.1, 0.12], [0.28, 0.122], [0.42, 0.11], [0.58, 0.082], [0.74, 0.064], [0.88, 0.055], [1.0, 0.042]]
const SOLE_TOP := [[0.0, 0.03], [0.22, 0.03], [0.3, 0.022], [0.45, 0.017], [0.6, 0.014], [1.0, 0.013]]


static func _shoe_end(t: float) -> float:
	return pow(maxf(1.0 - pow(absf(2.0 * t - 1.0), 7.0), 0.0), 0.5)


static func _boot_foot(b, side: float) -> void:
	var x0 := F.HIP_X * side
	var nr := 24
	var ns := 18
	var rings := []
	var srings := []
	for i in nr + 1:
		var t := float(i) / nr
		t = 0.5 - 0.5 * cos(t * PI)
		var z := lerpf(SHOE_Z0, SHOE_Z1, t)
		var re := _shoe_end(t)
		var w := K.curve(SHOE_W, t) * re + 0.0004
		var top := K.curve(SHOE_TOP, t)
		var bot := K.curve(SOLE_TOP, t) - 0.001
		var mid := (top + bot) * 0.5
		var hh := (top - bot) * 0.5 * lerpf(0.4, 1.0, re) + 0.0004
		var xin := 0.004 * smoothstep(0.5, 1.0, t)
		var ring := []
		for j in ns:
			var a := TAU * j / ns
			var cx := cos(a)
			var sy := sin(a)
			var e := 2.0 / 2.7
			var px := signf(cx) * pow(absf(cx), e) * w
			var py := signf(sy) * pow(absf(sy), e if sy > 0.0 else 0.45) * hh
			ring.append(Vector3(x0 + px - xin * side, mid + py, z))
		rings.append(ring)
		var sw := K.curve(SHOE_W, t) * re + 0.0034 * lerpf(0.3, 1.0, re)
		var arch := smoothstep(0.24, 0.3, t) * smoothstep(0.5, 0.42, t)
		var s0 := 0.0 + 0.012 * arch
		var s1 := K.curve(SOLE_TOP, t) + 0.0015
		var sring := []
		for j in 10:
			var corner: Vector2 = [Vector2(1, -1), Vector2(1, -0.2), Vector2(1, 0.6), Vector2(0.92, 1), Vector2(0.5, 1),
					Vector2(-0.5, 1), Vector2(-0.92, 1), Vector2(-1, 0.6), Vector2(-1, -0.2), Vector2(-1, -1)][j]
			sring.append(Vector3(x0 + corner.x * sw - xin * side, lerpf(s0, s1, corner.y * 0.5 + 0.5), z))
		srings.append(sring)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BOOT)
	b.tube(rings, true)
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_BOOT)


# ================================================================ her crown: the paw-print halo (friskers_halo.gd)

static func crown(hull: PackedVector3Array) -> Node3D:
	return HALO.crown(hull)


# ================================================================ her wings: soft feathers, cream, honey bars, caramel tips
# (season_summer.gd's feather layout and joints, clear of her back; her own paint)

static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var pal := {}
	for k in WING_PALETTE:
		var c := Color(WING_PALETTE[k])
		pal[k + "_col"] = Vector3(c.r, c.g, c.b)
	var mat := K.material("friskers_wing", WING_SHADER, pal)
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var meshes: Array = SS._wing_meshes(side)
		var joints := [Vector3.ZERO, SS._wj(SS.G_ELBOW, side), SS._wj(SS.G_WRIST, side)]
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


const WING_ROOT := Vector3(0.085, 1.7, -0.14)    # (the women's: choir_cherub.gd's, season_spring.gd's)
const WING_PALETTE := {
	"cream": "#f8ebd4", "honey": "#dca460", "caramel": "#a0663a", "tip": "#764628", "under": "#fdf3e2",
}

const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 cream_col; uniform vec3 honey_col; uniform vec3 caramel_col; uniform vec3 tip_col; uniform vec3 under_col;
varying float kind;
varying vec2 sl;
varying vec4 vc;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
}

float h1(float n) { n = fract(n * 0.1031); n *= n + 33.33; n *= n + n; return fract(n); }

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y;
	float pale = vc.g;
	float deep = vc.b;
	bool top = FRONT_FACING;
	vec3 cream = pow(cream_col, vec3(2.2));
	vec3 honey = pow(honey_col, vec3(2.2));
	vec3 caramel = pow(caramel_col, vec3(2.2));
	vec3 tipc = pow(tip_col, vec3(2.2));
	vec3 under = pow(under_col, vec3(2.2));
	vec3 col = cream;
	if (kind > 2.5) {
		// the leading edge: little cream feathers in offset scallops, a honey blush
		col = mix(cream, honey, 0.2);
		vec2 sp = vec2(UV.y * 150.0, UV.x * 14.0);
		sp.x += 0.5 * floor(sp.y);
		float sc = length(vec2(fract(sp.x) - 0.5, (fract(sp.y) - 0.15) * 0.6));
		float scf = smoothstep(0.25, 0.9, fwidth(sp.x));
		col *= mix(0.88 + 0.14 * smoothstep(0.15, 0.5, sc), 0.96, scf);
	} else {
		float av = abs(v);
		// a warm honey wash over the coverts and the flight feathers' middles, paler to the leading edge
		float wash = (kind > 1.5 ? 0.75 : 0.5 + 0.35 * deep) * (1.0 - pale * 0.6);
		col = mix(cream, honey, wash * smoothstep(0.05, 0.5, u));
		// soft bars across the flight feathers (two or three, out of step from feather to feather)
		if (kind < 1.5) {
			float ph = u * (kind < 0.5 ? 4.0 : 3.0) + h1(seed * 13.0) * 0.25;
			float bar = smoothstep(0.62, 0.8, 0.5 + 0.5 * sin(ph * 6.2832)) * smoothstep(0.25, 0.45, u) * (1.0 - smoothstep(0.86, 0.92, u));
			col = mix(col, caramel, bar * 0.45);
			// caramel to brown tips
			col = mix(col, mix(caramel, tipc, 0.5), smoothstep(0.86, 0.97, u) * (kind < 0.5 ? 0.85 : 0.65));
		} else {
			// the coverts: a darker honey scallop at each feather's end
			col = mix(col, caramel, smoothstep(0.78, 0.96, u) * 0.3);
		}
		if (!top) {
			// beneath: soft and pale
			col = mix(col, under, 0.55);
		}
		// barbs sweeping out from the quill (faded where they would shimmer)
		float bph = (u * len - av * 0.025) * 650.0;
		float barbs = 0.5 + 0.5 * sin(bph + seed * 40.0);
		barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(bph) / 6.2832));
		col *= 0.93 + 0.1 * barbs;
		// the quill: a fine pale line
		float rw = mix(0.03, 0.008, u);
		float rl = (1.0 - smoothstep(rw, rw + 2.0 * fwidth(v), av)) * (1.0 - smoothstep(0.75, 0.95, u));
		col = mix(col, cream * 1.05, rl * 0.5);
		// soft shading: the covered root darker, the vane's edge a touch darker, each feather a hair different
		col *= 1.0 - 0.2 * (1.0 - smoothstep(0.0, 0.45, u)) * (kind > 1.5 ? 0.7 : 1.0);
		col *= 1.0 - 0.08 * smoothstep(0.7, 1.0, av);
		col *= 0.95 + 0.1 * h1(seed * 29.0);
	}
	ALBEDO = clamp(col, 0.0, 1.0);
	ROUGHNESS = 0.72;
	SPECULAR = 0.3;
	BACKLIGHT = honey * 0.2;
	RIM = 0.25;
	RIM_TINT = 0.4;
}
"""

# ================================================================ the material

static func material(skin: String, two_sided: bool, no_shadows := false) -> ShaderMaterial:
	var params := {"skin_col": Color(skin)}
	for k in PALETTE:
		if k != "skin":
			params[k + "_col"] = Color(PALETTE[k])
	return K.material("friskers_w" + ("2" if two_sided else "") + ("n" if no_shadows else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "", ", shadows_disabled" if no_shadows else ""]) + _code(), params)


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var s := SHADER.replace("$SLEEVE_X", "%.4f" % SLEEVE_X)
	s = s.replace("$POCKET", "vec4(%.4f, %.4f, %.4f, %.4f)" % [POCKET_X.x, POCKET_X.y, POCKET_Y.x, POCKET_Y.y])
	for i in 2:
		var pk: Array = SKIRT_POCKETS[i]
		s = s.replace("$SKPK%d" % i, "vec4(%.4f, %.4f, %.4f, %.4f)" % [pk[0], pk[1], pk[2], pk[3]])
		s = s.replace("$SKTILT%d" % i, "%.4f" % float(pk[4]))
	_cache["code"] = s
	return s


const SHADER := """
uniform vec3 skin_col;
uniform vec3 shirt_col; uniform vec3 shirt_shade_col; uniform vec3 check_a_col; uniform vec3 check_b_col;
uniform vec3 apron_col; uniform vec3 apron_dark_col; uniform vec3 stitch_col;
uniform vec3 leather_col; uniform vec3 leather_dark_col;
uniform vec3 brass_col; uniform vec3 brass_dark_col; uniform vec3 brass_hi_col;
uniform vec3 trouser_col; uniform vec3 patch_col; uniform vec3 boot_col; uniform vec3 sole_col; uniform vec3 lace_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

const float SLEEVE_X = $SLEEVE_X;
const vec4 POCKET = $POCKET;
// the skirt's patch pockets: u0, u1, v0 (top), v1; and how much lower the top is at u1
const vec4 SKPK0 = $SKPK0;
const vec4 SKPK1 = $SKPK1;
const float SKTILT0 = $SKTILT0;
const float SKTILT1 = $SKTILT1;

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

float neck_y(float th) { return 1.902 - 0.042 * exp(-(th / 0.62) * (th / 0.62)); }

vec3 skin(vec3 p) { return skin_col * (0.97 + 0.05 * n3(p * 120.0)); }

// cloth shading: toward its shade at turning edges and undersides, so it reads as cloth and never blows out flat
vec3 shade(vec3 c, vec3 dark, vec3 n, vec3 view, mat4 ivm) {
	float facing = clamp(dot(n, view), 0.0, 1.0);
	vec3 wn = (ivm * vec4(n, 0.0)).xyz;
	c = mix(dark, c, 0.55 + 0.45 * pow(facing, 0.55));
	return c * (0.86 + 0.14 * smoothstep(-0.7, 0.6, wn.y));
}

// soft flannel: a rust check with fine sage lines over cream, a brushed twill; uv in metres (along, across)
vec3 flannel(vec2 uv, vec3 p) {
	float P = 0.056;
	vec2 f = uv / P;
	float far_ = smoothstep(0.12, 0.35, max(fwidth(f.x), fwidth(f.y)));
	vec2 fr = fract(f);
	float sa = 1.0 - smoothstep(0.17, 0.21, abs(fr.x - 0.5));
	float sb = 1.0 - smoothstep(0.17, 0.21, abs(fr.y - 0.5));
	float la = 1.0 - smoothstep(0.02, 0.045, abs(fr.x - 0.08));
	float lb = 1.0 - smoothstep(0.02, 0.045, abs(fr.y - 0.08));
	vec3 rust = mix(shirt_col, check_a_col, 0.62);
	vec3 c = shirt_col;
	c = mix(c, rust, max(sa, sb) * 0.85);
	c = mix(c, check_a_col * 0.9, sa * sb * 0.8);
	c = mix(c, mix(c, check_b_col, 0.85), max(la, lb));
	vec3 avg = mix(shirt_col, check_a_col, 0.42);
	c = mix(c, avg, far_);
	float tw = 0.5 + 0.5 * sin((uv.x + uv.y) * 2600.0);
	tw = mix(tw, 0.5, smoothstep(0.3, 1.0, fwidth((uv.x + uv.y) * 2600.0)));
	return c * (0.95 + 0.05 * tw + 0.04 * (n3(p * 40.0) - 0.5));
}

// canvas: a firm twill, a few soft blotches
vec3 canvas(vec3 p, vec3 base) {
	float k = 2200.0;
	float tw = 0.5 + 0.5 * sin((p.x + p.y + p.z) * k);
	tw = mix(tw, 0.5, smoothstep(0.3, 1.0, fwidth((p.x + p.y + p.z) * k)));
	return base * (0.94 + 0.06 * tw + 0.07 * (n3(p * 30.0) - 0.5));
}

// leather: fine grain, a little worn lighter on top
vec3 leather(vec3 p, vec3 n, vec3 view) {
	float facing = clamp(dot(n, view), 0.0, 1.0);
	vec3 c = mix(leather_dark_col, leather_col, 0.4 + 0.6 * pow(facing, 0.7));
	return c * (0.92 + 0.1 * n3(p * 500.0) + 0.06 * (n3(p * 40.0) - 0.5));
}

vec3 brassc(vec3 n, vec3 view, mat4 ivm) {
	vec3 rv = (ivm * vec4(reflect(-view, n), 0.0)).xyz;
	float sky = smoothstep(-0.3, 0.8, rv.y);
	float fres = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	vec3 c = mix(brass_dark_col, brass_col, 0.45 + 0.55 * sky);
	return mix(c, brass_hi_col, fres * 0.4 + 0.2 * pow(sky, 6.0));
}

// a paw print (q in units of its main pad's half width): 1 inside
float paw(vec2 q) {
	float pad = length((q - vec2(0.0, -0.25)) / vec2(1.0, 0.78)) - 1.0;
	float m = inside(pad);
	for (int i = 0; i < 4; i++) {
		float a = -0.95 + 0.633 * float(i);
		vec2 c = vec2(sin(a) * 1.45, 0.75 + cos(a) * 0.62);
		m = max(m, inside(length((q - c) / vec2(0.42, 0.5)) - 1.0));
	}
	return m;
}

// topstitching round a panel: uv over it, sz its size (m); a dashed line `in` from its edge
float stitches(vec2 uv, vec2 sz, float in_) {
	vec2 e = min(uv, 1.0 - uv) * sz;
	float d = min(e.x, e.y);
	float along = e.x < e.y ? uv.y * sz.y : uv.x * sz.x;
	float dash = smoothstep(0.25, 0.35, fract(along / 0.008)) * (1.0 - smoothstep(0.7, 0.8, fract(along / 0.008)));
	float far_ = smoothstep(0.2, 0.6, fwidth(along / 0.008));
	return band(d - in_, 0.0009) * mix(dash, 0.5, far_);
}

// the same, sewn by hand (Dec 11): the line wanders a millimetre or so in and out, the stitches a little uneven
float hand_stitches(vec2 uv, vec2 sz, float in_, float seed) {
	vec2 e = min(uv, 1.0 - uv) * sz;
	float d = min(e.x, e.y);
	float along = e.x < e.y ? uv.y * sz.y + seed : uv.x * sz.x + seed * 1.7;
	float wob = 0.0009 * sin(along * 260.0 + seed * 3.0) + 0.0006 * sin(along * 610.0 + seed);
	float ph = along / 0.008 + 0.18 * sin(along * 900.0 + seed * 5.0);
	float dash = smoothstep(0.22, 0.34, fract(ph)) * (1.0 - smoothstep(0.68, 0.8, fract(ph)));
	float far_ = smoothstep(0.2, 0.6, fwidth(ph));
	return band(d - in_ - wob, 0.0009) * mix(dash, 0.5, far_);
}

void fragment() {
	vec3 c = vec3(1.0);
	float rough = 0.85;
	float spec = 0.3;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float rim = 0.1;
	vec3 nv = normalize(NORMAL);
	float a = vcol.a;
	vec3 skn = skin(rp);
	vec3 skin_back = skin_col * vec3(0.8, 0.4, 0.28) * 0.24;
	if (part < 0.5) {
		c = skn;
		rough = 0.5;
		spec = 0.42;
		back = skin_back;
		rim = 0.2;
	} else if (part < 1.5) {
		// the shirt, the placket down its front, the skin above its neckline (under the collar's band)
		float th = atan(rp.x, rp.z);
		// (Dec 11, Ted: "the armpit-shoulder-chest-merging area of the shirt looks stretched and distorted": the check
		// was measured straight up and round her middle everywhere, so over the shoulders and round the arm's root it
		// smeared. Now it is cut as a shirt is: set-in sleeves (past the armhole seam the check runs round the arm, as
		// on the arm itself) and a yoke over the shoulders (the check measured over the shoulder), each seam stitched.)
		float ax0 = abs(rp.x);
		float ph = atan(rp.y - 1.821, rp.z);
		float rr = length(vec2(rp.y - 1.821, rp.z));
		float seam_x = 0.19 + 0.016 * sin(ph);
		float in_sl = step(seam_x, ax0) * step(rr, 0.17);
		float yoke_y = mix(1.795, 1.775, step(rp.z, 0.0));
		float in_yk = step(yoke_y, rp.y) * (1.0 - in_sl);
		vec2 fuv = vec2(th * 0.16, rp.y);
		if (in_sl > 0.5) {
			fuv = vec2(ax0, ph * mix(0.07, rr, smoothstep(0.3, 0.2, ax0)));
		} else if (in_yk > 0.5) {
			fuv = vec2(rp.x, atan(rp.y - 1.68, rp.z) * 0.2);
		}
		c = shade(flannel(fuv, rp), shirt_shade_col, nv, VIEW, INV_VIEW_MATRIX);
		// the seams: a shaded fold and a line of topstitching beside each
		float sm_s = (ax0 - seam_x) * step(rr, 0.17);
		float sm_y = (rp.y - yoke_y) * step(ax0, seam_x);
		float seam = max(band(sm_s, 0.0008), band(sm_y, 0.0008));
		float sst = max(band(sm_s - 0.004, 0.0005), band(sm_y - 0.004, 0.0005));
		c = mix(c, shirt_shade_col * 0.7, seam * 0.6);
		c = mix(c, shirt_shade_col * 0.85, sst * 0.5);
		float plk = (1.0 - smoothstep(0.0095, 0.0115, abs(rp.x))) * step(0.0, rp.z) * step(1.74, rp.y);
		c = mix(c, shade(shirt_col * 0.97, shirt_shade_col, nv, VIEW, INV_VIEW_MATRIX), plk);
		c = mix(c, shirt_shade_col * 0.8, band(abs(rp.x) - 0.0105, 0.0006) * step(0.0, rp.z) * step(1.74, rp.y));
		back = shirt_col * 0.1;
		// tucked in: below the belt, her trousers
		float tr = 1.0 - smoothstep(1.356, 1.364, rp.y);
		c = mix(c, shade(canvas(rp * vec3(1.0, 1.3, 1.0), trouser_col), trouser_col * 0.55, nv, VIEW, INV_VIEW_MATRIX), tr);
		back = mix(back, trouser_col * 0.08, tr);
		// the trousers' seat (Dec 13): a pointed back yoke and the centre seam running down into the cleft between her
		// cheeks (a shaded fold with double topstitching), the cloth a little shaded where it is drawn in there (Dec 14: all
		// of it finer, Ted: "the (too) thick seam")
		float bk = tr * smoothstep(-0.01, -0.035, rp.z);
		float yk_d = rp.y - (1.262 + 0.42 * abs(rp.x));
		float cs = band(rp.x, 0.0005);
		float cst = band(abs(rp.x) - 0.003, 0.0003) * step(rp.y, 1.35);
		float yk = band(yk_d, 0.0008) * step(abs(rp.x), 0.21);
		float ykst = band(yk_d + 0.0045, 0.00045) * step(abs(rp.x), 0.21) * step(0.006, abs(rp.x));
		float drawn = (1.0 - smoothstep(0.0, 0.008, abs(rp.x))) * smoothstep(1.19, 1.06, rp.y);
		c *= 1.0 - 0.12 * drawn * bk;
		c = mix(c, trouser_col * 0.55, max(cs, yk) * 0.6 * bk);
		c = mix(c, mix(trouser_col, vec3(0.93, 0.84, 0.64), 0.55), max(cst, ykst) * 0.45 * bk);
		float sk = smoothstep(neck_y(th) - 0.002, neck_y(th) + 0.002, rp.y);
		if (sk > 0.0) {
			// (the same warm shade as her head's neck: the two overlap up there and must match; friskers_head.gd)
			vec3 wn = normalize((INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz);
			float w = max(0.5, smoothstep(0.35, -0.25, dot(wn, normalize(vec3(0.3, 0.9, 0.35)))));
			vec3 nk = skn * mix(vec3(1.0), vec3(1.04, 0.84, 0.76), 0.6 * w);
			c = mix(c, nk, sk);
			emit = mix(emit, skin_col * vec3(1.0, 0.62, 0.5) * pow(0.13 * w, 1.0 / 2.2), sk);
			back = mix(back, vec3(0.66, 0.52, 0.5), sk);
			rough = mix(rough, 0.55, sk);
			spec = mix(spec, 0.4, sk);
			rim = mix(rim, 0.0, sk);
		}
	} else if (part < 2.5) {
		// the arm: the sleeve's check in to SLEEVE_X, bare forearms beyond
		float ax = abs(rp.x);
		float sl = 1.0 - smoothstep(SLEEVE_X - 0.002, SLEEVE_X + 0.002, ax);
		vec3 sc = shade(flannel(vec2(ax, atan(rp.y - 1.821, rp.z) * 0.07), rp), shirt_shade_col, nv, VIEW, INV_VIEW_MATRIX);
		c = mix(skn, sc, sl);
		rough = mix(0.5, 0.85, sl);
		spec = mix(0.42, 0.3, sl);
		back = mix(skin_back, shirt_col * 0.1, sl);
		rim = mix(0.2, 0.1, sl);
	} else if (part < 3.5) {
		// a rolled cuff or the collar's band: the check's paler inside, soft creases
		vec3 fc = flannel(vec2(atan(rp.y - 1.821, rp.z) * 0.07 + rp.y * 0.0, abs(rp.x) * 1.0 + rp.y), rp);
		c = shade(mix(fc, shirt_col, 0.45), shirt_shade_col, nv, VIEW, INV_VIEW_MATRIX);
		back = shirt_col * 0.1;
	} else if (part < 4.5) {
		// the apron's canvas; cream topstitching round each panel; the pocket's inside dark; the paw print on her breast
		c = shade(canvas(rp, apron_col), apron_dark_col, nv, VIEW, INV_VIEW_MATRIX);
		vec2 sz = vcol.rg;
		float st = stitches(UV, sz, 0.0065);
		if (a > 0.95 && a < 0.99 && rp.y > 1.38) {
			// the bib: a paw print stitched in cream on her left breast; behind the pocket's mouth, the dark inside
			vec2 pq = (vec2(rp.x, rp.y) - vec2(0.07, 1.737)) / 0.012;
			float pw = paw(pq);
			c = mix(c, stitch_col * (0.92 + 0.08 * n3(rp * 900.0)), pw * 0.92);
			float inpk = step(POCKET.x + 0.004, rp.x) * step(rp.x, POCKET.y - 0.004) * step(POCKET.z + 0.02, rp.y) * step(rp.y, POCKET.w + 0.002);
			c = mix(c, apron_dark_col * 0.35, inpk);
		}
		if (a > 0.75 && a < 0.85) {
			// a pocket, sewn by hand: its topstitching wanders and the stitches are uneven; a turned hem across its top
			// (a double line of stitching, not quite level), its edge a touch lighter
			float sd = floor(sz.x * 997.0);
			st = hand_stitches(UV, sz, 0.0065, sd);
			float hy = (1.0 - UV.y) * sz.y - 0.0125 - 0.0018 * (UV.x - 0.5) + 0.0007 * sin(UV.x * sz.x * 240.0 + sd);
			float hph = UV.x * sz.x / 0.008 + 0.15 * sin(UV.x * sz.x * 800.0 + sd);
			float hdash = smoothstep(0.22, 0.34, fract(hph)) * (1.0 - smoothstep(0.68, 0.8, fract(hph)));
			st = max(st, band(hy, 0.0009) * mix(hdash, 0.5, smoothstep(0.2, 0.6, fwidth(hph))) * step(0.012, min(UV.x, 1.0 - UV.x) * sz.x));
			c *= 1.0 + 0.06 * smoothstep(0.9, 1.0, UV.y);
		}
		if (a > 0.85 && a < 0.95) {
			// the skirt: a deeper hem band near its bottom
			c = mix(c, c * 0.86, band((1.0 - UV.y) * sz.y - 0.018, 0.0012));
			// the dark inside of each patch pocket, seen down its open mouth
			for (int i = 0; i < 2; i++) {
				vec4 pk = i == 0 ? SKPK0 : SKPK1;
				float tl = i == 0 ? SKTILT0 : SKTILT1;
				float pu = (UV.x - pk.x) / (pk.y - pk.x);
				float vt = pk.z + tl * (pu - 0.5);
				float ins = step(0.03, pu) * step(pu, 0.97) * smoothstep(vt + 0.001, vt + 0.012, UV.y) * step(UV.y, pk.w);
				c = mix(c, apron_dark_col * 0.3, ins);
			}
		}
		c = mix(c, stitch_col, st * 0.85);
		back = apron_col * 0.12;
	} else if (part < 5.5) {
		c = leather(rp, nv, VIEW);
		rough = 0.55;
		spec = 0.4;
		if (a < 0.8) {
			// the pouch's flap: a tooled paw print pressed in, a stitched edge
			float pw = paw((UV - vec2(0.5, 0.52)) * vec2(1.0, 1.15) / 0.11);
			c = mix(c, leather_dark_col * 0.9, pw * 0.75);
			c = mix(c, stitch_col * 0.75, stitches(UV, vec2(0.1, 0.07), 0.005) * 0.8);
		}
	} else if (part < 6.5) {
		c = brassc(nv, VIEW, INV_VIEW_MATRIX);
		rough = 0.3;
		metal = 0.65;
		spec = 0.6;
	} else if (part < 7.5) {
		// work trousers: brown twill, a darker patch stitched over each knee
		c = shade(canvas(rp * vec3(1.0, 1.3, 1.0), trouser_col), trouser_col * 0.55, nv, VIEW, INV_VIEW_MATRIX);
		float sd = rp.x > 0.0 ? 1.0 : -1.0;
		vec2 kq = vec2(rp.x - 0.142 * sd, rp.y - 0.615);
		float front = smoothstep(0.0, 0.03, rp.z - 0.0);
		float pk = max(abs(kq.x) - 0.042, abs(kq.y) - 0.055);
		float pin = inside(pk) * front;
		c = mix(c, shade(canvas(rp * 1.7, patch_col), patch_col * 0.6, nv, VIEW, INV_VIEW_MATRIX), pin);
		float edge = band(pk + 0.005, 0.0008) * front;
		float dash = smoothstep(0.3, 0.4, fract((kq.x + kq.y) / 0.008));
		c = mix(c, stitch_col * 0.8, edge * dash * 0.8);
		back = trouser_col * 0.08;
	} else if (part < 8.5) {
		// boots: leather, laced up the front, a chunky dark sole
		c = leather(rp, nv, VIEW) * (boot_col / max(leather_col, vec3(0.01)));
		rough = 0.5;
		spec = 0.45;
		if (a < 0.75) {
			c = sole_col * (0.9 + 0.15 * n3(rp * 300.0));
			rough = 0.8;
			spec = 0.2;
		} else {
			float sd = rp.x > 0.0 ? 1.0 : -1.0;
			float lx = rp.x - 0.1453 * sd;
			float s;
			float w;
			bool laced = false;
			if (rp.y > 0.1) {
				float zc = mix(-0.064, 0.017, smoothstep(0.15, 0.61, rp.y));
				laced = rp.z > zc + 0.02 && rp.y < 0.375;
				s = rp.y;
				w = 0.014;
			} else {
				laced = rp.z > 0.0 && rp.z < 0.11 && rp.y > 0.055;
				s = rp.z;
				w = 0.012;
			}
			if (laced) {
				float f = fract(s / 0.024);
				float x1 = (f - 0.5) * 2.0 * w;
				float lace = max(band(lx - x1, 0.0018), band(lx + x1, 0.0018)) * step(abs(lx), w);
				float tongue = 1.0 - smoothstep(w * 0.8, w * 1.05, abs(lx));
				c = mix(c, c * 0.7, tongue * 0.6);
				float eye = inside(length(vec2(abs(lx) - w, (f - 0.5) * 0.024)) - 0.0024);
				c = mix(c, lace_col, lace);
				if (eye > 0.5) { c = brassc(nv, VIEW, INV_VIEW_MATRIX); metal = 0.6; rough = 0.3; }
			}
			// the shaft's top: a padded collar band
			c = mix(c, leather_dark_col * 0.9, band(rp.y - 0.372, 0.006) * step(0.3, rp.y));
		}
	} else {
		// the treats: their own colours (COLOR as seen), a baked or fresh look
		c = vcol.rgb * (0.92 + 0.12 * n3(rp * 260.0));
		rough = 0.6;
		spec = 0.35;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	METALLIC = metal;
	EMISSION = pow(clamp(emit, 0.0, 4.0), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
