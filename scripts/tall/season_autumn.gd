# Autumn of the Four Seasons (angel; Ted's Dec 8 pick: Mother Nature as Spring, Summer, Autumn, Winter, against the four
# Elementals). A warm harvest angel, motherly and a little playful. Her head is season_autumn_head.gd (auburn hair in a
# thick braid over her left shoulder, amber-brown eyes, freckles, a maple leaf caught in her hair); this file is
# everything else, built from the concept pictures' mood (tools/previews/concepts/beasts/season_autumn_*.png, reference
# only):
#   - layered robes: a cream linen bodice embroidered down its front with a vine of little leaves in gold, rust and
#     crimson thread, a russet band round its soft scoop neckline; fitted rust sleeves in a fine rib with little flared
#     amber cuffs cut into leaf points; a burgundy velvet sash at her waist clasped by a gold maple leaf;
#   - two skirts to the floor: a cream underskirt deepening to amber toward its hem, embroidered leaves drifting down it
#     and a band of them round the hem; over it an overskirt open down her front, rust at the waist deepening through
#     russet to burgundy at the hem, lined in amber, its hem cut into leaf-tip dags (each one veined in gold thread);
#   - a short cape over her shoulders (cream wool, lined russet, a border of embroidered leaves), longer behind, open in
#     front and fastened at her collarbones by two gold oak leaves and a gold acorn on a fine chain; its hood lies down
#     on her back between her wings;
#   - whimsy: a little jack-o'-lantern pumpkin hanging from her sash at her left hip on a wire bail (it hangs by gravity
#     off the hips bone and swings: HANG), its carved grin glowing, a curly vine and a leaf on its stem;
#   - legs in cream stockings, soft brown leather slippers (hidden by the gown until she runs or jumps);
#   - wings (wings()): articulated angel wings in span sections (Arm, Forearm, Hand, as glass_saint.gd's) built of
#     overlapping autumn leaves: long toothed leaves for the flight feathers, oak and maple leaves for the coverts, gold
#     along the leading edge deepening through orange and red to crimson toward the tips; the leading edge a twig;
#   - crown (crown()): a wreath of maple and oak leaves on a twisted twig, with acorns and clusters of red rowan berries.
# Her figure is tall_figure.gd's (F): the bodice IS the figure's torso (painted), the sleeves its arms; the skirts are long
# bells (as glass_saint.gd's) on F.skirt_rule, and a GownModifier shortens the legs' swing so no knee comes through.
# Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her left, the T-pose), skinned by K's Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/season_autumn_head.gd")
const NAME := "SeasonAutumn"
const LABEL := "Autumn"
const ROLE := "angel"
const CROWN := "harvest_wreath"
const CROWN_LABEL := "Harvest wreath"

# Her crouch (TallRig.crouch): a sinking curtsey under a floor-length gown, as glass_saint.gd's.
const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -22.0], "upperleg.r": [Vector3.RIGHT, -22.0],
		"lowerleg.l": [Vector3.RIGHT, 50.0], "lowerleg.r": [Vector3.RIGHT, 50.0],
		"foot.l": [Vector3.RIGHT, -28.0], "foot.r": [Vector3.RIGHT, -28.0],
		"spine": [Vector3.RIGHT, 14.0], "chest": [Vector3.RIGHT, 8.0], "head": [Vector3.RIGHT, -14.0],
	},
	"drop": 0.095,
}

# Colours as seen (the shaders turn them linear). Her skin is her head's (so nothing parts at the neck or wrists).
const PALETTE := {
	"skin": "#f4d3bc",
	"cream": "#f1e3c6", "cream_dark": "#cdb58c", "linen": "#f6ead2",
	"rust": "#b5531f", "russet": "#93361a", "burgundy": "#62161a", "amber": "#e0922a", "amber_light": "#f0bc5a",
	"velvet": "#6e1a1e", "gold": "#d9a640", "gold_light": "#fff0b0", "thread": "#e8b440",
	"stockings": "#efe0c8", "leather": "#6a3c1e",
	"pumpkin": "#ef7d16", "pumpkin_dark": "#a8420a", "glow": "#ffb040", "stem": "#6a6a2a", "bark": "#5a3a22",
	"berry": "#d8261c", "cape": "#c47f2e",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_BODICE := 1.0     # the torso: cream linen, its embroidered vine; skin above the neckline
const P_ARM := 2.0        # the fitted sleeve (the figure's arm, painted)
const P_CUFF := 3.0       # the flared cuffs (UV.y 0 at the wrist .. 1 at the leaf points)
const P_GOLD := 4.0       # gold; COLOR.a 1 plain
const P_SKIRT := 5.0      # the underskirt
const P_STOCK := 6.0
const P_SHOE := 7.0
const P_OVER := 8.0       # the overskirt (open in front); COLOR.a 0.5 the cord along its opening
const P_CAPE := 9.0       # the cape (UV metres from its front edges and hem); COLOR.a 0.5 the hood, 0.25 a rolled edge
const P_BELT := 11.0      # the velvet sash
const P_PUMPKIN := 12.0   # the lantern-pumpkin's skin (UV: x round it from its face, y up it)
const P_STEM := 13.0      # stalks, vines, the bail's wire
const P_LEAF := 14.0      # a leaf card: COLOR (warmth, seed, kind / 2, aspect), UV the leaf (H.LEAF_CODE)
const P_GLEAF := 15.0     # a gold leaf (the clasps): the same card cut by the leaf's shape, in gold

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	_figure()
	_add(sk, slot, role, skin_hex)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


# Her figure: a C cup; a soft scoop neckline (NECK_V: its lowest point, half width at the top, shape).
const NECK_V := [1.728, 0.088, 2.2]


static func _figure() -> void:
	F.use_cup(F.CUP_C)
	F.use_open(NECK_V[0], NECK_V[1], NECK_V[2])


static func _add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin := skin_hex if skin_hex != "" else str(PALETTE["skin"])
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
		"upper":
			K.put(sk, "Autumn_Body", _body_mesh(), material(skin, false))
			K.put(sk, "Autumn_Bare", _bare_mesh(), material(skin, false, true))
			K.put(sk, "Autumn_Cape", _cape_mesh(), material(skin, true))
			K.put(sk, "Autumn_Hood", _hood_mesh(), material(skin, true))
			K.put(sk, "Autumn_Trims", _trims_mesh(), material(skin, true))
		"lower":
			K.put(sk, "Autumn_Skirt", _skirt_mesh(), material(skin, true))
			K.put(sk, "Autumn_Overskirt", _over_mesh(), material(skin, true))
			K.put(sk, "Autumn_Legs", _legs_mesh(), material(skin, false))
			# (a floor-length gown: the legs keep less than half their swing, as glass_saint.gd's)
			var gown: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			gown.name = "Gown"
			gown.set("keep", {"upperleg.l": 0.42, "upperleg.r": 0.42, "lowerleg.l": 0.28, "lowerleg.r": 0.28})
			gown.set("crouched", {"upperleg.l": 0.06, "upperleg.r": 0.06, "lowerleg.l": 0.04, "lowerleg.r": 0.04})
			sk.add_child(gown)
			var lf := _lamp_frame()
			var att := K.hang(sk, "hips", "Autumn_Pumpkin", _pumpkin_mesh(), _hang_mat(skin, lf[0], lf[1], 0.7))
			# a little warm light from its grin (it rides the hips; the pumpkin swings in the shader)
			var l := OmniLight3D.new()
			l.name = "PumpkinLight"
			l.light_color = Color(1.0, 0.65, 0.3)
			l.light_energy = 0.07
			l.omni_range = 0.3
			l.light_specular = 0.0
			l.light_volumetric_fog_energy = 0.0
			l.shadow_enabled = false
			l.position = (lf[2] as Vector3) + (lf[1] as Vector3) * 0.04
			(att.get_child(0) as Node3D).add_child(l)
			for mi in att.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func hull() -> PackedVector3Array:
	return H.hull()


# ================================================================ small tools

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


static func _torus(b, c: Vector3, nrm: Vector3, R: float, r: float, n := 12, m := 5) -> void:
	var nn := nrm.normalized()
	var xa := nn.cross(Vector3.UP if absf(nn.y) < 0.9 else Vector3.RIGHT).normalized()
	var ya := nn.cross(xa)
	var rows := []
	for i in n + 1:
		var a := TAU * float(i % n) / n
		var q := c + (xa * cos(a) + ya * sin(a)) * R
		var d := (q - c).normalized()
		var row := []
		for j in m:
			var bb := TAU * float(j) / m
			row.append(q + d * cos(bb) * r + nn * sin(bb) * r)
		rows.append(row)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3:
		var f := p - c
		var fp := f - nn * f.dot(nn)
		return p - (c + fp.normalized() * R), true)


static func _hit(tm: TriangleMesh, from: Vector3, to: Vector3) -> Array:
	var r := tm.intersect_segment(from, to)
	if r.is_empty():
		return []
	var n: Vector3 = (r["normal"] as Vector3).normalized()
	if n.dot(from - (r["position"] as Vector3)) < 0.0:
		n = -n
	return [r["position"], n]


# An acorn (nut and scaly cap) at `c`, hanging along `dir`, `s` its size (1 about 2 cm long): the nut painted `nut`,
# the cap `cap` (part ids and COLOR as the caller's shader wants).
static func acorn(b, c: Vector3, dir: Vector3, s: float, nut: Array, cap: Array) -> void:
	var y := dir.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	b.paint(nut[0], nut[1])
	b.group()
	b.blob(c, 5, 9, func(d: Vector3) -> Vector3:
		var q := Vector3(d.x * 0.0068, d.y * 0.0078 + 0.0016 * d.y * d.y, d.z * 0.0068) * s
		return x * q.x + y * q.y + z * q.z)
	b.paint(cap[0], cap[1])
	b.group()
	b.blob(c - y * 0.0046 * s, 5, 9, func(d: Vector3) -> Vector3:
		var up := maxf(-d.y, 0.0)
		var r := 0.0072 * sqrt(maxf(1.0 - pow(up, 2.4), 0.0)) + 0.0004
		var hy := -0.0052 * up + 0.0016 * maxf(d.y, 0.0)
		var hv := Vector2(d.x, d.z)
		hv = hv.normalized() * r if hv.length() > 1e-5 else Vector2.ZERO
		return (x * hv.x + y * hy + z * hv.y) * s)
	b.group()
	b.round_tube([c - y * 0.0098 * s, c - y * 0.0135 * s + x * 0.001 * s], y, 4, func(_t: float) -> float: return 0.0011 * s, true)


# ================================================================ the body: bodice, arms (the fitted sleeves), hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.paint(Color(1, 1, 1), P_BODICE)
	# (under the sash and the skirts the torso is never seen: coarser there)
	F.torso(b, 48, 1.0, 0.0, 1.395, F.TOP_Y)
	b.group()
	F.torso(b, 20, 1.0, 0.0, F.CROTCH_Y, 1.395)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_ARM)
		F.arm(b, side, P_BODICE, 20)
		b.group()
		b.paint(Color(1, 1, 1), P_SKIN)
		F.hand(b, side)
	_split_bare(F.true_normals(b, b.commit(), true))
	return _cache["body"]


# Her bare skin above the neckline (and the band along it) is its own shadowless mesh, as glass_saint.gd's Saint_Bare:
# the jaw's shadow on it dithered grey, and beside the head's shadowless neck it drew a ring.
static func _bare_mesh() -> ArrayMesh:
	if not _cache.has("bare"):
		_body_mesh()
	return _cache["bare"]


static func _bare_at(p: Vector3) -> bool:
	if p.y > 1.897:
		return true
	var nl: float = NECK_V[0] + (F.NECK_Y - NECK_V[0]) * pow(minf(absf(p.x) / NECK_V[1], 1.0), NECK_V[2])
	return p.z > 0.0 and nl - p.y < 0.02


static func _split_bare(m: ArrayMesh) -> void:
	var arr := m.surface_get_arrays(0)
	var custom: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var bare := PackedByteArray()
	bare.resize(custom.size() / 4)
	for i in bare.size():
		var part := custom[i * 4 + 3]
		var p := Vector3(custom[i * 4], custom[i * 4 + 1], custom[i * 4 + 2])
		bare[i] = 1 if (part > 0.5 and part < 1.5 and _bare_at(p)) else 0
	var keep := PackedInt32Array()
	var skin := PackedInt32Array()
	for t in idx.size() / 3:
		var a := idx[t * 3]
		var b := idx[t * 3 + 1]
		var c := idx[t * 3 + 2]
		if bare[a] + bare[b] + bare[c] > 0:
			skin.append_array([a, b, c])
		else:
			keep.append_array([a, b, c])
	for pair: Array in [["body", keep], ["bare", skin]]:
		arr[Mesh.ARRAY_INDEX] = pair[1]
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		_cache[pair[0]] = out


# ================================================================ the cape (as tall_rogue.gd's capelet, no sway bones)

const CAPE_C := Vector3(0.0, 1.79, -0.01)   # the centre its rays are cast from
const CAPE_COLS := 56
const CAPE_ROWS := 14
const CAPE_TOP := 0.75                     # the collar: radians up from level
const CAPE_OPEN := Vector2(0.3, 0.78)      # the gap in front, each side, at the collar and at the hem (radians)
const CAPE_CLEAR := 0.008


static func _body_tm() -> TriangleMesh:
	if _cache.has("body_tm"):
		return _cache["body_tm"]
	var b := K.Bag.new()
	b.use(["chest"])
	F.torso(b, 48, 1.0, 0.004)
	for side: float in [-1.0, 1.0]:
		F.arm_tube(b, side, F.ARM_X0, 0.985, 0.004, 20, false)
	var tm := TriangleMesh.new()
	tm.create_from_faces(b.faces())
	_cache["body_tm"] = tm
	return tm


# The hem's elevation (radians, from CAPE_C) at phi (0 her front): over the top of her bust in front, over the shoulder
# cap at the sides, down past her shoulder blades behind.
static func _cape_hem(phi: float) -> float:
	var c := cos(phi)
	var s := absf(sin(phi))
	var fb := lerpf(-0.5, -1.22, smoothstep(0.3, -0.75, c))
	return lerpf(fb, 0.28, smoothstep(0.62, 0.98, s))


static func _cape_open(t: float) -> float:
	return lerpf(CAPE_OPEN.x, CAPE_OPEN.y, pow(t, 0.8))


static func _cape_phi(j: float, t: float) -> float:
	var o := _cape_open(t)
	return o + (TAU - 2.0 * o) * j / CAPE_COLS


static func _cape_grid() -> Dictionary:
	if _cache.has("cape_grid"):
		return _cache["cape_grid"]
	var tm := _body_tm()
	var rows := []
	var hits := []
	var nrms := []
	for i in CAPE_ROWS + 1:
		rows.append([])
		hits.append([])
		nrms.append([])
	for j in CAPE_COLS + 1:
		var lastp := Vector3.ZERO
		var lastn := Vector3.UP
		for i in CAPE_ROWS + 1:
			var t := float(i) / CAPE_ROWS
			var phi := _cape_phi(j, t)
			var e := lerpf(CAPE_TOP, _cape_hem(phi), pow(t, 0.85))
			var d := Vector3(sin(phi) * cos(e), sin(e), cos(phi) * cos(e))
			var h := _hit(tm, CAPE_C + d * 0.75, CAPE_C)
			var p: Vector3 = h[0] if not h.is_empty() else lastp
			var n: Vector3 = h[1] if not h.is_empty() else lastn
			lastp = p
			lastn = n
			hits[i].append(p)
			nrms[i].append(n)
			# (further off her toward the hem: it hangs a little free)
			rows[i].append(p + n * (0.006 + 0.008 * t + 0.018 * t * t))
	for it in 4:
		var sm := []
		for i in rows.size():
			var row := []
			for j in CAPE_COLS + 1:
				var jl := maxi(j - 1, 0)
				var jr := mini(j + 1, CAPE_COLS)
				var q: Vector3 = rows[i][j] * 2.0 + rows[i][jl] + rows[i][jr]
				var cnt := 4.0
				if i > 0 and i < rows.size() - 1:
					q += (rows[i - 1][j] as Vector3) + (rows[i + 1][j] as Vector3)
					cnt += 2.0
				row.append(q / cnt)
			sm.append(row)
		rows = sm
	for i in rows.size():
		for j in CAPE_COLS + 1:
			var hp: Vector3 = hits[i][j]
			var n: Vector3 = nrms[i][j]
			var p: Vector3 = rows[i][j]
			var dd := (p - hp).dot(n)
			var need := CAPE_CLEAR + 0.006 * float(i) / CAPE_ROWS
			if dd < need:
				rows[i][j] = p + n * (need - dd)
	# metres along each row from the nearer front edge, and down each column from the hem (the border's embroidery)
	var uvs := []
	for i in rows.size():
		var acc := [0.0]
		for j in range(1, CAPE_COLS + 1):
			acc.append(float(acc[j - 1]) + (rows[i][j] as Vector3).distance_to(rows[i][j - 1]))
		var total: float = acc[CAPE_COLS]
		var ur := []
		for j in CAPE_COLS + 1:
			ur.append(Vector2(minf(float(acc[j]), total - float(acc[j])), 0.0))
		uvs.append(ur)
	for j in CAPE_COLS + 1:
		var acc := 0.0
		for i in range(rows.size() - 1, -1, -1):
			if i < rows.size() - 1:
				acc += (rows[i][j] as Vector3).distance_to(rows[i + 1][j])
			uvs[i][j] = Vector2((uvs[i][j] as Vector2).x, acc)
	_cache["cape_grid"] = {"rows": rows, "uvs": uvs}
	return _cache["cape_grid"]


static func _cape_tm() -> TriangleMesh:
	if _cache.has("cape_tm"):
		return _cache["cape_tm"]
	var rows: Array = _cape_grid()["rows"]
	var out := PackedVector3Array()
	for i in rows.size() - 1:
		for j in CAPE_COLS:
			var a: Vector3 = rows[i][j]
			var bb: Vector3 = rows[i][j + 1]
			var c: Vector3 = rows[i + 1][j + 1]
			var d: Vector3 = rows[i + 1][j]
			out.append_array([a, bb, c, a, c, d])
	var tm := TriangleMesh.new()
	tm.create_from_faces(out)
	_cache["cape_tm"] = tm
	return tm


static func _cape_mesh() -> ArrayMesh:
	if _cache.has("cape"):
		return _cache["cape"]
	var g := _cape_grid()
	var rows: Array = g["rows"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.paint(Color(1, 1, 1, 1), P_CAPE)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - CAPE_C, false, g["uvs"])
	# a soft rolled edge down each front edge and round the hem, a gold cord along it
	var hem := []
	for j in CAPE_COLS + 1:
		hem.append(rows[rows.size() - 1][j])
	var runs := [hem]
	for j: int in [0, CAPE_COLS]:
		var e := []
		for i in rows.size():
			e.append(rows[i][j])
		runs.append(e)
	for run: Array in runs:
		var path := []
		for p: Vector3 in run:
			path.append(p + (p - CAPE_C).normalized() * 0.0008)
		b.paint(Color(1, 1, 1, 0.25), P_CAPE)
		b.group()
		b.round_tube(path, Vector3.UP, 4, func(_t: float) -> float: return 0.005, true)
		var cord := []
		for p: Vector3 in run:
			cord.append(p + (p - CAPE_C).normalized() * 0.0052)
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		b.group()
		b.round_tube(cord, Vector3.UP, 4, func(_t: float) -> float: return 0.0017, true)
	# the clasps: a gold oak leaf on each front edge, pointing up and out over her collarbone, a gold acorn hanging in
	# the middle of the fine chain between them
	var ci := 3
	var ends := []
	for j: int in [0, CAPE_COLS]:
		var p: Vector3 = rows[ci][j]
		var n: Vector3 = (p - CAPE_C)
		n.y *= 0.3
		n = n.normalized()
		var side := signf(p.x)
		var boss := p + n * 0.007 + Vector3(-side * 0.004, 0.0, 0.0)
		var fd := Vector3(side * 0.7, 0.75, 0.0).normalized()
		_card(b, boss + fd * 0.012, fd, n, 0.05, 0.38, 1, 0.0, 0.2 + 0.3 * side, P_GLEAF, 0.12)
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		b.group()
		b.blob(boss, 3, 8, func(q: Vector3) -> Vector3: return q * 0.0048)
		ends.append(boss - Vector3(side * 0.006, 0.002, 0.0))
	var a0: Vector3 = ends[0]
	var a1: Vector3 = ends[1]
	var links := 8
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	var low := Vector3.ZERO
	for k in links:
		var t := (float(k) + 0.5) / links
		var c := a0.lerp(a1, t) + Vector3(0.0, -0.024 * sin(PI * t), 0.008 * sin(PI * t))
		if k == links / 2:
			low = c
		var along := (a1 - a0).normalized()
		var nn := along.cross(Vector3.UP).normalized() if k % 2 == 0 else Vector3.UP
		var lp := []
		for q in 9:
			var an := TAU * q / 8.0
			lp.append(c + along * cos(an) * 0.0055 + along.cross(nn).normalized() * sin(an) * 0.0032)
		b.group()
		b.round_tube(lp, nn, 4, func(_t: float) -> float: return 0.0011, false)
	acorn(b, low + Vector3(0, -0.016, 0.006), Vector3.DOWN, 1.15, [Color(1, 1, 1, 1), P_GOLD], [Color(1, 1, 1, 1), P_GOLD])
	_cache["cape"] = b.commit()
	return _cache["cape"]


# A card of a leaf (P_LEAF) or a gold leaf (P_GLEAF), curved a little: `c` its middle, `along` toward its tip, `nrm` its
# face; its card COLOR (warm, seed, kind / 2, aspect).
static func _card(b, c: Vector3, along: Vector3, nrm: Vector3, len: float, aspect: float, kind: int, warm: float, seed: float,
		part: float, cup := 0.1, curl := 0.06, nu := 4, nv := 4) -> void:
	var ay := along.normalized()
	var ax := nrm.cross(ay).normalized()
	var az := ay.cross(ax).normalized()
	var hw := len * aspect
	var rows := []
	var uvs := []
	b.group()
	b.paint(Color(warm, fposmod(seed, 1.0), kind * 0.5, aspect), part)
	for i in nu + 1:
		var u := float(i) / nu
		var row := []
		var ur := []
		for j in nv + 1:
			var v := -1.0 + 2.0 * j / nv
			var lift := cup * hw * v * v + curl * len * (u - 0.5) * (u - 0.5) * 2.0
			row.append(c + ay * len * (u - 0.5) + ax * hw * v + az * lift)
			ur.append(Vector2(v, u))
		rows.append(row)
		uvs.append(ur)
	b.grid(rows, func(_p: Vector3) -> Vector3: return az, false, uvs)


# ================================================================ the hood, down on her back

const HOOD_TOP := 0.012       # its rim this far under the cape's collar at the back
const HOOD_LEN := 0.2         # from the rim to its point
const HOOD_W := 0.112         # half its width at the rim


static func _hood_hw(s: float) -> float:
	return HOOD_W * (1.0 + 0.12 * sin(PI * minf(s * 1.6, 1.0))) * sqrt(maxf(1.0 - pow(s, 2.3), 0.0)) * (1.0 - 0.3 * s)


# The cape's outside at (x, y) seen from behind: [point, outward normal], or [] off it.
static func _cape_back(x: float, y: float) -> Array:
	return _hit(_cape_tm(), Vector3(x, y, -0.6), Vector3(x, y, 0.05))


static func _hood_top_y() -> float:
	var rows: Array = _cape_grid()["rows"]
	return (rows[0][CAPE_COLS / 2] as Vector3).y - HOOD_TOP


# A point of the hood: s 0 (the rim) .. 1 (its point), v -1..1 across, `lift` beyond its outside.
static func _hood_pt(s: float, v: float, lift := 0.0) -> Vector3:
	var y := _hood_top_y() - HOOD_LEN * s
	var x := _hood_hw(s) * v
	var h := _cape_back(x, y)
	if h.is_empty():
		h = [Vector3(x, y, -0.16), Vector3.BACK * -1.0]
	var bulge := 0.026 * pow(maxf(1.0 - v * v, 0.0), 0.55) * (1.0 - 0.55 * s) * (0.6 + 0.4 * smoothstep(0.0, 0.2, s)) + 0.003
	return (h[0] as Vector3) + (h[1] as Vector3) * (bulge + lift)


static func _hood_mesh() -> ArrayMesh:
	if _cache.has("hood"):
		return _cache["hood"]
	var b := K.Bag.new()
	b.use(["chest"])
	b.paint(Color(1, 1, 1, 0.5), P_CAPE)
	var rows := []
	var uvs := []
	var ns := 12
	var nv := 14
	for i in ns + 1:
		var s := float(i) / ns
		var row := []
		var ur := []
		for j in nv + 1:
			var v := -1.0 + 2.0 * j / nv
			row.append(_hood_pt(s, v))
			ur.append(Vector2(v, s))
		rows.append(row)
		uvs.append(ur)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x * 0.3, 0.0, -1.0), false, uvs)
	# the rim: the lining rolled out over the opening's edge, a soft fat roll from side to side
	var rim := []
	for j in 17:
		var v := -0.98 + 1.96 * j / 16.0
		rim.append(_hood_pt(0.0, v, -0.003))
	b.paint(Color(1, 1, 1, 0.25), P_CAPE)
	b.group()
	b.round_tube(rim, Vector3.UP, 6, func(t: float) -> float: return 0.0075 * (0.75 + 0.25 * sin(PI * t)), true)
	_cache["hood"] = b.commit()
	return _cache["hood"]


# ================================================================ the cuffs, the sash and its clasp

const CUFF_X0 := 0.9
const CUFF_X1 := 0.99


static func _cuff_pt(side: float, x: float, phi: float, extra := 0.0) -> Vector3:
	var t := clampf((x - CUFF_X0) / (CUFF_X1 - CUFF_X0), 0.0, 1.0)
	var p := F.arm_point(side, minf(x, 0.985), phi, 0.0035 + 0.022 * pow(t, 1.6) + extra)
	if x > 0.985:
		p.x += (x - 0.985) * side
	return p


const BELT_LO := F.WAIST_Y - 0.024
const BELT_HI := F.WAIST_Y + 0.022
const BELT_D := 0.0105


static func _trims_mesh() -> ArrayMesh:
	if _cache.has("trims"):
		return _cache["trims"]
	var b := K.Bag.new()
	b.use(F.rule())
	# the cuffs: a short flare from the wrist, cut into leaf points (the shader), its top a gold cord
	var n := 24
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_CUFF)
		var rings := []
		var u2 := []
		for i in 7:
			var x := lerpf(CUFF_X0, CUFF_X1 + 0.012, float(i) / 6.0)
			var ring := []
			for j in n:
				ring.append(_cuff_pt(side, x, TAU * j / n))
			rings.append(ring)
		b.tube(rings, false)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		var cord := []
		for e in [[CUFF_X0 - 0.003, 0.0], [CUFF_X0, 0.0034], [CUFF_X0 + 0.008, 0.0036], [CUFF_X0 + 0.011, 0.0]]:
			var ring := []
			for j in 16:
				ring.append(_cuff_pt(side, float(e[0]), TAU * j / 16.0, float(e[1])))
			cord.append(ring)
		b.tube(cord, false)
	# the sash: a band of burgundy velvet at her natural waist, over the skirts' tops
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BELT)
	var belt := []
	var segs := 64
	for yg in [[BELT_LO, 0.005], [BELT_LO + 0.004, BELT_D], [(BELT_LO + BELT_HI) * 0.5, BELT_D + 0.0015], [BELT_HI - 0.004, BELT_D],
			[BELT_HI, 0.005]]:
		belt.append(F.torso_ring(float(yg[0]), segs, float(yg[1]), 1.0))
	b.tube(belt, false)
	# the clasp: a gold maple leaf on the sash's front, a little to her right, a gold bead at its stalk
	var cy := (BELT_LO + BELT_HI) * 0.5
	var cn := F.torso_normal(cy, PI * 0.5 + 0.12, 1.0)
	var cp := F.torso_th(cy, -0.12, BELT_D + 0.0045, 1.0)
	_card(b, cp + Vector3(0, 0.004, 0) + cn * 0.001, Vector3(0.25, 1.0, 0.0), cn, 0.064, 0.46, 0, 0.0, 0.66, P_GLEAF, 0.16, 0.0)
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	b.group()
	b.blob(cp + Vector3(-0.005, -0.024, 0) + cn * 0.002, 3, 8, func(q: Vector3) -> Vector3: return q * 0.0045)
	_cache["trims"] = b.commit()
	return _cache["trims"]


# ================================================================ the skirts and legs

# The underskirt below the hips: [y, half width, half depth], an A-line to the floor, a little train behind. Above it
# the skirt is fitted: the figure's own waist and hips, eased out (SKIRT_EASE).
const SKIRT := [[0.0, 0.41, 0.35], [0.1, 0.4, 0.34], [0.3, 0.375, 0.315], [0.6, 0.345, 0.29], [0.9, 0.318, 0.265],
		[1.05, 0.3, 0.245], [1.15, 0.285, 0.225], [1.25, 0.26, 0.2]]
const SKIRT_TOP := 1.405      # just under the sash
const SKIRT_EASE := [[1.12, 0.03], [1.25, 0.015], [1.35, 0.008], [1.42, 0.006]]
# The overskirt: OVER_OFF outside the underskirt (more toward its hem), with deeper folds of its own; open in front.
const OVER_TOP := 1.4
const OVER_HEM := 0.035       # its hem (the leaf dags hang from OVER_DAG above it down to here)
const OVER_DAG := 0.075


static func _sk_col(k: int) -> Array:
	return SKIRT.map(func(r): return [r[0], r[k]])


static func _skirt_pt(y: float, th: float) -> Vector3:
	var fold_k := smoothstep(1.12, 0.2, y)
	var fold := 1.0 + 0.04 * sin(th * 7.0 + 0.5 * sin(th * 3.0)) * fold_k + 0.014 * sin(th * 16.0 + 1.0) * fold_k * fold_k
	var hw := K.curve(_sk_col(1), y)
	var hd := K.curve(_sk_col(2), y)
	var bell := Vector3(sin(th) * hw * fold, y, cos(th) * hd * fold - 0.025 - 0.03 * pow(1.0 - y / 1.25, 2.0))
	if cos(th) < 0.0:
		bell.z *= 1.0 + 0.2 * smoothstep(0.7, 0.0, y) * smoothstep(0.0, -0.8, cos(th))   # the train
	var k := smoothstep(1.2, 1.0, y)
	if k >= 1.0:
		return bell
	var yf := maxf(y, F.HIP_Y)
	var fit := F.torso_th(yf, th, K.curve(SKIRT_EASE, yf), 1.0)
	fit.y = y
	return fit.lerp(bell, k)


static func _over_pt(y: float, th: float, extra := 0.0) -> Vector3:
	var p := _skirt_pt(y, th)
	var d := Vector2(p.x, p.z + 0.025).normalized()
	var fk := smoothstep(1.15, 0.35, y)
	var off := 0.0075 + 0.016 * smoothstep(1.2, 0.0, y) + 0.016 * fk * (0.5 + 0.5 * sin(th * 5.0 + 1.3)) + extra
	return Vector3(p.x + d.x * off, y, p.z + d.y * off)


static func _over_open(y: float) -> float:
	return lerpf(0.1, 0.5, pow(smoothstep(OVER_TOP, OVER_HEM, y), 0.9))


static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.use(F.skirt_rule())
	b.paint(Color(1, 1, 1), P_SKIRT)
	var rings := []
	var m := 44
	var rows := 34
	for i in rows + 1:
		var y := lerpf(SKIRT_TOP, 0.0, pow(float(i) / rows, 0.8))
		var ring := []
		for j in m:
			var th := TAU * j / m
			var p := _skirt_pt(y, th)
			if i == rows:
				p.y = 0.01 + 0.005 * sin(th * 7.0)
			ring.append(p)
		rings.append(ring)
	var inner := []
	for p: Vector3 in rings[-1]:
		var d := Vector2(p.x, p.z + 0.025).normalized() * 0.008
		inner.append(Vector3(p.x - d.x, p.y + 0.02, p.z - d.y))
	rings.append(inner)
	b.tube(rings, false)
	_cache["skirt"] = b.commit()
	return _cache["skirt"]


static func _over_mesh() -> ArrayMesh:
	if _cache.has("over"):
		return _cache["over"]
	var b := K.Bag.new()
	b.use(F.skirt_rule())
	b.paint(Color(1, 1, 1, 1), P_OVER)
	var cols := 52
	var nrows := 32
	var rows := []
	var uvs := []
	for i in nrows + 1:
		var y := lerpf(OVER_TOP, OVER_HEM, pow(float(i) / nrows, 0.85))
		var o := _over_open(y)
		var row := []
		var ur := []
		for j in cols + 1:
			var th := o + (TAU - 2.0 * o) * j / cols
			row.append(_over_pt(y, th))
			ur.append(Vector2(th, y))
		rows.append(row)
		uvs.append(ur)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.025), false, uvs)
	# a gold cord down each front edge, the overskirt's edge rolled round it
	for e: int in [0, cols]:
		var path := []
		for i in nrows + 1:
			var y := lerpf(OVER_TOP, OVER_HEM + OVER_DAG * 0.6, pow(float(i) / nrows, 0.85))
			var o := _over_open(y)
			var th := o if e == 0 else TAU - o
			path.append(_over_pt(y, th, 0.001))
		b.paint(Color(1, 1, 1, 0.5), P_OVER)
		b.group()
		b.round_tube(path, Vector3.FORWARD, 5, func(_t: float) -> float: return 0.0042, true)
		var cord := []
		for p: Vector3 in path:
			cord.append(p + Vector3(p.x, 0.0, p.z + 0.025).normalized() * 0.004)
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		b.group()
		b.round_tube(cord, Vector3.FORWARD, 4, func(_t: float) -> float: return 0.0016, true)
	_cache["over"] = b.commit()
	return _cache["over"]


# Legs in cream stockings and soft leather slippers (hidden by the gown until she runs).
static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_STOCK)
		F.leg(b, side)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SHOE)
		F.foot(b, side, 0.003)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# ================================================================ the lantern-pumpkin (rigid on the hips, HANG)

const LAMP_TH := 0.95         # round from her front toward her left
const LS := 1.5               # the pumpkin's size (1: 6 cm across)


# [pivot (a ring at the sash's lower edge), outward, the pumpkin's middle]
static func _lamp_frame() -> Array:
	var od := Vector3(sin(LAMP_TH), 0.0, cos(LAMP_TH))
	var piv := F.torso_th(BELT_LO + 0.002, LAMP_TH, BELT_D + 0.007, 1.0)
	var yc := piv.y - 0.13
	var s := _over_pt(yc, LAMP_TH)
	return [piv, od, Vector3(s.x, yc, s.z) + od * 0.052]


# A little jack-o'-lantern: a ribbed, squat pumpkin (its grin carved on its outward face: the shader), a curved stalk
# with a curly vine and a leaf, a wire bail over it up to a ring and three chain links on the sash.
static func _pumpkin_mesh() -> ArrayMesh:
	if _cache.has("pumpkin"):
		return _cache["pumpkin"]
	var f := _lamp_frame()
	var piv: Vector3 = f[0]
	var od: Vector3 = f[1]
	var c: Vector3 = f[2]
	var tg := Vector3.UP.cross(od).normalized()
	var up := Vector3.UP
	var b := K.Bag.new()
	b.use(["hips"])
	var R := LS * 0.029
	var Hh := LS * 0.021
	var ribs := 10
	var lat := 12
	var lon := 40
	b.group()
	b.paint(Color(1, 1, 1, 1), P_PUMPKIN)
	var rows := []
	var uvs := []
	for i in lat + 1:
		var t := float(i) / lat
		var th := PI * t
		var row := []
		var ur := []
		for j in lon + 1:
			var a := TAU * j / lon
			var rib := 1.0 - 0.085 * pow(absf(sin(a * ribs * 0.5)), 0.6) * sin(th)
			var r := R * sin(th) * rib
			var y := -Hh * cos(th) * (1.0 - 0.1 * pow(sin(th), 8.0))
			# (dimpled in at top and bottom)
			y += LS * 0.004 * (exp(-pow(th / 0.35, 2.0)) - exp(-pow((PI - th) / 0.35, 2.0)))
			row.append(c + (od * cos(a) + tg * sin(a)) * r + up * y)
			ur.append(Vector2(float(j) / lon, 1.0 - t))
		rows.append(row)
		uvs.append(ur)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, false, uvs)
	# the stalk: a short curved stem from the top's dimple, leaning back
	var st := c + up * (Hh - LS * 0.004)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_STEM)
	var stem := K.spline([st - up * LS * 0.004, st + up * LS * 0.008, st + up * LS * 0.015 - od * LS * 0.004, st + up * LS * 0.019 - od * LS * 0.01], 8)
	b.round_tube(stem, od, 6, func(t: float) -> float: return lerpf(LS * 0.0042, LS * 0.0028, t), true)
	# a curly vine from the stalk's foot, round toward her front
	var vine := []
	for k in 25:
		var t := float(k) / 24.0
		var a := t * TAU * 1.6
		var r := LS * 0.004 + LS * 0.007 * (1.0 - t)
		vine.append(st + up * (LS * 0.003 + LS * 0.006 * t) + tg * (LS * 0.006 + LS * 0.012 * t) + (od * cos(a) + up * sin(a)) * r)
	b.group()
	b.round_tube(vine, tg, 4, func(t: float) -> float: return LS * 0.0011 * (1.0 - 0.6 * t), true)
	# a little leaf off the stalk, toward her back
	_card(b, st + up * LS * 0.008 - tg * LS * 0.014, (-tg + up * 0.4).normalized(), (od + up * 0.6).normalized(), LS * 0.028, 0.46, 0, 0.15, 0.83, P_LEAF, 0.15, 0.08)
	# the bail: a wire arc over it from either side of the top, up to a ring on the chain
	var top := c + up * (Hh + LS * 0.024)
	var bail := []
	for k in 13:
		var t := float(k) / 12.0
		var a := PI * t
		bail.append(c + tg * cos(a) * (R * 0.82) + up * (Hh * 0.45 + sin(a) * LS * 0.024) - od * LS * 0.002)
	b.group()
	b.round_tube(bail, od, 4, func(_t: float) -> float: return LS * 0.0009, true)
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	_torus(b, top, od, LS * 0.004, LS * 0.0011, 10, 4)
	var links := 4
	for k in links:
		var t := (float(k) + 0.5) / links
		var p := (top + up * LS * 0.005).lerp(piv, t)
		_torus(b, p, od if k % 2 == 0 else tg, LS * 0.0045, LS * 0.0011, 8, 4)
	_torus(b, piv, tg, LS * 0.0065, LS * 0.0014, 10, 4)
	_cache["pumpkin"] = b.commit_rigid()
	return _cache["pumpkin"]


# ================================================================ her crown: a harvest wreath

static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "HarvestWreath"
	var top := -INF
	for p in hull:
		top = maxf(top, p.y)
	if hull.is_empty():
		top = 0.38
	var cen := Vector2.ZERO
	var cn := 0
	for p in hull:
		if p.y > top - 0.12:
			cen += Vector2(p.x, p.z)
			cn += 1
	cen = cen / maxf(cn, 1.0)
	# the ring it sits on: round her head just above the hairline's crown, tilted (higher in front), each point just
	# outside the widest of the hair there
	var N := 48
	var ring := []
	for k in N:
		var a := TAU * k / N
		var y := top - 0.068 - 0.022 * (0.5 - 0.5 * cos(a))
		var r := 0.0
		for p in hull:
			if absf(p.y - y) > 0.016:
				continue
			var v := Vector2(p.x, p.z) - cen
			if v.length() < 1e-4:
				continue
			var da := absf(wrapf(atan2(v.x, v.y) - a, -PI, PI))
			if da < 0.2:
				r = maxf(r, v.length())
		ring.append([a, y, r])
	for k in N:
		if float(ring[k][2]) <= 0.0:
			ring[k][2] = 0.11
	# (smoothed round, so the wreath is a clean oval)
	for it in 3:
		var sm := []
		for k in N:
			var r0 := float(ring[(k + N - 1) % N][2])
			var r1 := float(ring[k][2])
			var r2 := float(ring[(k + 1) % N][2])
			sm.append(maxf(r1, (r0 + 2.0 * r1 + r2) * 0.25))
		for k in N:
			ring[k][2] = sm[k]
	var pts := []
	for k in N:
		var a := float(ring[k][0])
		var r := float(ring[k][2]) + 0.006
		pts.append(Vector3(cen.x + sin(a) * r, float(ring[k][1]), cen.y + cos(a) * r))
	var mi := MeshInstance3D.new()
	mi.name = "Wreath"
	mi.mesh = _wreath_mesh(pts, cen)
	var pal := _params()
	mi.material_override = K.material("autumn_wreath", CROWN_SHADER.replace("$LEAF", H.LEAF_CODE), pal)
	n.add_child(mi)
	return n


static func _wreath_mesh(pts: Array, cen: Vector2) -> ArrayMesh:
	var b := K.Bag.new()
	b.use(["head"])
	var N := pts.size()
	var at := func(a: float, out: float, lift: float) -> Vector3:
		var f := fposmod(a, TAU) / TAU * N
		var i := int(f) % N
		var p: Vector3 = (pts[i] as Vector3).lerp(pts[(i + 1) % N], f - floorf(f))
		var d := Vector3(p.x - cen.x, 0.0, p.z - cen.y).normalized()
		return p + d * out + Vector3.UP * lift
	# two twigs twisted round each other
	for tw in 2:
		var path := []
		for k in 73:
			var a := TAU * k / 72.0
			var ph := a * 9.0 + PI * tw
			path.append(at.call(a, 0.004 * cos(ph), 0.003 * sin(ph)))
		b.paint(Color(1, 1, 1, 1), 1.0)
		b.group()
		b.round_tube(path, Vector3.UP, 5, func(_t: float) -> float: return 0.0034, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9311
	# the leaves: an outer row tipped out and an inner row standing up, maple and oak, golds at the back through orange to
	# reds in front
	var count := 30
	for row in 2:
		for k in count:
			var a := TAU * (k + 0.5 * row + rng.randf_range(-0.2, 0.2)) / count
			var front := 0.5 + 0.5 * cos(a)
			var base: Vector3 = at.call(a, 0.004 if row == 0 else 0.0, 0.002)
			var outd := Vector3(sin(a), 0.0, cos(a))
			var tang := Vector3(cos(a), 0.0, -sin(a))
			var tilt := 0.75 if row == 0 else 0.3
			var dir := (Vector3.UP * cos(tilt) + outd * sin(tilt) + tang * rng.randf_range(-0.45, 0.45)).normalized()
			var nrm := (outd - dir * outd.dot(dir)).normalized()
			var kind := 0 if rng.randf() < 0.6 else 1
			var len := (0.05 if row == 0 else 0.042) * (1.0 + 0.35 * front) * rng.randf_range(0.88, 1.12)
			var warm := clampf(0.15 + 0.7 * front + rng.randf_range(-0.25, 0.25), 0.0, 1.0)
			_card(b, base + dir * len * 0.45, dir, nrm, len, 0.46 if kind == 0 else 0.38, kind, warm, rng.randf(), 2.0, 0.12, 0.07)
	# acorns in pairs over each temple and behind
	for a: float in [1.05, -1.05, 2.4, -2.4]:
		var base: Vector3 = at.call(a, 0.012, 0.0)
		var outd := Vector3(sin(a), 0.0, cos(a))
		for s: float in [-1.0, 1.0]:
			var tang := Vector3(cos(a), 0.0, -sin(a))
			acorn(b, base + tang * s * 0.009 + Vector3.DOWN * 0.004 + outd * 0.003, (Vector3.DOWN * 0.8 + outd * 0.6 + tang * s * 0.3).normalized(),
					1.0, [Color(1, 1, 1, 1), 3.0], [Color(1, 1, 1, 0.5), 3.0])
	# rowan berries: clusters of little red berries, front and at the back
	for a: float in [0.42, -0.5, PI]:
		var base: Vector3 = at.call(a, 0.012, 0.004)
		for k in 6:
			var q := base + Vector3(rng.randf_range(-0.01, 0.01), rng.randf_range(-0.006, 0.008), rng.randf_range(-0.01, 0.01))
			b.paint(Color(1, 1, 1, 1), 4.0)
			b.group()
			b.blob(q, 4, 7, func(d: Vector3) -> Vector3: return d * 0.0048)
	return b.commit_rigid()


const CROWN_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 leaf_gold_col; uniform vec3 leaf_orange_col; uniform vec3 leaf_red_col; uniform vec3 leaf_crimson_col;
uniform vec3 leaf_brown_col; uniform vec3 leaf_green_col;
uniform vec3 bark_col; uniform vec3 berry_col; uniform vec3 gold_col;
uniform vec3 acorn_col; uniform vec3 acorn_cap_col;
varying float part;
varying vec3 rp;
varying vec4 vc;

void vertex() {
	part = CUSTOM0.w;
	rp = CUSTOM0.xyz;
	vc = COLOR;
}

$LEAF

float hh(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }

void fragment() {
	vec3 c;
	float rough = 0.6;
	float spec = 0.3;
	vec3 back = vec3(0.0);
	float ndv = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	if (part > 3.5) {
		// rowan berries: glossy red, a dark eye at the tip
		c = berry_col * (0.85 + 0.2 * ndv);
		rough = 0.22;
		spec = 0.6;
		back = berry_col * 0.3;
	} else if (part > 2.5) {
		if (vc.a < 0.75) {
			c = acorn_cap_col * (0.7 + 0.45 * hh(floor(rp * 2400.0)));
			rough = 0.85;
		} else {
			c = acorn_col * (0.92 + 0.1 * ndv);
			rough = 0.3;
			spec = 0.55;
		}
	} else if (part > 1.5) {
		vec3 lc;
		float vk;
		float inleaf = autumn_leaf(UV, vc.a, int(vc.b * 2.0 + 0.5), vc.r, vc.g, lc, vk);
		if (inleaf < 0.5) { discard; }
		c = FRONT_FACING ? lc : lc * 0.8;
		back = lc * 0.5;
		rough = 0.55;
	} else {
		// the twigs: brown bark, fine lengthwise grooves
		c = bark_col * (0.8 + 0.3 * hh(floor(vec3(rp.x * 600.0, rp.y * 3000.0, rp.z * 600.0))));
		rough = 0.85;
		spec = 0.2;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
}
"""


# ================================================================ her wings: autumn leaves, in span sections

# Built as glass_saint.gd's (lightkeeper.gd's notes): three sections for the articulated wing system, "Arm" (from the
# shoulder), its child "Forearm" (pivot at the elbow) and its child "Hand" (pivot at the wrist), each section's leaves its
# own "Feathers" mesh; the leading edge one smooth curve (_edge), here a twig. Every "feather" is a leaf card cut to its
# shape by the shader (H.LEAF_CODE): long toothed leaves for the flight feathers, oak and maple for the coverts.
# COLOR = (warmth, seed, kind / 2, aspect).
const WING_ROOT := Vector3(0.098, 1.665, -0.135)
const WING_SCALE := 1.24
const G_ELBOW := Vector2(0.17, 0.33)
const G_WRIST := Vector2(0.38, 0.62)
const G_HAND := Vector2(0.56, 0.6)
const T_WRIST := 2.0 / 3.0


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	_figure()
	var mat := K.material("autumn_wing", WING_SHADER.replace("$LEAF", H.LEAF_CODE), _params())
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
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)
	return n


static func _wj(q: Vector2, side: float) -> Vector3:
	return _wing_warp(Vector3(q.x * side, q.y, 0.0), side) * WING_SCALE


static func _wing_warp(p: Vector3, side: float) -> Vector3:
	var out := absf(p.x)
	var z := -0.12 * out * out - 0.04 * maxf(-p.y, 0.0) * out
	# (the wing rides the chest, the gown the hips and thighs, the cape and hood the chest: the wing's sheet is moved
	# back to stay clear of all three, measured with the wing folded back as wing_motion.gd holds it (WING_FOLD) and moved
	# straight back from there, as glass_saint.gd's)
	var root := Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
	var folded := root + Basis(Vector3.UP, side * WING_FOLD) * (Vector3(p.x, p.y, z) * WING_SCALE)
	var push := _back_push(folded.x, folded.y, folded.z) / WING_SCALE
	return Vector3(p.x + side * sin(WING_FOLD) * push, p.y, p.z + z - cos(WING_FOLD) * push)


const WING_CLEAR := 0.035     # behind the gown (it rides other bones)
const CAPE_GAP := 0.014       # behind the cape and the hood (they ride the chest, as the wings do)
const WING_FOLD := 0.7
const CLEAR_SOFT := 0.025


# How far a point of the wing's sheet at (x, y, z) (model space) must move back to clear what lies behind her: a soft
# ramp from a grid of the nearest allowed z made once (x -0.45..0.45, y 0.9..2.0, every 2 cm).
static func _back_push(x: float, y: float, z: float) -> float:
	if y > 2.0 or y < 0.9:
		return 0.0
	if not _cache.has("back_grid"):
		var g := PackedFloat32Array()
		for i in 46:
			for j in 56:
				g.append(_allowed_z(-0.45 + 0.02 * i, 0.9 + 0.02 * j))
		_cache["back_grid"] = g
	var gb: PackedFloat32Array = _cache["back_grid"]
	var fx := clampf((x + 0.45) / 0.02, 0.0, 44.999)
	var fy := clampf((y - 0.9) / 0.02, 0.0, 54.999)
	var i0 := int(fx)
	var j0 := int(fy)
	var tx := fx - i0
	var ty := fy - j0
	var b := lerpf(lerpf(gb[i0 * 56 + j0], gb[i0 * 56 + j0 + 1], ty), lerpf(gb[(i0 + 1) * 56 + j0], gb[(i0 + 1) * 56 + j0 + 1], ty), tx)
	var s := z - b
	if s <= -CLEAR_SOFT:
		return 0.0
	if s >= CLEAR_SOFT:
		return s
	return (s + CLEAR_SOFT) * (s + CLEAR_SOFT) / (4.0 * CLEAR_SOFT)


# The largest z a wing point at (x, y) may have: WING_CLEAR behind the overskirt's back, CAPE_GAP behind the cape and the
# hood; 1 where nothing is behind.
static func _allowed_z(x: float, y: float) -> float:
	var z := 1.0
	if y < 1.44:
		var gb := _gown_back(x, y)
		if gb < 0.9:
			z = minf(z, gb - WING_CLEAR)
	var h := _cape_back(x, y)
	if not h.is_empty():
		z = minf(z, (h[0] as Vector3).z - CAPE_GAP)
	# (the hood: its outline in x at this height, its bulge from _hood_pt)
	var top := _hood_top_y()
	var s := (top - y) / HOOD_LEN
	if s >= 0.0 and s <= 1.0:
		var hw := _hood_hw(s)
		if absf(x) < hw + 0.01:
			var hp := _hood_pt(s, clampf(x / maxf(hw, 1e-4), -1.0, 1.0), 0.0075)
			z = minf(z, hp.z - CAPE_GAP)
	return z


# The overskirt's back surface (z) behind (x, y); 1 where x is beyond its side.
static func _gown_back(x: float, y: float) -> float:
	var sd := 1.0 if x >= 0.0 else -1.0
	var lo := PI
	var hi := PI - sd * PI * 0.5
	if absf(_over_pt(y, hi).x) < absf(x):
		return 1.0
	for k in 12:
		var m := (lo + hi) * 0.5
		if absf(_over_pt(y, m).x) < absf(x):
			lo = m
		else:
			hi = m
	return _over_pt(y, (lo + hi) * 0.5).z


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
		return lerpf(-1.58, -1.36, t / T_WRIST)
	return lerpf(-1.38, -0.62, pow((t - T_WRIST) / (1.0 - T_WRIST), 0.95))


static func _sec(t: float) -> int:
	return 0 if t < 1.0 / 3.0 else (1 if t < T_WRIST else 2)


static func _thick(t: float) -> float:
	return 0.62 * lerpf(1.0, 0.5, smoothstep(0.5, 1.0, t))


static func _stagger(t: float, face: float) -> float:
	return (-0.006 + 0.008 * t) * face


static var _edge_pts := PackedVector2Array()


# Depth into the wing at q (0 at the leading edge .. 1 deep in).
static func _deep(q: Vector2) -> float:
	if _edge_pts.is_empty():
		for i in 61:
			_edge_pts.append(_edge(float(i) / 60.0))
	var d := INF
	for i in 60:
		var a := _edge_pts[i]
		var ab := _edge_pts[i + 1] - a
		var h := clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		d = minf(d, q.distance_to(a + ab * h))
	return smoothstep(0.03, 0.5, d)


# One leaf card on the wing: from `root` along `dir` (wing plane), `len` long, aspect (half width / length); its sheet
# cupped a little and drooping; `kind` 0 maple, 1 oak, 2 long. Warmth from how deep into the wing its middle lies.
static func _leafv(b, side: float, root: Vector2, dir: Vector2, len: float, aspect: float, z: float, kind: int, seed: float,
		warm: float, us: Array, vs: Array, cup: float, drop: float, curve := 0.0) -> void:
	b.group()
	var perp := Vector2(-dir.y, dir.x)
	var hw := len * aspect
	var idx := []
	b.paint(Color(clampf(warm, 0.0, 1.0), seed, kind * 0.5, aspect), 0.0)
	for u: float in us:
		var c := root + dir * len * u - perp * len * curve * u * u
		var row := []
		for v: float in vs:
			var q: Vector2 = c + perp * hw * v
			var zz := z - cup * len * (1.0 - v * v) + drop * pow(u, 1.5)
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, zz), side) * WING_SCALE, Vector2(v * side, u), Vector2(seed, len * WING_SCALE)))
		idx.append(row)
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)


const US_FLIGHT := [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]
const US_COVERT := [0.0, 0.5, 1.0]
const VS_FLIGHT := [-1.0, -0.33, 0.33, 1.0]
const VS_COVERT := [-1.0, 0.0, 1.0]


static func _wing_meshes(side: float) -> Array:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var bags := [K.Bag.new(), K.Bag.new(), K.Bag.new()]
	for bg in bags:
		bg.use(["chest"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 4417 + int(side)
	# ---- primaries: eleven long toothed leaves from the hand, fanned, crimson and red
	for i in 11:
		var s := float(i) / 10.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.02
		var a := lerpf(-1.42, -0.62, pow(s, 0.95))
		var len := lerpf(0.5, 0.64, s) - 0.05 * pow(s, 5.0)
		var z := (0.001 + 0.007 * s) * _thick(t) + 0.0028 * float(i % 2)
		var warm := 0.62 + 0.3 * s + rng.randf_range(-0.1, 0.1)
		_leafv(bags[2], side, root, Vector2(cos(a), sin(a)), len, 0.2, z, 2, rng.randf(), warm, US_FLIGHT, VS_FLIGHT,
				0.006, 0.04 * len * _thick(t), 0.03)
	# ---- secondaries and tertials: oak and long leaves along the forearm and arm, hanging long; orange to red
	for i in 18:
		var f := float(i) / 17.0
		var t := lerpf(T_WRIST - 0.015, 0.03, f)
		var root := _edge(t) + _edge_dn(t) * 0.04
		var a := _dir_a(t)
		var len := lerpf(0.52, 0.44, smoothstep(0.0, 0.6, f)) + 0.04 * smoothstep(0.75, 1.0, f)
		var out := smoothstep(0.06, 0.3, root.x)
		var z := (-0.002 + _stagger(t, 1.0)) * _thick(t) + 0.0028 * float(i % 2)
		var kind := 1 if i % 3 == 1 else 2
		var warm := 0.42 + 0.32 * f + rng.randf_range(-0.14, 0.14)
		_leafv(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, 0.32 if kind == 1 else 0.24, z, kind, rng.randf(), warm,
				US_FLIGHT, VS_FLIGHT, 0.006, 0.035 * len * out, 0.015)
	# ---- coverts above (face 1) and beneath (face -1): maple and oak, gold near the leading edge deepening inward:
	# [row, offset behind the edge, length, count, t from, t to, layer depth]
	for face: float in [1.0, -1.0]:
		var rows := [
			["greater", 0.1, 0.24, 15, 0.01, T_WRIST - 0.01, 0.013],
			["primary", 0.05, 0.22, 8, T_WRIST + 0.005, 0.97, 0.016],
			["median", 0.07, 0.17, 13, 0.0, T_WRIST - 0.02, 0.021],
			["lesser", 0.038, 0.12, 13, 0.0, T_WRIST - 0.02, 0.029],
			["marginal", 0.014, 0.085, 18, 0.0, 0.975, 0.037],
		]
		for r: Array in rows:
			if face < 0.0 and (r[0] == "median" or r[0] == "lesser"):
				continue
			var cnt: int = r[3]
			for i in cnt:
				var t := lerpf(float(r[4]), float(r[5]), (float(i) + 0.5) / cnt)
				var dn := _edge_dn(t)
				var root := _edge(t) + dn * float(r[1])
				var a := _dir_a(t) + (0.14 if r[0] == "marginal" else 0.0) + rng.randf_range(-0.1, 0.1)
				var len: float = float(r[2]) * lerpf(1.0, 0.8, smoothstep(T_WRIST, 1.0, t)) * rng.randf_range(0.9, 1.1)
				var z := (-float(r[6]) * face + _stagger(t, face)) * _thick(t) - 0.0026 * float(i % 2) * face
				var kind := 0 if rng.randf() < 0.62 else 1
				var mid := root + Vector2(cos(a), sin(a)) * len * 0.5
				var warm := 0.05 + 0.75 * _deep(mid) + rng.randf_range(-0.12, 0.12)
				_leafv(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, 0.46 if kind == 0 else 0.36, z, kind, rng.randf(), warm,
						US_COVERT, VS_COVERT, 0.01 * face, 0.002 * face)
	_edge_twig(bags, side)
	var out := []
	for bg in bags:
		out.append(bg.commit_rigid())
	_cache[key] = out
	return out


# The leading edge: a slim twig over the bones, one per section, thinner toward the tip.
static func _edge_twig(bags: Array, side: float) -> void:
	var sides := 6
	var n := 8
	for k in 3:
		var b = bags[k]
		b.group()
		b.paint(Color(0, 0, 0, 0), 3.0)
		var ids := []
		var cens := []
		for i in n:
			var t := (float(k) + float(i) / (n - 1)) / 3.0
			var e := _edge(t)
			var dn := _edge_dn(t)
			var endk := sqrt(1.0 - smoothstep(0.9, 1.0, t))
			var aw := 0.0085 * lerpf(1.0, 0.55, smoothstep(0.4, 1.0, t)) * endk
			var az := 0.012 * _thick(t) * endk
			var cen := e + dn * 0.006
			var row := []
			for j in sides:
				var ph := TAU * j / sides
				var q := cen + dn * aw * cos(ph)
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


const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 leaf_gold_col; uniform vec3 leaf_orange_col; uniform vec3 leaf_red_col; uniform vec3 leaf_crimson_col;
uniform vec3 leaf_brown_col; uniform vec3 leaf_green_col;
uniform vec3 bark_col;
varying float wpart;
varying vec4 vc;

void vertex() {
	wpart = CUSTOM0.w;
	vc = COLOR;
}

$LEAF

void fragment() {
	vec3 c;
	vec3 back = vec3(0.0);
	float rough = 0.55;
	float spec = 0.3;
	if (wpart > 2.5) {
		// the slim twig along the leading edge: dark russet, not black (a near-black line read as an outline)
		float g = 0.5 + 0.5 * sin(UV.x * 6.2832 * 3.0 + UV.y * 40.0);
		c = mix(leaf_crimson_col, leaf_brown_col, 0.3) * (0.95 + 0.25 * g);
		back = c * 0.3;
		rough = 0.75;
		spec = 0.25;
	} else {
		vec3 lc;
		float vk;
		float inleaf = autumn_leaf(UV, vc.a, int(vc.b * 2.0 + 0.5), vc.r, vc.g, lc, vk);
		if (inleaf < 0.5) { discard; }
		// (a leaf is lit through from behind: warm glow on its back, the underside a little paler and duller)
		c = FRONT_FACING ? lc : mix(lc, lc * 0.8 + 0.05, 0.5);
		back = lc * 0.55;
		rough = FRONT_FACING ? 0.5 : 0.7;
		spec = FRONT_FACING ? 0.35 : 0.2;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
}
"""


# ================================================================ the materials

# Every colour the shaders take: this file's PALETTE and the head's leaf and acorn colours.
static func _params(skin_hex := "") -> Dictionary:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	for k in ["leaf_gold", "leaf_orange", "leaf_red", "leaf_crimson", "leaf_brown", "leaf_green", "acorn", "acorn_cap"]:
		params[k + "_col"] = Color(H.PALETTE[k])
	if skin_hex != "":
		params["skin_col"] = Color(skin_hex)
	return params


static func material(skin_hex: String, two_sided: bool, no_shadows := false) -> ShaderMaterial:
	return K.material("autumn" + ("2" if two_sided else "") + ("n" if no_shadows else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "",
			", shadows_disabled" if no_shadows else ""]) + _code(), _params(skin_hex))


# The pumpkin: the same shader, hung from `pivot` by gravity and swinging (HANG).
static func _hang_mat(skin_hex: String, pivot: Vector3, out_dir: Vector3, phase: float) -> ShaderMaterial:
	var params := _params(skin_hex)
	params["pivot"] = pivot
	params["out_dir"] = out_dir
	params["phase"] = phase
	return K.material("autumn_hang", "shader_type spatial;\n#define HANG\nrender_mode diffuse_burley, cull_disabled;\n" + _code(), params)


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var code := SHADER.replace("$NECKLINE", F.neckline_code()).replace("$LEAF", H.LEAF_CODE) \
			.replace("$BELT_LO", "%.4f" % BELT_LO).replace("$BELT_HI", "%.4f" % BELT_HI) \
			.replace("$OVER_HEM", "%.4f" % OVER_HEM).replace("$OVER_DAG", "%.4f" % OVER_DAG)
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 cream_col; uniform vec3 cream_dark_col; uniform vec3 linen_col;
uniform vec3 rust_col; uniform vec3 russet_col; uniform vec3 burgundy_col; uniform vec3 amber_col; uniform vec3 amber_light_col;
uniform vec3 velvet_col; uniform vec3 gold_col; uniform vec3 gold_light_col; uniform vec3 thread_col;
uniform vec3 stockings_col; uniform vec3 leather_col;
uniform vec3 pumpkin_col; uniform vec3 pumpkin_dark_col; uniform vec3 glow_col; uniform vec3 stem_col; uniform vec3 bark_col;
uniform vec3 berry_col; uniform vec3 cape_col;
uniform vec3 leaf_gold_col; uniform vec3 leaf_orange_col; uniform vec3 leaf_red_col; uniform vec3 leaf_crimson_col;
uniform vec3 leaf_brown_col; uniform vec3 leaf_green_col; uniform vec3 acorn_col; uniform vec3 acorn_cap_col;
#ifdef HANG
uniform vec3 pivot; uniform vec3 out_dir; uniform float phase;
#endif
varying vec3 rp;
varying float part;
varying vec4 vcol;

const float BELT_LO = $BELT_LO;
const float BELT_HI = $BELT_HI;
const float OVER_HEM = $OVER_HEM;
const float OVER_DAG = $OVER_DAG;
$NECKLINE
$LEAF

vec3 rot(vec3 v, vec3 k, float a) {
	return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a));
}

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
#ifdef HANG
	// hung from its pivot the way the world's down is (never in through her), swaying a little and twisting
	vec3 down = normalize(inverse(mat3(MODEL_MATRIX)) * vec3(0.0, -1.0, 0.0));
	vec3 od = normalize(vec3(out_dir.x, 0.0, out_dir.z));
	float inw = dot(down, od);
	if (inw < 0.0) { down = normalize(down - od * inw * 0.85); }
	vec3 d0 = vec3(0.0, -1.0, 0.0);
	vec3 ax = cross(d0, down);
	float s = length(ax);
	float ang = min(atan(s, dot(d0, down)), 1.0);
	float sw = 0.12 * sin(TIME * 2.3 + phase) + 0.05 * sin(TIME * 3.9 + phase * 1.7);
	float tw = 0.12 * sin(TIME * 1.3 + phase * 0.7);
	vec3 q = VERTEX - pivot;
	vec3 nn = NORMAL;
	q = rot(q, od, sw);
	nn = rot(nn, od, sw);
	q = rot(q, vec3(0.0, 1.0, 0.0), tw);
	nn = rot(nn, vec3(0.0, 1.0, 0.0), tw);
	if (s > 1e-5) {
		q = rot(q, ax / s, ang);
		nn = rot(nn, ax / s, ang);
	}
	VERTEX = pivot + q;
	NORMAL = nn;
#endif
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }

vec3 gold_metal(vec3 nrm, vec3 view) {
	float ndv = clamp(abs(dot(nrm, view)), 0.0, 1.0);
	return mix(gold_col * 0.9, gold_light_col, pow(1.0 - ndv, 2.5) * 0.55);
}

// Embroidered leaves in a band: p = (along, across) in leaf spacings (across -0.5..0.5), maple, oak and long leaves by
// turns along a fine vine, tipped up and down alternately, each in its own warm thread. Returns the coverage.
float leaf_band(vec2 p, float salt, out vec3 col) {
	float cell = floor(p.x);
	float f = fract(p.x) - 0.5;
	vec3 h = lf_h3(int(cell), int(salt), 5);
	int kind = int(mod(cell, 3.0));
	float flip = mod(cell, 2.0) < 0.5 ? 1.0 : -1.0;
	float asp = kind == 0 ? 0.46 : (kind == 1 ? 0.38 : 0.3);
	float L = 0.82;
	// (the leaf lies slantwise across the band, its stalk on the vine)
	vec2 q = vec2(f, p.y * flip + 0.05);
	vec2 uv = vec2((q.x - 0.06) / (asp * L), (q.y + 0.42) / L);
	float vein;
	float d = leaf_shape(vec2(uv.x * asp, uv.y), kind, asp, h.x, vein);
	float cov = d < 0.0 ? 1.0 : 0.0;
	float fw = max(fwidth(d), 1e-4);
	cov = 1.0 - smoothstep(-fw, fw, d);
	// the vine along the middle
	float vy = 0.07 * sin(p.x * 6.2832);
	float vine = 1.0 - smoothstep(0.035, 0.035 + max(fwidth(p.y), 1e-4) * 1.5, abs(p.y - vy));
	col = leaf_ramp(0.15 + 0.75 * h.y);
	// satin stitches slanting along the leaf, the vein a line of gold
	float st = 0.5 + 0.5 * sin((uv.x * 3.0 + uv.y * 7.0) * 6.2832 * 1.5);
	col *= 0.85 + 0.2 * st;
	col = mix(col, thread_col, (1.0 - smoothstep(0.01, 0.03, vein)) * 0.7);
	float m = max(cov, vine);
	col = mix(thread_col * 0.9, col, cov);
	return m;
}

void fragment() {
	vec3 c = vec3(1.0);
	float rough = 0.8;
	float spec = 0.3;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float ndv = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	if (part < 0.5) {
		// hands
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0)) * cleave_ao(rp);
		// (up her chest and neck the skin's fill eases to her face's, so face, neck and chest share one shade tone:
		// Ted, Dec 9, "in shade the base of the neck and upper chest go dark/mauve")
		back = mix(skin_col * vec3(0.55, 0.22, 0.16) * 0.4, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
		rough = 0.55;
		spec = 0.4;
	} else if (part < 2.5) {
		// the bodice (cream linen, an embroidered vine of little leaves down its front, a russet band along its
		// neckline; skin above it) and the fitted rust sleeves
		bool body = part < 1.5;
		float nd = 1.0;
		if (body) { nd = rp.z > 0.0 ? neck_d(rp) : (1.9 - rp.y); }
		// (where the arm's own paint starts: out past her shoulder)
		bool sleeve = !body || abs(rp.x) > 0.3;
		if (body && (rp.y > 1.905 || nd < 0.0)) {
			c = skin_col * (0.98 + 0.03 * n3(rp * 140.0)) * cleave_ao(rp);
			back = mix(skin_col * vec3(0.55, 0.22, 0.16) * 0.4, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
			rough = 0.55;
			spec = 0.4;
		} else if (body && nd < 0.014) {
			// the neckline's band: russet, a line of tiny gold leaves along it, a gold cord at its edge
			float along = at2(rp.x, rp.z + 0.01) * 0.1 / 0.014;
			vec3 lc;
			float lb = leaf_band(vec2(along * 0.8, (nd / 0.014 - 0.5) * 0.9), 3.0, lc);
			c = mix(russet_col * (0.92 + 0.1 * n3(rp * 600.0)), mix(thread_col, lc, 0.35), lb);
			float edge = 1.0 - smoothstep(0.0012, 0.0024, nd);
			c = mix(c, gold_metal(NORMAL, VIEW), edge);
			metal = edge * 0.8;
			rough = mix(0.6, 0.3, max(lb, edge));
			c *= fold_ao(rp);
		} else if (sleeve) {
			// a fine rib running down the arm
			float ph = at2(rp.z, rp.y - 1.82);
			float rib = 0.5 + 0.5 * sin(ph * 46.0);
			float fwr = fwidth(ph * 46.0);
			rib = mix(rib, 0.5, smoothstep(0.6, 1.6, fwr));
			c = rust_col * (0.84 + 0.2 * rib) * (0.97 + 0.05 * n3(rp * 300.0));
			rough = 0.82;
			spec = 0.25;
		} else {
			// cream linen: a fine weave
			float wv = 0.5 + 0.25 * sin(rp.x * 2200.0) + 0.25 * sin(rp.y * 2200.0);
			wv = mix(wv, 0.5, smoothstep(0.5, 1.5, fwidth(rp.x * 2200.0)));
			c = linen_col * (0.93 + 0.07 * wv) * (0.97 + 0.05 * n3(rp * 90.0));
			// the vine down her front, from her waist to the neckline, leaves off it on alternate sides
			if (rp.z > 0.0 && abs(rp.x) < 0.07 && rp.y > 1.43) {
				float vx = 0.008 * sin(rp.y * 70.0);
				float fwv = max(fwidth(rp.x), 1e-5);
				float vine = 1.0 - smoothstep(0.0012, 0.0012 + fwv * 1.5, abs(rp.x - vx));
				vec3 vc2 = thread_col * 0.85;
				float cov = vine;
				float sp = 0.034;
				float ci = floor((rp.y - 1.43) / sp);
				for (int k = -1; k <= 0; k++) {
					float cc = ci + float(k);
					float yc = 1.43 + (cc + 0.5) * sp;
					float sd = mod(cc, 2.0) < 0.5 ? 1.0 : -1.0;
					vec3 hh = lf_h3(int(cc), 17, 3);
					vec2 root = vec2(0.008 * sin(yc * 70.0), yc);
					vec2 dir = normalize(vec2(sd * 0.9, 0.55));
					vec2 rel = vec2(rp.x, rp.y) - root;
					float L = 0.03;
					int kind = int(mod(cc, 3.0));
					float asp = kind == 0 ? 0.46 : (kind == 1 ? 0.38 : 0.3);
					vec2 lu = vec2(dot(rel, vec2(dir.y, -dir.x)) / (asp * L), dot(rel, dir) / L);
					float vein;
					float d = leaf_shape(vec2(lu.x * asp, lu.y), kind, asp, hh.x, vein);
					float fwd = max(fwidth(d), 1e-4);
					float lc = 1.0 - smoothstep(-fwd, fwd, d);
					if (lc > 0.0) {
						vec3 col = leaf_ramp(0.1 + 0.8 * hh.y);
						col *= 0.85 + 0.2 * (0.5 + 0.5 * sin((lu.x * 2.0 + lu.y * 6.0) * 9.42));
						col = mix(col, thread_col, (1.0 - smoothstep(0.01, 0.03, vein)) * 0.6);
						vc2 = mix(vc2, col, lc);
						cov = max(cov, lc);
					}
				}
				// (fading out as it nears the neckline)
				cov *= smoothstep(0.0, 0.03, nd);
				c = mix(c, vc2, cov);
				rough = mix(rough, 0.5, cov);
			}
			c *= fold_ao(rp);
			rough = mix(rough, 0.78, 0.5);
		}
	} else if (part < 3.5) {
		// the cuffs: amber with a gold leaf band, cut into leaf points at the open end; russet inside
		float around = UV.x * 10.0;
		float f = fract(around) - 0.5;
		float tipk = pow(abs(sin(3.14159 * (f + 0.5))), 0.7);
		float cut = 0.62 + 0.38 * tipk;
		if (UV.y > cut) { discard; }
		c = FRONT_FACING ? amber_col * (0.9 + 0.1 * n3(rp * 500.0)) : russet_col * 0.8;
		float vein = abs(f) * 0.1;
		float rim = 1.0 - smoothstep(0.0, 0.05, cut - UV.y);
		c = mix(c, thread_col, (max(rim, (1.0 - smoothstep(0.004, 0.009, vein)) * smoothstep(0.5, 0.75, UV.y)) * 0.8) * (FRONT_FACING ? 1.0 : 0.0));
		rough = 0.7;
	} else if (part < 4.5) {
		c = gold_metal(NORMAL, VIEW) * (0.92 + 0.12 * n3(rp * 500.0));
		emit = pow(gold_col, vec3(2.2)) * 0.04;
		metal = 0.9;
		rough = 0.28;
		spec = 0.6;
	} else if (part < 5.5) {
		// the underskirt: cream deepening to amber toward the hem; embroidered leaves drifting down it, more of them
		// lower down; a band of leaves round the hem
		float th = at2(rp.x, rp.z + 0.025);
		float lowk = smoothstep(1.0, 0.05, rp.y);
		c = mix(cream_col, amber_light_col, lowk * 0.7);
		c = mix(c, amber_col, smoothstep(0.35, 0.0, rp.y) * 0.45);
		c *= 0.95 + 0.06 * n3(vec3(th * 30.0, rp.y * 6.0, 1.0));
		vec2 g = vec2(th * 0.33, rp.y) / 0.075;
		vec2 gi = floor(g);
		for (int i = -1; i <= 1; i++) {
			for (int j = -1; j <= 1; j++) {
				vec2 cid = gi + vec2(float(i), float(j));
				vec3 hh = lf_h3(int(cid.x) + 500, int(cid.y) + 500, 9);
				if (hh.x > 0.15 + 0.55 * smoothstep(0.1, 1.1, cid.y * 0.075)) { continue; }
				vec2 cen = cid + 0.5 + (hh.yz - 0.5) * 0.5;
				float an = hh.y * 6.2832;
				vec2 dir = vec2(sin(an), cos(an));
				vec2 rel = g - cen;
				int kind = int(hh.z * 2.99);
				float asp = kind == 0 ? 0.46 : (kind == 1 ? 0.38 : 0.3);
				float L = 0.62;
				vec2 lu = vec2(dot(rel, vec2(dir.y, -dir.x)) / (asp * L), dot(rel, dir) / L + 0.5);
				float vein;
				float d = leaf_shape(vec2(lu.x * asp, lu.y), kind, asp, hh.z, vein);
				float fwd = max(fwidth(d), 1e-4);
				float lc = 1.0 - smoothstep(-fwd, fwd, d);
				if (lc > 0.0) {
					vec3 col = leaf_ramp(0.1 + 0.85 * fract(hh.x * 7.0 + hh.z));
					col *= 0.86 + 0.18 * (0.5 + 0.5 * sin((lu.x * 2.0 + lu.y * 6.0) * 9.42));
					col = mix(col, thread_col, (1.0 - smoothstep(0.01, 0.03, vein)) * 0.6);
					c = mix(c, col, lc);
				}
			}
		}
		if (rp.y < 0.085) {
			vec3 lc;
			float lb = leaf_band(vec2(th / 6.28318 * 46.0, (rp.y - 0.045) / 0.05), 7.0, lc);
			c = mix(c, lc, lb);
			float line = 1.0 - smoothstep(0.0015, 0.003, abs(rp.y - 0.078));
			c = mix(c, thread_col, line);
		}
		rough = 0.78;
		if (!FRONT_FACING) { c *= 0.6; }
	} else if (part < 6.5) {
		float rib = 0.5 + 0.5 * sin(at2(rp.x - sign(rp.x) * 0.145, rp.z) * 40.0);
		c = stockings_col * (0.92 + 0.08 * rib);
		rough = 0.75;
	} else if (part < 7.5) {
		c = leather_col * (0.85 + 0.2 * n3(rp * 400.0));
		rough = 0.55;
		spec = 0.4;
	} else if (part < 8.5) {
		// the overskirt: rust at the waist deepening through russet to burgundy at the hem, a tone-on-tone damask of
		// leaves; lined in amber; its hem cut into leaf-tip dags, each veined in gold thread, a gold thread round them
		float th = vcol.a < 0.75 ? at2(rp.x, rp.z + 0.025) : UV.x;
		float y = rp.y;
		float cell = 6.28318 / 34.0;
		float f = fract(th / cell) - 0.5;
		float tipk = pow(abs(sin(3.14159 * (f + 0.5))), 0.7);
		float cut = OVER_HEM + OVER_DAG * (1.0 - tipk);
		if (vcol.a > 0.75 && y < cut) { discard; }
		float k = smoothstep(1.35, 0.1, y);
		vec3 outc = mix(rust_col, russet_col, smoothstep(0.0, 0.5, k));
		outc = mix(outc, burgundy_col, smoothstep(0.45, 1.0, k));
		// the damask
		vec2 g = vec2(th * 0.33, y) / 0.11;
		vec2 gi = floor(g);
		vec3 hh = lf_h3(int(gi.x) + 900, int(gi.y), 4);
		vec2 rel = g - gi - 0.5;
		float flip = mod(gi.x + gi.y, 2.0) < 0.5 ? 1.0 : -1.0;
		float vein;
		float dd = leaf_shape(vec2(rel.x * 0.9, rel.y * flip * 0.9 + 0.5), 0, 0.46, 0.3, vein);
		outc *= 1.0 - 0.1 * (1.0 - smoothstep(-0.02, 0.0, dd));
		outc *= 0.94 + 0.08 * n3(vec3(th * 40.0, y * 12.0, 3.0));
		vec3 inc = amber_col * (0.85 + 0.1 * n3(rp * 200.0));
		c = FRONT_FACING ? outc : inc;
		rough = FRONT_FACING ? 0.62 : 0.55;
		spec = FRONT_FACING ? 0.42 : 0.35;
		if (vcol.a > 0.75) {
			// the dag's edge and its veins
			float ed = y - cut;
			float fwe = max(fwidth(ed), 1e-5);
			float edge = 1.0 - smoothstep(0.0022, 0.0022 + fwe * 1.5, ed);
			float dy = y - OVER_HEM;
			float mid = abs(f) * cell * 0.3;
			float veinl = (1.0 - smoothstep(0.0012, 0.0024, mid)) * (1.0 - smoothstep(OVER_DAG * 0.8, OVER_DAG * 1.1, dy));
			float side = abs(fract((dy - abs(f) * cell * 0.45) / 0.022) - 0.5);
			float veins = (1.0 - smoothstep(0.03, 0.08, side)) * smoothstep(0.004, 0.012, ed) * (1.0 - smoothstep(OVER_DAG * 0.5, OVER_DAG * 0.95, dy)) * 0.6;
			float gl = max(edge, max(veinl, veins));
			c = mix(c, FRONT_FACING ? thread_col : thread_col * 0.8, gl * 0.9);
			rough = mix(rough, 0.4, gl);
		} else {
			// (the rolled front edge: the amber lining turned out over the cord)
			c = amber_col * (0.85 + 0.2 * ndv);
			rough = 0.5;
		}
	} else if (part < 10.5) {
		// the cape: amber wool (a soft twill), its border a band of russet embroidered with gold and warm leaves; cream
		// lining inside; the hood the same, its rolled rim the lining
		vec2 m = UV;
		bool hood = vcol.a > 0.4 && vcol.a < 0.6;
		bool roll = vcol.a < 0.4;
		float tw = 0.5 + 0.5 * sin((rp.x * 0.7 + rp.y) * 1500.0);
		tw = mix(tw, 0.5, smoothstep(0.5, 1.5, fwidth((rp.x * 0.7 + rp.y) * 1500.0)));
		vec3 wool = cape_col * (0.9 + 0.08 * tw) * (0.94 + 0.08 * n3(rp * 80.0));
		vec3 lining = cream_col * (0.9 + 0.06 * n3(rp * 300.0));
		if (roll) {
			c = lining * (0.95 + 0.1 * ndv);
		} else if (hood) {
			c = FRONT_FACING ? wool : lining;
			// a seam down its middle, the cloth gathered toward its point
			float seam = 1.0 - smoothstep(0.012, 0.03, abs(m.x));
			c *= 1.0 - 0.12 * seam * smoothstep(0.2, 0.9, m.y);
			c *= 1.0 - 0.07 * (0.5 + 0.5 * sin(m.x * 18.0 + m.y * 4.0)) * m.y;
		} else {
			c = FRONT_FACING ? wool : lining;
			float bd = min(m.x, m.y);
			if (FRONT_FACING && bd < 0.05) {
				vec3 lc;
				float along = m.x < m.y ? m.y : m.x;
				float lb = leaf_band(vec2(along / 0.034, (bd - 0.025) / 0.034), 11.0, lc);
				vec3 bandc = russet_col * (0.92 + 0.06 * tw);
				bandc = mix(bandc, lc, lb);
				float line = 1.0 - smoothstep(0.0012, 0.0026, abs(bd - 0.05));
				c = mix(bandc, thread_col, line);
			}
		}
		rough = 0.85;
		spec = 0.22;
	} else if (part < 11.5) {
		// the velvet sash: deep, with a soft sheen edge-on and two gold threads
		c = velvet_col * (0.7 + 0.55 * pow(1.0 - ndv, 1.6));
		float yb = (rp.y - BELT_LO) / (BELT_HI - BELT_LO);
		float th = 1.0 - smoothstep(0.015, 0.035, min(abs(yb - 0.14), abs(yb - 0.86)));
		c = mix(c, thread_col, th * 0.85);
		rough = mix(0.75, 0.4, th);
		spec = 0.3;
	} else if (part < 12.5) {
		// the pumpkin: ribbed orange skin, darker in the grooves; its grin carved on its outward face and glowing
		vec2 q = vec2((UV.x < 0.5 ? UV.x : UV.x - 1.0) * 6.2832 * 0.03, (UV.y - 0.5) * 0.044);
		float groove = pow(abs(cos(UV.x * 6.2832 * 5.0)), 6.0);
		c = mix(pumpkin_col, pumpkin_dark_col, groove * 0.55 + 0.25 * (1.0 - smoothstep(0.0, 0.25, UV.y)) + 0.2 * smoothstep(0.8, 1.0, UV.y));
		c *= 0.92 + 0.12 * n3(rp * 900.0);
		// the face: two triangle eyes, a triangle nose, a wide toothy grin
		float face = 0.0;
		vec2 e = vec2(abs(q.x) - 0.0072, q.y - 0.0045);
		float eye = max(max(-e.y - 0.0004, e.y * 0.6 + abs(e.x) * 1.0 - 0.0034), -1.0);
		face = max(face, 1.0 - step(0.0, eye));
		vec2 nq = vec2(q.x, q.y + 0.0007);
		float nose = max(-nq.y - 0.0016, nq.y * 0.8 + abs(nq.x) * 1.4 - 0.0013);
		face = max(face, 1.0 - step(0.0, nose));
		float mx = q.x / 0.0145;
		float my = q.y + 0.0062 - 0.0055 * mx * mx;
		float mouth = max(abs(mx) - 1.0, max(-my - 0.0026 * (1.0 - mx * mx), my - 0.0004));
		float tooth = step(abs(fract(mx * 2.0 + 0.5) - 0.5), 0.13) * step(-0.0012, my) * step(abs(mx), 0.8);
		face = max(face, (1.0 - step(0.0, mouth)) * (1.0 - tooth));
		float flick = 0.85 + 0.1 * sin(TIME * 7.3) + 0.05 * sin(TIME * 13.1);
		c = mix(c, glow_col, face);
		emit = pow(glow_col, vec3(2.2)) * 2.2 * flick * face + pow(pumpkin_col, vec3(2.2)) * 0.05;
		rough = mix(0.45, 0.8, face);
		spec = 0.45;
		back = pumpkin_col * 0.25;
	} else if (part < 13.5) {
		c = stem_col * (0.8 + 0.3 * n3(rp * 1200.0));
		rough = 0.75;
	} else if (part < 14.5) {
		vec3 lc;
		float vk;
		float inleaf = autumn_leaf(UV, vcol.a, int(vcol.b * 2.0 + 0.5), vcol.r, vcol.g, lc, vk);
		if (inleaf < 0.5) { discard; }
		c = FRONT_FACING ? lc : lc * 0.8;
		back = lc * 0.5;
		rough = 0.55;
	} else {
		// a gold leaf: the leaf's shape in gold, its veins raised and bright
		vec3 lc;
		float vk;
		float inleaf = autumn_leaf(UV, vcol.a, int(vcol.b * 2.0 + 0.5), 0.0, vcol.g, lc, vk);
		if (inleaf < 0.5) { discard; }
		c = mix(gold_metal(NORMAL, VIEW), gold_light_col, vk * 0.6);
		metal = 0.9;
		rough = mix(0.3, 0.18, vk);
		spec = 0.6;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	METALLIC = metal;
	EMISSION = emit;
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
}
"""
