# Instruments, gear and gold at the finish of the crowns (Dec 23): coins, the band's brass and strings, the organ, the synth and
# the harpsichord from behind, the dynamite, and (finish2_b18_gear.gd) the server rack and the printer. band.gd, band_synth.gd,
# band_early.gd, refined_dungeon.gd, extra_props.gd, keepsake_props.gd and printer_prop.gd keep the kinds, sizes, hinges and
# part names, and send the drawing here. Every one of these is a prop you walk round: its back is as finished as its front.
#
# Built with finish_switches.gd's bags (SW: normals written, never worked out) and fine_kit.gd's shapes put into them (fk()).
# Its own substances are modes 130 to 134 of fine_shaders.gd:
#   g_gold   struck gold. alpha 1: a coin's face, uv into fine_kit's printed sheet; 0: its rim, u reeds round it, v across it
#   g_brass  lacquered brass, plated silver. alpha 1 bright .. 0 a joint; uv.x the dirt lying there
#   g_wood   varnished tone wood, uv metres along and across the grain (as finish_home.gd's h_wood). alpha 0 a rubbed edge;
#            uv2.y its seed, plus RIBBON / FLAMED / SPRUCE, plus JOINED (two halves meeting at v = 0)
#   g_shell  gear: uv2.y its seed, plus PLASTIC / STEEL (uv.x dirt), PERFORATED / LOUVRES (uv metres). alpha 0 an arris
#   g_print  uv2.y under 1 a sticker (uv metres from its top left, uv2.x its width, alpha its height x 5); over 1 a dynamite stick
# No textures of its own, no particles, no instance uniforms, no global random numbers.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const SW = preload("res://scripts/finish_switches.gd")
const FH = preload("res://scripts/finish_home.gd")
const CP = preload("res://scripts/classic_props.gd")
const P = preload("res://scripts/kitchen_parts.gd")

const MODES := {"g_gold": 130, "g_brass": 131, "g_wood": 132, "g_shell": 133, "g_print": 134}
const RIBBON := 0.0
const FLAMED := 1.0
const SPRUCE := 2.0
const JOINED := 4.0
const PLASTIC := 0.0
const STEEL := 1.0
const PERFORATED := 2.0
const LOUVRES := 3.0

const X := Vector3(1.0, 0.0, 0.0)
const Y := Vector3(0.0, 1.0, 0.0)
const Z := Vector3(0.0, 0.0, 1.0)

const GOLD := Color(0.95, 0.72, 0.2)
const BRASS := Color(0.95, 0.73, 0.27)
const BRASS_D := Color(0.8, 0.56, 0.2)
const SILVER := Color(0.84, 0.85, 0.87)
const EBONY := Color(0.085, 0.07, 0.065)
const IVORY := Color(0.93, 0.9, 0.81)
const BLACK := Color(0.075, 0.075, 0.082)

static var _mats := {}


static func owns(bucket: String) -> bool:
	return bucket.begins_with("g_") or bucket.begins_with("x_") or bucket.begins_with("h_")


static func material(bucket: String) -> Material:
	var b := bucket.get_slice(":", 0)
	if b.begins_with("h_"):
		return FH.material(b)
	if not MODES.has(b):
		return FK.material(b)
	if not _mats.has(b):
		var m := ShaderMaterial.new()
		m.shader = (FK.material("x_wood") as ShaderMaterial).shader   # (the one SOLID shader, already warmed up)
		m.set_shader_parameter("mode", MODES[b])
		if b == "g_gold":
			m.set_shader_parameter("sheet", load(FK.PRINT))
		_mats[b] = m
	return _mats[b]


# (No dirt overlay: its blotches are for stone and rough wood.)
static func dress(mi: MeshInstance3D) -> void:
	mi.set_meta("clean", true)


# The mesh of a bucket, a bag or a SurfaceTool.
static func end(b) -> Mesh:
	return (b as SW.Bag).mesh() if b is SW.Bag else CP._end(b, true)


# [[bucket, mesh], ...] of everything in k, bags and SurfaceTools alike.
static func meshes(k: Dictionary) -> Array:
	var out := []
	for b: String in k:
		if b.begins_with("@"):
			continue
		var mesh := end(k[b])
		if mesh != null and mesh.get_surface_count() > 0:
			out.append([b, mesh])
	return out


# ---------------------------------------------------------------- the kit

static func bag(k: Dictionary, bucket: String) -> SW.Bag:
	return SW._b(k, bucket)


static func _c(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


# A shape of fine_kit.gd's or finish_home.gd's (make(st) at the origin) put into a bag at xf. dirt 0 or more: its uvs are dropped
# (for g_brass and g_shell, whose uv.x is dirt). add goes on every uv2.y: which wood, which sort of gear.
static func fk(k: Dictionary, bucket: String, xf: Transform3D, make: Callable, dirt := -1.0, add := 0.0) -> void:
	var st := FK.begin()
	make.call(st)
	st.generate_normals()
	var arr := st.commit_to_arrays()
	if arr[Mesh.ARRAY_VERTEX] == null:
		return
	var b := bag(k, bucket)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var us: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var ws: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	for i in vs.size():
		b.v.append(xf * vs[i])
		b.n.append((xf.basis * ns[i]).normalized())
		b.u.append(us[i] if dirt < 0.0 else Vector2(dirt, 0.0))
		b.w.append(Vector2(0.0, ws[i].y + add))
	b.c.append_array(arr[Mesh.ARRAY_COLOR])


# Turned on a lathe from `at` along dir, all one smooth skin: prof [[radius, height, colour?, new group?, sharp?], ...], drawn as a
# curve with `n2` steps a stretch.
static func lathe(k: Dictionary, bucket: String, at: Vector3, dir: Vector3, prof: Array, n: int, n2 := 2, dirt := 0.0, seed := 0.1, add := 0.0) -> void:
	var pf := FK.curve(prof, n2) if n2 > 1 else prof
	fk(k, bucket, SW._axis(at, dir), func(st: SurfaceTool) -> void: FK.turn(st, pf, n, seed), dirt, add)


# Turned with crisp edges: pts [[radius, height, colour?], ...] up the outside (SW._spin's rows). al: one alpha for all of it.
static func spin(k: Dictionary, bucket: String, at: Vector3, dir: Vector3, pts: Array, n: int, col: Color, opt := {}) -> void:
	SW._spin(bag(k, bucket), SW._axis(at, dir), pts, n, col, opt)


# A round bar or pipe; radii a number or one for each point; ends 0 open, 1 cut flat, 2 domed.
static func pipe(k: Dictionary, bucket: String, pts: Array, radii, n: int, col: Color, ends := [0, 0], opt := {}) -> void:
	var o := opt.duplicate()
	o["ends"] = ends
	SW._round(bag(k, bucket), Transform3D(), pts, radii, n, col, o)


# A closed box with bevelled arrises, full size s, its middle at c; seed carries the sort (g_wood: the grain lies along `grain`).
static func box(k: Dictionary, bucket: String, c: Vector3, s: Vector3, bev: float, col: Color, seed := 0.1, bas := Basis(), al := -1.0) -> void:
	var o := {"seed": seed, "bev": bev, "fade": minf(0.006, minf(s.x, s.z) * 0.2)}
	if al >= 0.0:
		o["al"] = al
	SW._cast(bag(k, bucket), Transform3D(bas, c - bas.y * s.y * 0.5), SW._rect(s.x, s.z), [[bev * 0.7, 0.0], [0.0, bev * 0.7], [0.0, s.y], [minf(s.x, s.z) * 0.2, s.y]], col, o)


# A wooden board whose grain runs along axis `grain` (0 x, 1 y, 2 z), for g_wood and h_wood.
static func board(k: Dictionary, bucket: String, c: Vector3, s: Vector3, r: float, col: Color, grain := 0, seed := 0.1, bas := Basis(), add := 0.0) -> void:
	fk(k, bucket, Transform3D(), func(st: SurfaceTool) -> void: FH.plank(st, c, s, r, col, grain, seed, bas), -1.0, add)


# A flat face facing bas.z, w by h, its middle at c; uv metres from its middle (perforated sheet, louvres: v up it).
static func face(k: Dictionary, bucket: String, c: Vector3, w: float, h: float, col: Color, seed := 0.1, bas := Basis()) -> void:
	var q := []
	for p: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		var d := p * Vector2(w, h)
		q.append([c + bas * Vector3(d.x, d.y, 0.0), bas.z, col, d])
	bag(k, bucket).quad(Transform3D(), q[0], q[1], q[2], q[3], seed)


# A printed sticker facing bas.z, its middle at c.
static func sticker(k: Dictionary, c: Vector3, w: float, h: float, seed: float, bas := Basis(), col := Color(0.93, 0.93, 0.9), bucket := "g_print") -> void:
	var b := bag(k, bucket)
	b.grain = w
	var q := []
	for p: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		q.append([c + bas * Vector3(p.x * w, p.y * h, 0.0), bas.z, _c(col, h * 5.0), Vector2((p.x + 0.5) * w, (0.5 - p.y) * h)])
	b.quad(Transform3D(), q[0], q[1], q[2], q[3], seed)
	b.grain = 0.0


# Words lying on a face at xf (x along them, z out of it), capitals h high, their middle at the origin, no wider than fit.
static func words(k: Dictionary, bucket: String, xf: Transform3D, txt: String, h: float, fit: float, col: Color, seed := 0.0) -> void:
	var st := P.begin()
	load("res://scripts/town_fronts.gd")._text_flat(st, txt, Vector3(0, -h * 0.5, 0), h, fit, col)
	var arr := st.commit_to_arrays()
	if arr[Mesh.ARRAY_VERTEX] == null:
		return
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var b := bag(k, bucket)
	for i in range(0, v.size(), 3):
		b.tri(xf, [v[i], Z, col, Vector2.ZERO], [v[i + 1], Z, col, Vector2.ZERO], [v[i + 2], Z, col, Vector2.ZERO], seed)


# A cross-headed screw let into a face, out along `out`.
static func screw(k: Dictionary, at: Vector3, out: Vector3, r: float, turn := 0.3, col := SW.STEEL) -> void:
	var xf := SW._axis(at, out) * Transform3D(Basis(Y, turn), Vector3.ZERO)
	var b := bag(k, "x_steel")
	SW._press(b, xf, SW._circle(r, 10), [[0.0, -0.0003, 0.0, 0.1, 0.0], [r * 0.08, r * 0.2, 0.55, 0.1, 0.0], [r * 0.5, r * 0.36, 0.86, 0.1, 0.0]], col, {"metres": true})
	for a: float in [0.0, PI * 0.5]:
		var bx := Basis(Y, a)
		var q := []
		for p: Vector2 in [Vector2(-0.56, -0.12), Vector2(0.56, -0.12), Vector2(0.56, 0.12), Vector2(-0.56, 0.12)]:
			q.append([bx * Vector3(p.x * r, r * 0.38 + 0.0001 + a * 0.00005, p.y * r), Y, Color(0.1, 0.1, 0.11, 0.2), Vector2.ZERO])
		b.quad(xf, q[0], q[1], q[2], q[3])


# Points round a smooth way through pts, `n` steps a stretch.
static func bend(pts: Array, n := 6) -> Array:
	var out := []
	var m := pts.size()
	for i in m - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var a0: Vector3 = pts[i - 1] if i > 0 else a * 2.0 - b
		var b1: Vector3 = pts[i + 2] if i < m - 2 else b * 2.0 - a
		var l := a.distance_to(b)
		a0 = a + (a0 - a).limit_length(l * 1.3)
		b1 = b + (b1 - b).limit_length(l * 1.3)
		for j in n:
			out.append(a.cubic_interpolate(b, a0, b1, float(j) / n))
	out.append(pts[m - 1])
	return out


# ---------------------------------------------------------------- gold (182)

# One struck coin lying on xf (a halo on one face, horns on the other), r its radius, n sides. teeth: the reeds of its rim are cut
# in its shape too (a coin on its own).
static func coin(st: SurfaceTool, xf: Transform3D, r: float, h: float, n: int, seed: float, col := GOLD, teeth := false) -> void:
	var bas := xf.basis
	var rim: Array[Vector3] = []
	for j in n:
		var a := TAU * j / n
		rim.append(Vector3(cos(a), 0.0, sin(a)))
	var reeds := roundf(TAU * r / 0.0105)
	for f in 2:
		var y := h if f == 0 else 0.0
		var what := "coin_halo" if (seed < 0.5) == (f == 0) else "coin_horns"
		var way := 1.0 if f == 0 else -1.0
		var q := []
		for d in rim:
			q.append([xf * (d * r * 0.985 + Vector3.UP * y), _c(col, 1.0), FK.rect_uv(what, 0.5 + d.x * 0.485, 0.5 - d.z * 0.485 * way)])
		FK.grp(st, seed)
		for j in range(1, n - 1):
			FK.tri(st, q[0], q[j], q[j + 1], bas.y * way)
	FK.grp(st, seed)
	var ys := [0.0, h] if not teeth else [0.0, h * 0.12, h * 0.88, h]
	var rs := [0.985, 0.985] if not teeth else [0.985, 1.0, 1.0, 0.985]
	var m := n if not teeth else int(reeds) * 2
	for i in ys.size() - 1:
		for j in m:
			var q := []
			for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a := TAU * float(e[1]) / m
				var rr: float = r * float(rs[e[0]]) * (0.988 if teeth and e[1] % 2 == 1 and rs[e[0]] == 1.0 else 1.0)
				q.append([xf * Vector3(cos(a) * rr, ys[e[0]], sin(a) * rr), _c(col, 0.0), Vector2(reeds * float(e[1]) / m + (0.5 if teeth else 0.0), float(ys[e[0]]) / h)])
			var am := TAU * (j + 0.5) / m
			FK.quad(st, q[0], q[1], q[2], q[3], bas * Vector3(cos(am), 0.0, sin(am)))


static func _h(i: float, s := 0.0) -> float:
	return SW._h(i, s)


# One of a treasure heap's hundreds of coins, on xf: a plain disc, a little domed on top, its strike and its reeds all in the
# shader. From 12 sides up it has a flat border round the dome. (Shape and triangles: as refined_dungeon.gd's lathe made them.)
static func heap_coin(st: SurfaceTool, xf: Transform3D, r: float, h: float, n: int, seed: float, col := GOLD) -> void:
	var bas := xf.basis
	var low := 0.0 if n >= 12 else -0.004
	var reeds := roundf(TAU * r / 0.0105)
	var at := func(a: float, rr: float, y: float, what: String, way: float) -> Array:
		var d := Vector2(cos(a), sin(a)) * rr / r * 0.485
		return [xf * Vector3(cos(a) * rr, y, sin(a) * rr), _c(col, 1.0), FK.rect_uv(what, 0.5 + d.x, 0.5 - d.y * way)]
	var top := "coin_halo" if seed < 0.5 else "coin_horns"
	var under := "coin_horns" if seed < 0.5 else "coin_halo"
	for f in 3:   # (the top, the underside, the rim)
		FK.grp(st, seed)
		for j in n:
			var a0 := TAU * j / n
			var a1 := TAU * (j + 1) / n
			if f == 0:
				var rr := r * 0.82 if n >= 12 else r
				FK.tri(st, at.call(0.0, 0.0, h * 1.06, top, 1.0), at.call(a0, rr, h, top, 1.0), at.call(a1, rr, h, top, 1.0), bas.y)
				if n >= 12:
					FK.quad(st, at.call(a0, rr, h, top, 1.0), at.call(a1, rr, h, top, 1.0), at.call(a1, r, h, top, 1.0), at.call(a0, r, h, top, 1.0), bas.y)
			elif f == 1:
				FK.tri(st, at.call(0.0, 0.0, low, under, -1.0), at.call(a0, r, low, under, -1.0), at.call(a1, r, low, under, -1.0), -bas.y)
			else:
				var q := []
				for e: Vector2 in [Vector2(a0, low), Vector2(a0, h), Vector2(a1, h), Vector2(a1, low)]:
					q.append([xf * Vector3(cos(e.x) * r, e.y, sin(e.x) * r), _c(col, 0.0), Vector2(reeds * e.x / TAU, 0.0 if e.y < h * 0.5 else 1.0)])
				FK.quad(st, q[0], q[1], q[2], q[3], bas * Vector3(cos((a0 + a1) * 0.5), 0.0, sin((a0 + a1) * 0.5)))


# A coin on its own, for refined_dungeon.gd's buckets.
static func lone_coin(k: Dictionary, xf: Transform3D, r: float, h: float) -> void:
	coin(_gold(k, "g_gold"), xf, r, h, 72, 0.2, GOLD, true)


static func _gold(k: Dictionary, bucket: String) -> SurfaceTool:
	if not k.has(bucket):
		k[bucket] = FK.begin()
	return k[bucket]


const COIN_R := 0.105
const COIN_H := 0.03
const COIN_STEP := 0.031

# Columns of coin on xf: stacks [[x, z, how many], ...], each coin a little off the one below, one here and there knocked further
# out. spill: the ones that slid off, in a mesh named Loose* that nobody bumps into, so what you stand on is the columns alone, as
# it always was: ["lie", x, z] flat on the floor, ["on", way round, how far off] half on the last one lying there, ["lean", column,
# way round, how steep] propped against a column's foot.
# (`sides` round each coin: fewer where they stand on a piece that is heavy already)
static func coin_stacks(k: Dictionary, xf: Transform3D, stacks: Array, spill: Array, seed: int, sides := 24) -> void:
	var st := _gold(k, "g_gold")
	for i in stacks.size():
		var s: Array = stacks[i]
		var n := int(s[2])
		var off := Vector2.ZERO
		for j in n:
			var a := TAU * _h(j + i * 40, seed)
			off = off * 0.72 + Vector2.from_angle(a) * 0.0065 * (0.4 + _h(j, seed + i))
			if _h(j + i * 17, seed + 3) < 0.13 and j > 0 and j < n - 1:
				off += Vector2.from_angle(a) * 0.008
			off = off.limit_length(0.014) if n > 1 else Vector2.ZERO
			coin(st, xf * Transform3D(Basis(Vector3.UP, a * 3.0), Vector3(float(s[0]) + off.x, COIN_STEP * j, float(s[1]) + off.y)), COIN_R, COIN_H, sides, _h(j + i * 31, seed + 7))
	if spill.is_empty():
		return
	var loose := _gold(k, "g_gold:LooseCoins")
	var up := Vector3.UP
	var last := Vector3.ZERO
	for i in spill.size():
		var e: Array = spill[i]
		var sd := _h(i, seed + 11)
		if e[0] == "lie":
			last = Vector3(e[1], 0.0005, e[2])
			coin(loose, xf * Transform3D(Basis(up, sd * 9.0), last), COIN_R, COIN_H, 24, sd)
			continue
		var way := Vector3(cos(float(e[2] if e[0] == "lean" else e[1])), 0.0, sin(float(e[2] if e[0] == "lean" else e[1])))
		var foot := Vector3.ZERO   # (its lowest point)
		var tilt := 0.0
		if e[0] == "on":
			var d := COIN_R * float(e[2])
			tilt = atan((COIN_H + 0.001) / (d - COIN_R))
			foot = Vector3(last.x, 0.0, last.z) + way * d
		else:
			var s: Array = stacks[int(e[1])]
			tilt = float(e[3])
			foot = Vector3(s[0], 0.0, s[1]) + way * (COIN_R + 0.012 + COIN_R * 2.0 * cos(tilt))
		var sl := up * sin(tilt) - way * cos(tilt)
		var nr := up * cos(tilt) + way * sin(tilt)
		coin(loose, xf * Transform3D(Basis(sl, nr, sl.cross(nr)) * Basis(up, sd * 7.0), foot + sl * COIN_R), COIN_R, COIN_H, 24, sd)


# ---------------------------------------------------------------- the band (band.gd's fill() asks for these)

const LAY := Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3.ZERO)   # (a fiddle lying on its back, its neck to +x)
const BAND := ["band_bass", "band_guitar", "band_violin", "band_trumpet", "band_tuba", "band_organ"]

# Everything band.gd's fill() keeps of an instrument: [["part|bucket", mesh], ..., ["@", shift, hinges, where its notes rise]].
static func band(id: String) -> Array:
	var k := {}
	match id:
		"band_organ": load("res://scripts/finish2_b18_gear.gd").organ(k)
		"band_trumpet":
			var t := {}
			trumpet(t)
			placed(k, t, Transform3D(Basis(X, PI * 0.5).scaled(Vector3.ONE * 1.1), Vector3.ZERO))
		"band_tuba": tuba(k)
		"band_bass": viol(k, 2.85, true, BASSWOOD)
		"band_guitar":
			var g := {}
			guitar(g)
			placed(k, g, Transform3D(Basis(X, -0.2), Vector3(0, 0.066, 0.02)))
			guitar_stand(k)
		"band_violin":
			var s := 1.15
			var v := {}
			viol(v, s, false, VARNISH)
			placed(k, v, LAY)
			var b := {}
			bow(b, s)
			# (the bow lies across the strings between the bridge and the end of the fingerboard)
			var cross := LAY * Vector3(0.0, 0.2035 * s, (0.034 + 0.011 + 0.031) * s)
			var turn := Basis(Y, 0.6)
			placed(k, b, Transform3D(turn, cross - turn * Vector3(0.74 * s * 0.45, 0.0, 0.0)))
			_hinge(k, "bow", cross)
	var out := meshes(k)
	var ab: AABB = (out[0][1] as Mesh).get_aabb()
	for e: Array in out:
		ab = ab.merge((e[1] as Mesh).get_aabb())
	out.append(["@", Vector3(-ab.get_center().x, -ab.position.y, -ab.get_center().z), k.get("@piv", {}), k.get("@notes", ab.get_center())])
	return out


# Everything in `sub` put into k at xf, hinges and all.
static func placed(k: Dictionary, sub: Dictionary, xf: Transform3D) -> void:
	for b: String in sub:
		if b == "@piv":
			for part: String in sub[b]:
				_hinge(k, part, xf * (sub[b][part] as Vector3))
		elif b == "@notes":
			k[b] = xf * (sub[b] as Vector3)
		else:
			var from: SW.Bag = sub[b]
			var to := bag(k, b)
			for i in from.v.size():
				to.v.append(xf * from.v[i])
				to.n.append((xf.basis * from.n[i]).normalized())
			to.c.append_array(from.c)
			to.u.append_array(from.u)
			to.w.append_array(from.w)


static func _hinge(k: Dictionary, part: String, at: Vector3) -> void:
	var pv: Dictionary = k.get("@piv", {})
	pv[part] = at
	k["@piv"] = pv


# Turned round dir from `at`, normals written: rows [[radius, height, alpha, uv.x, colour?], ...] up the outside, over the rim and
# down inside. A turn sharper than about 40 degrees is an edge, a gentler one is rounded over. metres: uv round it and up it.
static func ring(k: Dictionary, bucket: String, at: Vector3, dir: Vector3, rows: Array, n: int, col: Color, seed := 0.1, metres := false, squash := 1.0) -> void:
	var b := bag(k, bucket)
	var xf := SW._axis(at, dir)
	var m := rows.size()
	var nr: Array[Vector2] = []
	for i in m - 1:
		nr.append(Vector2(float(rows[i + 1][1]) - float(rows[i][1]), float(rows[i][0]) - float(rows[i + 1][0])).normalized())
	var cc := col
	var cols := []
	var run := [0.0]
	for i in m:
		if rows[i].size() > 4:
			cc = rows[i][4]
		cols.append(_c(cc, float(rows[i][2]) if rows[i].size() > 2 else 1.0))
		if i > 0:
			run.append(float(run[i - 1]) + Vector2(rows[i][0], rows[i][1]).distance_to(Vector2(rows[i - 1][0], rows[i - 1][1])))
	var cs: Array[Vector2] = []
	for j in n:
		cs.append(Vector2(cos(TAU * j / n), sin(TAU * j / n)))
	for i in m - 1:
		var lo := nr[i]
		var hi := nr[i]
		if i > 0 and nr[i - 1].dot(lo) > 0.76:
			lo = (nr[i - 1] + nr[i]).normalized()
		if i < m - 2 and nr[i + 1].dot(hi) > 0.76:
			hi = (nr[i + 1] + nr[i]).normalized()
		for j in n:
			var q := []
			for e: Array in [[i, j, lo], [i + 1, j, hi], [i + 1, j + 1, hi], [i, j + 1, lo]]:
				var d := cs[int(e[1]) % n]
				var row: Array = rows[e[0]]
				var o: Vector2 = e[2]
				q.append([Vector3(d.x * float(row[0]), float(row[1]), d.y * float(row[0]) * squash), Vector3(d.x * o.x, o.y, d.y * o.x / squash).normalized(), cols[e[0]],
						Vector2(TAU * float(row[0]) * float(e[1]) / n, run[e[0]]) if metres else Vector2(float(row[3]) if row.size() > 3 else 0.0, 0.0)])
			b.quad(xf, q[0], q[1], q[2], q[3], seed)


# A curve through [[radius, height], ...], `n` steps a stretch: the flare of a bell.
static func flare(pts: Array, n: int) -> Array:
	var out := []
	for p: Vector3 in bend(pts.map(func(q: Array) -> Vector3: return Vector3(q[0], q[1], 0.0)), n):
		out.append([p.x, p.y])
	return out


# ---------------------------------------------------------------- brass (180)

const SOLDER := Color(0.62, 0.47, 0.25)

# The sleeve where one tube goes into another: rt the tube, rf the sleeve, `long` along dir from `at`; the solder shows at both ends.
static func ferrule(k: Dictionary, at: Vector3, dir: Vector3, rt: float, rf: float, long: float, col := BRASS, n := 12, b := "horn|g_brass") -> void:
	var s := (rf - rt) * 0.9 + 0.0004
	ring(k, b, at - dir.normalized() * long * 0.5, dir, [[rt * 0.985, -s, 0.1, 0.75, SOLDER], [rf, s * 0.35, 0.9, 0.0, col], [rf, long - s * 0.35, 0.9, 0.0], [rt * 0.985, long + s, 0.1, 0.75, SOLDER]], n, col, 0.3)


# A tube: brass along pts, and its two ends' solder shade already in it. al: how bright.
static func tube(k: Dictionary, pts: Array, r, n := 12, col := BRASS, b := "horn|g_brass", ends := [0, 0]) -> void:
	SW._round(bag(k, b), Transform3D(), pts, r, n, col, {"ends": ends, "alpha": pts.map(func(_p) -> float: return 1.0), "seed": 0.1 + 0.8 * _h(pts.size(), (pts[0] as Vector3).x * 37.0)})


# A stay between two tubes: thicker in its middle, a round foot soldered on at each end.
static func stay(k: Dictionary, a: Vector3, b: Vector3, r: float, foot := 2.6, col := BRASS_D, n := 7) -> void:
	var l := a.distance_to(b)
	ring(k, "horn|g_brass", a, b - a, [[r * foot, -r * 1.6, 0.1, 0.6, SOLDER], [r * foot, r * 0.5, 0.6, 0.2, col], [r * 1.05, r * 1.5, 0.7, 0.4], [r, l * 0.32, 1.0, 0.0], [r * 1.7, l * 0.5, 1.0, 0.0],
			[r, l * 0.68, 1.0, 0.0], [r * 1.05, l - r * 1.5, 0.7, 0.4], [r * foot, l - r * 0.5, 0.6, 0.2], [r * foot, l + r * 1.6, 0.1, 0.6, SOLDER]], n, col, 0.4)


# A valve: its casing from a to b with a cap screwed on at each end, and the button on its stem (a part of its own: it is pressed).
static func valve(k: Dictionary, part: String, a: Vector3, b: Vector3, r: float) -> void:
	var dir := (b - a).normalized()
	var l := a.distance_to(b)
	ring(k, "horn|g_brass", a, dir, [[r, 0.0, 0.5, 0.6], [r, r * 0.3, 1.0, 0.0], [r, l * 0.45, 1.0, 0.2], [r * 1.09, l * 0.465, 1.0, 0.0], [r * 1.09, l * 0.5, 1.0, 0.0], [r, l * 0.515, 1.0, 0.2],
			[r, l - r * 0.3, 1.0, 0.0], [r, l, 0.5, 0.6]], 16, BRASS, 0.2)
	# the caps: a milled edge (a groove between two beads), the lower one with its little nipple and hole
	ring(k, "horn|g_brass", b, dir, [[r * 0.98, -r * 0.06, 0.6, 0.8, SILVER], [r * 1.12, 0.0, 1.0, 0.0], [r * 1.12, r * 0.18, 1.0, 0.0], [r * 1.05, r * 0.26, 0.8, 0.9], [r * 1.12, r * 0.34, 1.0, 0.0], [r * 1.12, r * 0.5, 1.0, 0.0],
			[r * 0.95, r * 0.64, 1.0, 0.0], [r * 0.3, r * 0.7, 1.0, 0.6]], 16, SILVER, 0.6)
	ring(k, "horn|g_brass", a, -dir, [[r * 0.98, -r * 0.06, 0.6, 0.8, SILVER], [r * 1.1, 0.0, 1.0, 0.0], [r * 1.1, r * 0.14, 1.0, 0.0], [r * 1.03, r * 0.21, 0.8, 0.9], [r * 1.1, r * 0.28, 1.0, 0.0], [r * 1.06, r * 0.4, 1.0, 0.0], [r * 0.4, r * 0.46, 1.0, 0.1],
			[r * 0.36, r * 0.6, 1.0, 0.0], [r * 0.16, r * 0.6, 0.8, 1.0], [0.0, r * 0.59, 0.8, 1.0]], 16, SILVER, 0.7)
	var top := b + dir * r * 0.55
	ring(k, part + "|g_brass", top, dir, [[r * 0.25, 0.0, 1.0, 0.5], [r * 0.25, r * 1.55, 1.0, 0.2], [r * 0.8, r * 1.8, 1.0, 0.0], [r * 0.83, r * 2.12, 1.0, 0.0], [r * 0.7, r * 2.2, 1.0, 0.2], [r * 0.68, r * 2.14, 1.0, 0.6]], 14, SILVER, 0.8)
	ring(k, part + "|x_plastic", top, dir, [[r * 0.69, r * 2.1, 0.4], [r * 0.6, r * 2.23, 0.4], [0.0, r * 2.3, 0.4]], 14, Color(0.93, 0.92, 0.88))   # (mother of pearl)
	_hinge(k, part, b + dir * r * 2.4)


static func mouthpiece(k: Dictionary, at: Vector3, dir: Vector3, r: float) -> void:
	ring(k, "horn|g_brass", at, dir, [[r * 0.4, 0.0, 1.0, 0.4], [r * 0.44, r * 2.6, 1.0, 0.0], [r * 0.42, r * 3.3, 1.0, 0.1], [r * 0.53, r * 3.55, 1.0, 0.0], [r * 0.45, r * 3.8, 1.0, 0.3], [r * 0.56, r * 4.2, 1.0, 0.0], [r * 0.78, r * 4.75, 1.0, 0.0],
			[r * 0.91, r * 5.6, 1.0, 0.0], [r * 0.99, r * 5.95, 1.0, 0.0], [r * 1.04, r * 6.2, 1.0, 0.0], [r * 1.03, r * 6.42, 1.0, 0.0], [r * 0.95, r * 6.58, 1.0, 0.0], [r * 0.84, r * 6.58, 1.0, 0.0], [r * 0.76, r * 6.4, 1.0, 0.1], [r * 0.66, r * 5.9, 1.0, 0.25], [r * 0.4, r * 5.4, 1.0, 0.5],
			[r * 0.17, r * 5.2, 1.0, 0.8], [0.0, r * 4.9, 0.8, 1.0]], 18, SILVER, 0.5)


# A ring of round wire, its middle at c, its hole along `hole`.
static func hoop(k: Dictionary, c: Vector3, hole: Vector3, r: float, wire: float, col := BRASS_D, n := 14, b := "horn|g_brass") -> void:
	var xf := SW._axis(c, hole)
	SW._round(bag(k, b), Transform3D(), SW._arc3(c, xf.basis.x, xf.basis.z, r, 0.0, TAU, n).slice(0, n), wire, 6, col, {"closed": true, "side": hole.normalized(), "alpha": range(n).map(func(_i) -> float: return 1.0)})


# A water key: a little lever rocking on a saddle on the tube at `at` (radius rt, its way out `out`), its cork cup on the hole.
static func water_key(k: Dictionary, at: Vector3, along: Vector3, out: Vector3, rt: float, s: float) -> void:
	var a := along.normalized()
	var o := (out - a * out.dot(a)).normalized()
	var p := func(x: float, y: float) -> Vector3: return at + a * x * s + o * (rt + y * s)
	ring(k, "horn|g_brass", p.call(0.0, -0.4), o, [[1.05 * s, 0.0, 0.2, 0.8, SOLDER], [0.8 * s, 0.55 * s, 0.7, 0.3, SILVER], [0.95 * s, 0.75 * s, 1.0, 0.0], [0.95 * s, 1.25 * s, 1.0, 0.0], [0.6 * s, 1.45 * s, 1.0, 0.0], [0.0, 1.5 * s, 1.0, 0.0]], 10, SILVER)
	tube(k, [p.call(-0.2, 1.1), p.call(1.6, 1.35), p.call(3.0, 1.5), p.call(4.6, 1.2), p.call(5.8, 1.35), p.call(6.6, 1.7)], [0.42 * s, 0.4 * s, 0.42 * s, 0.4 * s, 0.55 * s, 0.4 * s], 6, SILVER, "horn|g_brass", [2, 2])
	var sd := a.cross(o)
	for sx: float in [-1.0, 1.0]:
		SW._forge(bag(k, "horn|g_brass"), Transform3D(), [p.call(3.0, -0.3) + sd * sx * 0.7 * s, p.call(3.0, 1.9) + sd * sx * 0.62 * s], [Vector2(0.55, 0.16) * s, Vector2(0.4, 0.14) * s], 0.05 * s, SILVER, {"side": a, "al": 1.0})
	SW._round(bag(k, "horn|g_brass"), Transform3D(), [p.call(3.0, 1.5) - sd * 1.0 * s, p.call(3.0, 1.5) + sd * 1.0 * s], 0.24 * s, 6, SILVER, {"ends": [2, 2], "alpha": [1.0, 1.0]})


# A trumpet, its bell toward +x, its valves standing up (y).
static func trumpet(k: Dictionary) -> void:
	var T := 0.0078
	# the bell: a long flare, two fine lines cut round it, its rim rolled over a wire; dark down its throat
	var out := flare([[T, 0.0], [0.0083, 0.1], [0.0092, 0.2], [0.0106, 0.27], [0.0138, 0.33], [0.0192, 0.374], [0.0272, 0.41], [0.0372, 0.434], [0.0492, 0.4505], [0.059, 0.4586]], 2)
	out = out.slice(0, 1) + out.slice(4)   # (the straight part needs no more)
	var rows := []
	for i in out.size():
		rows.append([out[i][0], out[i][1], 1.0, 0.0])
	var cut := []
	for p: Array in rows:
		cut.append(p)
	for at: float in [0.4405, 0.4436]:
		for i in range(cut.size() - 1):
			if cut[i][1] < at and cut[i + 1][1] >= at:
				var f := inverse_lerp(cut[i][1], cut[i + 1][1], at)
				var r0 := lerpf(cut[i][0], cut[i + 1][0], f)
				for e: Array in [[0.0005, 0.0], [0.0, 0.85], [-0.0005, 0.0]]:
					cut.insert(i + 1, [r0 - float(e[0]) * 0.7, at - float(e[0]) * -1.0, 1.0, e[1]])
				break
	cut.sort_custom(func(a, b) -> bool: return a[1] < b[1])
	for i in 6:   # (the rolled rim)
		var a := -PI * 0.5 + PI * 1.15 * i / 5.0
		cut.append([0.0622 + cos(a) * 0.0018, 0.4602 + sin(a) * 0.0018, 1.0, 0.25 if i == 0 else 0.0])
	for i in range(out.size() - 1, 4, -1):
		cut.append([float(out[i][0]) - 0.0007, float(out[i][1]) + 0.0004, 1.0, smoothstep(0.42, 0.3, float(out[i][1])) * 0.9])
	cut.append([0.0, 0.29, 0.6, 1.0])
	ring(k, "horn|g_brass", Vector3(-0.16, 0.045, 0), X, cut, 36, BRASS, 0.13)
	# the back bow and the tube to the first valve
	var bow: Array = SW._arc3(Vector3(-0.16, 0, 0), Y, -X, 0.045, 0.0, PI, 12)
	bow.append_array([Vector3(-0.12, -0.045, 0.003), Vector3(-0.062, -0.045, 0.0085)])
	tube(k, bow, T, 10)
	ferrule(k, Vector3(-0.151, 0.045, 0), X, T, 0.0096, 0.013)
	ferrule(k, Vector3(-0.151, -0.045, 0.0003), X, T, 0.0096, 0.013)
	ferrule(k, Vector3(-0.076, -0.045, 0.0072), Vector3(1, 0, 0.09), T, 0.0092, 0.006)
	ferrule(k, Vector3(0.02, 0.045, 0), X, 0.0088, 0.0104, 0.006)
	# the leadpipe, and the tuning slide pushed into its two sleeves
	tube(k, [Vector3(-0.2, 0.045, 0.03), Vector3(0.07, 0.045, 0.03)], 0.0062, 10)
	tube(k, [Vector3(0.06, 0.045, 0.03), Vector3(0.126, 0.045, 0.03)], 0.0076, 10)
	tube(k, [Vector3(0.126, -0.045, 0.03), Vector3(0.062, -0.045, 0.03), Vector3(0.03, -0.045, 0.021)], 0.0076, 10)
	var slide := [Vector3(0.12, 0.045, 0.03)]
	slide.append_array(SW._arc3(Vector3(0.142, 0, 0.03), Y, X, 0.045, 0.0, PI, 12))
	slide.append(Vector3(0.12, -0.045, 0.03))
	tube(k, slide, 0.0063, 10, SILVER)
	for y: float in [0.045, -0.045]:
		ferrule(k, Vector3(0.124, y, 0.03), X, 0.0068, 0.009, 0.008)
		ferrule(k, Vector3(0.147, y, 0.03), X, 0.0063, 0.0077, 0.006)
	ferrule(k, Vector3(0.063, 0.045, 0.03), X, 0.0068, 0.0088, 0.006)
	stay(k, Vector3(0.147, 0.0395, 0.03), Vector3(0.147, -0.0395, 0.03), 0.0021)
	water_key(k, Vector3(0.1825, -0.0195, 0.03), Vector3(-0.42, -0.9, 0), Vector3(0.9, -0.42, 0), 0.006, 0.0027)
	# the receiver, and the mouthpiece in it
	ring(k, "horn|g_brass", Vector3(-0.238, 0.045, 0.03), X, [[0.0062, 0.0, 1.0, 0.8, SILVER], [0.0088, 0.0004, 1.0, 0.0], [0.0092, 0.002, 1.0, 0.0], [0.0092, 0.006, 1.0, 0.0], [0.008, 0.0075, 1.0, 0.4], [0.0078, 0.04, 1.0, 0.0], [0.0086, 0.042, 1.0, 0.0], [0.0086, 0.046, 1.0, 0.0], [0.0061, 0.0485, 0.2, 0.7, SOLDER]], 16, SILVER, 0.4)
	mouthpiece(k, Vector3(-0.225, 0.045, 0.03), -X, 0.0135)
	for i in 3:
		var x := -0.06 + 0.04 * i
		valve(k, "valve%d" % (i + 1), Vector3(x, -0.075, 0.016), Vector3(x, 0.062, 0.016), 0.0108)
	for x: float in [-0.04, 0.0]:   # (the tubes and stays from one casing to the next)
		for y: float in [0.03, -0.02]:
			ferrule(k, Vector3(x, y, 0.016), X, 0.0042, 0.0056, 0.008, BRASS, 10)
			tube(k, [Vector3(x - 0.011, y, 0.016), Vector3(x + 0.011, y, 0.016)], 0.0044, 8)
		stay(k, Vector3(x - 0.0095, -0.058, 0.016), Vector3(x + 0.0095, -0.058, 0.016), 0.0016, 2.0)
	# the valves' own slides: sleeves, and the bows that pull out of them
	_slide(k, Vector3(-0.069, 0, 0.004), Vector3(-0.115, 0, 0.004), Y, 0.012, 0.005, 0.016)
	_slide(k, Vector3(0.029, -0.017, 0.006), Vector3(0.1, -0.017, 0.006), Y, 0.013, 0.005, 0.024)
	_slide(k, Vector3(-0.02, -0.002, 0.008), Vector3(-0.02, -0.002, -0.014), Y, 0.01, 0.0048, 0.008)
	ring(k, "horn|g_brass", Vector3(-0.02, -0.002, -0.0275), -Z, [[0.0024, 0.0, 0.3, 0.6], [0.0018, 0.002, 1.0, 0.2, SILVER], [0.004, 0.0034, 1.0, 0.0], [0.0044, 0.0048, 1.0, 0.0], [0.003, 0.0062, 1.0, 0.0], [0.0, 0.0066, 1.0, 0.0]], 12, SILVER)
	hoop(k, Vector3(0.064, 0.0112, 0.006), Z, 0.0102, 0.0014, SILVER, 18)          # (the ring for the third finger)
	ferrule(k, Vector3(0.064, -0.0035, 0.006), X, 0.0058, 0.0068, 0.007, SILVER, 12)
	for sx: float in [-1.0, 1.0]:                                                    # (the thumb's saddle on the first slide)
		tube(k, [Vector3(-0.088 + sx * 0.0015, 0.0165, 0.004), Vector3(-0.088 + sx * 0.007, 0.0205, 0.004), Vector3(-0.088 + sx * 0.0095, 0.028, 0.004)], [0.0016, 0.0016, 0.002], 6, SILVER, "horn|g_brass", [0, 2])
	# the stays, and the little finger's hook
	stay(k, Vector3(-0.118, 0.045, 0.0065), Vector3(-0.118, 0.045, 0.0245), 0.0021)
	stay(k, Vector3(0.09, 0.045, 0.0085), Vector3(0.09, 0.045, 0.0235), 0.0021)
	stay(k, Vector3(-0.139, 0.0385, 0.0003), Vector3(-0.139, -0.0385, 0.0008), 0.0021)
	tube(k, [Vector3(0.027, 0.0505, 0.03), Vector3(0.028, 0.06, 0.03), Vector3(0.035, 0.0695, 0.03), Vector3(0.045, 0.0705, 0.03), Vector3(0.0505, 0.063, 0.03)], [0.0026, 0.002, 0.0019, 0.0019, 0.0024], 7, SILVER, "horn|g_brass", [0, 2])
	ferrule(k, Vector3(0.027, 0.045, 0.03), X, 0.0062, 0.0072, 0.012, SILVER, 12)
	_hinge(k, "horn", Vector3(0.0, 0.0, 0.015))
	k["@notes"] = Vector3(0.3, 0.045, 0.0)


# A valve's slide: two sleeves from `from` toward `to`, half `gap` to either side along `apart`, and a bright bow pulled a little way
# out of them that turns back at `to`. r the sleeves' radius, `show` how much of the inner tube you see.
static func _slide(k: Dictionary, from: Vector3, to: Vector3, apart: Vector3, gap: float, r: float, show: float, n := 8) -> void:
	var d := (to - from).normalized()
	var mouth := to - d * show
	var ri := r * 0.86
	var pts := [mouth - d * r + apart * gap]
	pts.append_array(SW._arc3(to, apart, d, gap, 0.0, PI, 7))
	pts.append(mouth - d * r - apart * gap)
	tube(k, pts, ri, n, SILVER)
	for s: float in [1.0, -1.0]:
		tube(k, [from + apart * gap * s, mouth + apart * gap * s], r, n)
		ferrule(k, mouth + apart * gap * s, d, r, r * 1.24, r * 0.9, BRASS, n)


# A tuba standing on its bottom bow, bell up: the big oval of its body in the xy plane, the valves in front.
static func tuba(k: Dictionary) -> void:
	var br := "horn|g_brass"
	# the bell, up out of the body
	var out := flare([[0.0695, 0.0], [0.0735, 0.12], [0.084, 0.2], [0.103, 0.268], [0.137, 0.328], [0.172, 0.3625], [0.194, 0.3775]], 2)
	var rows := []
	for p: Array in out:
		rows.append([p[0], p[1], 1.0, 0.0])
	for at: float in [0.341, 0.3465]:
		for i in range(rows.size() - 1):
			if rows[i][1] < at and rows[i + 1][1] >= at:
				var r0 := lerpf(rows[i][0], rows[i + 1][0], inverse_lerp(rows[i][1], rows[i + 1][1], at))
				for e: Array in [[0.0009, 0.0], [0.0, 0.85], [-0.0009, 0.0]]:
					rows.insert(i + 1, [r0 + float(e[0]) * 0.9, at + float(e[0]), 1.0, e[1]])
				break
	rows.sort_custom(func(a, b) -> bool: return a[1] < b[1])
	for i in 7:
		var a := -PI * 0.6 + PI * 1.2 * i / 6.0
		rows.append([0.1993 + cos(a) * 0.0041, 0.3801 + sin(a) * 0.0041, 1.0, 0.3 if i == 0 else 0.0])
	for i in range(out.size() - 1, 2, -1):
		rows.append([float(out[i][0]) - 0.0016, float(out[i][1]) + 0.001, 1.0, smoothstep(0.31, 0.16, float(out[i][1])) * 0.9])
	rows.append([0.0, 0.13, 0.6, 1.0])
	ring(k, br, Vector3(0.11, 0.62, 0), Y, rows, 38, BRASS, 0.13)
	# the body: down, round the bottom bow, up the other side and over
	var pts := [Vector3(0.11, 0.64, 0), Vector3(0.11, 0.45, 0), Vector3(0.11, 0.26, 0)]
	var rr := [0.0695, 0.0665, 0.0625]
	var low: Array = SW._arc3(Vector3(-0.04, 0.26, 0), X, Y, 0.15, 0.0, -PI, 16)
	for i in range(1, low.size()):
		pts.append(low[i])
		rr.append(lerpf(0.0625, 0.049, float(i) / (low.size() - 1)))
	pts.append_array([Vector3(-0.19, 0.42, 0), Vector3(-0.19, 0.6, 0)])
	rr.append_array([0.0455, 0.04])
	var high: Array = SW._arc3(Vector3(-0.11, 0.6, 0), X, Y, 0.08, PI, 0.0, 11)
	for i in range(1, high.size()):
		pts.append(high[i])
		rr.append(lerpf(0.04, 0.03, float(i) / (high.size() - 1)))
	pts.append_array([Vector3(-0.0305, 0.54, 0.004), Vector3(-0.032, 0.47, 0.03)])
	rr.append_array([0.0275, 0.0235])
	tube(k, pts, rr, 20)
	# the guard over the bottom bow: a plate of nickel silver with a bead along its edge
	var guard := []
	var gr := []
	for i in range(3, 14):
		guard.append(low[i])
		gr.append(lerpf(0.0625, 0.049, i / 16.0) + 0.0021)
	tube(k, guard, gr, 20, SILVER)
	for i: int in [0, 10]:
		var t: Vector3 = (guard[mini(i + 1, 10)] as Vector3) - guard[maxi(i - 1, 0)]
		ferrule(k, guard[i], t, float(gr[i]) - 0.0018, float(gr[i]) + 0.0022, 0.009, SILVER, 20)
	ferrule(k, Vector3(0.11, 0.625, 0), Y, 0.0696, 0.0738, 0.024, BRASS, 24)
	ferrule(k, Vector3(0.11, 0.295, 0), Y, 0.0631, 0.0668, 0.022, BRASS, 20)
	ferrule(k, Vector3(-0.19, 0.29, 0), Y, 0.0484, 0.0518, 0.02, BRASS, 18)
	ferrule(k, Vector3(-0.19, 0.59, 0), Y, 0.0403, 0.0436, 0.018, BRASS, 18)
	ferrule(k, Vector3(-0.03, 0.59, 0), Y, 0.0298, 0.0328, 0.016, BRASS, 16)
	# the inner coil, in front of the body
	var coil := []
	for q in P.round_rect(0.17, 0.3, 0.055, 5):
		coil.append(Vector3(-0.04 + q.x, 0.41 + q.y, 0.072))
	SW._round(bag(k, br), Transform3D(), coil, 0.017, 12, BRASS, {"closed": true, "side": Z, "alpha": coil.map(func(_p) -> float: return 1.0), "seed": 0.63})
	for e: Array in [[Vector3(-0.125, 0.5, 0.072), Y], [Vector3(-0.125, 0.325, 0.072), Y], [Vector3(0.045, 0.5, 0.072), Y], [Vector3(0.045, 0.325, 0.072), Y]]:
		ferrule(k, e[0], e[1], 0.017, 0.0194, 0.012, BRASS, 12)
	for i in 3:
		var x := -0.085 + 0.045 * i
		valve(k, "valve%d" % (i + 1), Vector3(x, 0.33, 0.112), Vector3(x, 0.53, 0.112), 0.0185)
		var yb := 0.2 + 0.035 * i
		_slide(k, Vector3(x, 0.342, 0.112), Vector3(x, yb, 0.112), X, 0.011, 0.0075, 0.03, 10)
		ring(k, br, Vector3(x, yb - 0.0165, 0.112), -Y, [[0.0042, 0.0, 0.3, 0.6], [0.0028, 0.003, 1.0, 0.2, SILVER], [0.0062, 0.0052, 1.0, 0.0], [0.007, 0.0075, 1.0, 0.0], [0.005, 0.0098, 1.0, 0.0], [0.0, 0.0105, 1.0, 0.0]], 12, SILVER)
		if i < 2:
			for y: float in [0.47, 0.36]:
				ferrule(k, Vector3(x + 0.0225, y, 0.112), X, 0.0085, 0.0104, 0.008, BRASS, 12)
	tube(k, bend([Vector3(-0.118, 0.43, 0.105), Vector3(0.02, 0.43, 0.105), Vector3(0.05, 0.43, 0.092), Vector3(0.075, 0.43, 0.045)], 3).slice(2), 0.012, 10)
	ferrule(k, Vector3(0.0285, 0.43, 0.1035), Vector3(1, 0, -0.12), 0.012, 0.0142, 0.009, BRASS, 14)
	# the leadpipe, round the side to the mouthpiece
	var lead := bend([Vector3(-0.108, 0.43, 0.105), Vector3(-0.15, 0.48, 0.115), Vector3(-0.2, 0.6, 0.105), Vector3(-0.235, 0.72, 0.085), Vector3(-0.245, 0.8, 0.06)], 3)
	var lr := []
	for i in lead.size():
		lr.append(lerpf(0.0115, 0.008, sqrt(float(i) / (lead.size() - 1))))
	tube(k, lead, lr, 10)
	var up := Vector3(-0.01, 0.08, -0.025)
	ferrule(k, Vector3(-0.112, 0.4335, 0.105), Vector3(-0.042, 0.05, 0.01), 0.0114, 0.0138, 0.008, BRASS, 14)
	ferrule(k, Vector3(-0.2, 0.6, 0.105), lead[7] - lead[5], 0.0093, 0.0113, 0.016, SILVER, 14)
	ring(k, br, Vector3(-0.245, 0.8, 0.06) - up.normalized() * 0.03, up, [[0.0081, 0.0, 0.2, 0.7, SOLDER], [0.0105, 0.002, 1.0, 0.0, SILVER], [0.0105, 0.03, 1.0, 0.0], [0.0125, 0.032, 1.0, 0.0], [0.0125, 0.038, 1.0, 0.0], [0.0085, 0.04, 1.0, 0.7]], 16, SILVER, 0.4)
	mouthpiece(k, Vector3(-0.245, 0.8, 0.06), up, 0.02)
	# stays: across the body, body to coil, coil to valves, leadpipe to body
	for y: float in [0.34, 0.56]:
		stay(k, Vector3(-0.146, y, 0), Vector3(0.046, y, 0), 0.0055, 2.4)
	stay(k, Vector3(-0.129, 0.38, 0.058), Vector3(-0.16, 0.38, 0.034), 0.004, 2.4)
	stay(k, Vector3(0.05, 0.38, 0.058), Vector3(0.07, 0.38, 0.045), 0.004, 2.4)
	stay(k, Vector3(-0.2, 0.6, 0.0965), Vector3(-0.193, 0.6, 0.038), 0.0036, 2.6)
	stay(k, Vector3(-0.236, 0.725, 0.076), Vector3(-0.158, 0.655, 0.03), 0.0032, 2.6)
	for x: float in [-0.085, 0.005]:
		stay(k, Vector3(x, 0.515, 0.0945), Vector3(x * 0.9 - 0.004, 0.553, 0.085), 0.003, 2.2)
	hoop(k, Vector3(0.0385, 0.5, 0.112), Z, 0.0145, 0.0024, SILVER, 18)               # (the thumb's ring)
	# a water key on the bottom bow, and at the back the two rings for a strap
	water_key(k, Vector3(-0.115, 0.13, 0.0), Vector3(-0.6, 0.35, 0.0), Vector3(0, 0, 1), 0.0545, 0.0056)
	for e: Array in [[Vector3(0.11, 0.5, -0.0685)], [Vector3(-0.19, 0.4, -0.0475)]]:
		ring(k, br, (e[0] as Vector3) + Z * 0.006, -Z, [[0.0165, 0.0, 0.1, 0.7, SOLDER], [0.016, 0.006, 0.8, 0.2, BRASS], [0.0085, 0.0085, 1.0, 0.0], [0.0062, 0.0125, 1.0, 0.0], [0.0, 0.0135, 1.0, 0.0]], 14, BRASS)
		hoop(k, (e[0] as Vector3) + Vector3(0, -0.0105, -0.0095), Vector3(0.0, 0.42, 1.0), 0.0135, 0.0021, SILVER, 16)
	_hinge(k, "horn", Vector3(-0.04, 0.05, 0.0))
	k["@notes"] = Vector3(0.11, 1.02, 0.0)


# ---------------------------------------------------------------- strings (179)

const VARNISH := Color(0.66, 0.27, 0.1)     # a fiddle's red-brown
const BASSWOOD := Color(0.56, 0.27, 0.115)
const SPRUCE_C := Color(0.87, 0.65, 0.36)
const MAHOG := Color(0.45, 0.2, 0.1)
const ROSE := Color(0.3, 0.135, 0.09)
const CREAM := Color(0.93, 0.88, 0.74)
const IRON := Color(0.14, 0.14, 0.15)

# Half a fiddle's outline, up its right side from the bottom to the neck (metres at 60 cm long): the lower bout, the pointed corner,
# the waist, the upper corner, the upper bout. [start, first pull, second pull, end, steps]
const FIDDLE := [[Vector2(0, 0), Vector2(0.062, 0), Vector2(0.1157, 0.03), Vector2(0.1157, 0.082), 7], [Vector2(0.1157, 0.082), Vector2(0.1157, 0.108), Vector2(0.1055, 0.121), Vector2(0.0985, 0.1305), 4],
		[Vector2(0.0985, 0.1305), Vector2(0.0955, 0.1345), Vector2(0.097, 0.1415), Vector2(0.1025, 0.1472), 3], [Vector2(0.1025, 0.1472), Vector2(0.1016, 0.149), Vector2(0.1007, 0.151), Vector2(0.0998, 0.1528), 1],
		[Vector2(0.0998, 0.1528), Vector2(0.082, 0.1505), Vector2(0.0665, 0.165), Vector2(0.0665, 0.188), 5], [Vector2(0.0665, 0.188), Vector2(0.0665, 0.207), Vector2(0.072, 0.2215), Vector2(0.0855, 0.2235), 4],
		[Vector2(0.0855, 0.2235), Vector2(0.0864, 0.2252), Vector2(0.0873, 0.227), Vector2(0.088, 0.2288), 1], [Vector2(0.088, 0.2288), Vector2(0.083, 0.2335), Vector2(0.0812, 0.2395), Vector2(0.083, 0.2455), 3],
		[Vector2(0.083, 0.2455), Vector2(0.0865, 0.257), Vector2(0.0935, 0.267), Vector2(0.0935, 0.29), 4], [Vector2(0.0935, 0.29), Vector2(0.0935, 0.327), Vector2(0.056, 0.349), Vector2(0.018, 0.355), 6]]


static func _fiddle_outline(s: float, sloped: bool) -> Array:
	var right := []
	for e: Array in FIDDLE:
		var q := e.duplicate()
		if sloped and is_equal_approx((q[3] as Vector2).y, 0.355):   # (a bass's shoulders fall away)
			q = [Vector2(0.0925, 0.272), Vector2(0.0925, 0.302), Vector2(0.05, 0.306), Vector2(0.018, 0.355), 9]
		elif sloped and is_equal_approx((q[3] as Vector2).y, 0.29):
			q = [Vector2(0.083, 0.2455), Vector2(0.0862, 0.2535), Vector2(0.0925, 0.26), Vector2(0.0925, 0.272), 4]
		var n := int(q[4]) if int(q[4]) == 1 else int(ceilf(float(q[4]) * 1.5))
		for i in n:
			right.append((q[0] as Vector2).bezier_interpolate(q[1], q[2], q[3], float(i) / n) * s)
	right.append(Vector2(0.018, 0.355) * s)
	var out := right.duplicate()
	for i in range(right.size() - 1, 0, -1):
		out.append(Vector2(-(right[i] as Vector2).x, (right[i] as Vector2).y))
	return out


# An outline drawn in by d everywhere (its corners stay corners).
static func _drawn_in(pts: Array, d: float) -> Array:
	var m := pts.size()
	var out := []
	for i in m:
		var a: Vector2 = ((pts[i] as Vector2) - pts[(i - 1 + m) % m]).normalized()
		var b: Vector2 = ((pts[(i + 1) % m] as Vector2) - pts[i]).normalized()
		var n := (Vector2(a.y, -a.x) + Vector2(b.y, -b.x))
		n = n / maxf(1.0 + a.dot(b), 0.5)
		out.append((pts[i] as Vector2) - n * d)   # (outlines run anticlockwise: their right side is out)
	return out


# How far a fiddle's plate swells at (x, y): nothing at the edge, all of it down the middle.
static func _swell(p: Vector2, s: float) -> float:
	var y := p.y / (0.355 * s)
	var w := lerpf(0.1157, 0.0935, smoothstep(0.35, 0.75, y)) * pow(sin(PI * clampf(y, 0.0, 1.0)), 0.4) * (1.0 - 0.36 * exp(-pow((y - 0.53) / 0.12, 2.0))) * s
	var q := clampf(absf(p.x) / maxf(w, 0.001), 0.0, 1.0)
	return pow(0.5 + 0.5 * cos(PI * q), 0.8) * pow(sin(PI * clampf(y, 0.0, 1.0)), 0.55)


# One plate of a body, `way` 1 its front, -1 its back: pts its outline, z where it lies, th how thick its edge, high(p) how far it
# swells there. Its grain runs up it, two halves joined down the middle; the edge is rubbed.
static func _plate(k: Dictionary, bucket: String, pts: Array, z: float, th: float, way: float, high: Callable, mid: Vector2, col: Color, kind: float, seed: float, rings: Array, hole := 0.0) -> void:
	var m := pts.size()
	var r := th * 0.5
	var edge := SW._outline(pts)
	var slope := func(p: Vector2) -> Vector3:   # (which way the swelling faces)
		var e := 0.002
		return Vector3(-(float(high.call(p + Vector2(e, 0))) - float(high.call(p - Vector2(e, 0)))) / (2.0 * e), -(float(high.call(p + Vector2(0, e))) - float(high.call(p - Vector2(0, e)))) / (2.0 * e), way).normalized()
	var rows := []   # (each a ring of [place, normal, colour, uv])
	for e: Array in [[th, -th, 0.6, 0.0, -1.0], [0.0, -th, 0.4, 0.0, -1.0], [0.0, -th, 0.4, 1.0, 0.0], [0.0, -r, 0.0, 1.0, 0.25], [r * 0.35, -r * 0.35, 0.0, 0.8, 0.7], [r, 0.0, 0.35, 0.2, 1.0]]:   # (the edge, eased over)
		var line := []
		var ring_ := _drawn_in(pts, float(e[0]))
		for i in m:
			var p: Vector2 = ring_[i]
			var o := _out(pts, i)
			line.append([Vector3(p.x, p.y, z + way * float(e[1])), (Vector3(o.x, o.y, 0.0) * float(e[3]) + Vector3(0, 0, way * float(e[4]))).normalized(), _c(col, e[2]), Vector2(p.y, p.x)])
		rows.append(line)
	var inner := _drawn_in(pts, th * 1.6)
	var climb := []   # (each point's height, never lower than the one before it up its side)
	climb.resize(m)
	for side: Array in [[range(0, m / 2 + 1)], [[0] + range(m - 1, m / 2, -1)]]:
		var top := -1.0
		for i: int in side[0]:
			top = maxf(top, (inner[i] as Vector2).y)
			climb[i] = top
	for t: float in rings:
		var line := []
		for i in m:
			var p: Vector2 = inner[i]
			var q := p.lerp(mid + (p - mid).normalized() * hole, t) if hole > 0.0 else Vector2(p.x * (1.0 - t), lerpf(p.y, climb[i], minf(t * 5.0, 1.0)))
			line.append([Vector3(q.x, q.y, z + way * float(high.call(q))), slope.call(q), _c(col, 1.0), Vector2(q.y, q.x)])
		rows.append(line)
	var b := bag(k, bucket)
	for i in rows.size() - 1:
		if i == 1:
			continue   # (a sharp corner: the same ring twice)
		for j in m:
			var n := (j + 1) % m
			b.quad(Transform3D(), rows[i][j], rows[i + 1][j], rows[i + 1][n], rows[i][n], seed + kind)


# Which way an outline faces at its point i.
static func _out(pts: Array, i: int) -> Vector2:
	var m := pts.size()
	var a: Vector2 = ((pts[i] as Vector2) - pts[(i - 1 + m) % m]).normalized()
	var b: Vector2 = ((pts[(i + 1) % m] as Vector2) - pts[i]).normalized()
	return (Vector2(a.y, -a.x) + Vector2(b.y, -b.x)).normalized()


# An outline walked again in n steps, closer together where it bends.
static func _even(pts: Array, n: int) -> Array:
	var run := [0.0]
	for i in range(1, pts.size()):
		var l := (pts[i] as Vector2).distance_to(pts[i - 1])
		var bend_ := 0.0
		if i < pts.size() - 1:
			bend_ = absf(((pts[i] as Vector2) - pts[i - 1]).angle_to((pts[i + 1] as Vector2) - pts[i]))
		run.append(float(run[i - 1]) + l + bend_ * 0.09)
	var out := []
	var at := 0
	for i in n + 1:
		var want: float = float(run[-1]) * i / n
		while at < pts.size() - 2 and float(run[at + 1]) < want:
			at += 1
		out.append((pts[at] as Vector2).lerp(pts[at + 1], clampf((want - float(run[at])) / maxf(float(run[at + 1]) - float(run[at]), 1e-9), 0.0, 1.0)))
	return out


# The ribs round a body, from z0 to z1.
static func _ribs(k: Dictionary, bucket: String, pts: Array, z0: float, z1: float, col: Color, kind: float, seed: float) -> void:
	var m := pts.size()
	var b := bag(k, bucket)
	var ring := SW._outline(pts)
	var run := 0.0
	for i in ring.size():
		var a: Array = ring[i]
		var d: Array = ring[(i + 1) % ring.size()]
		var l := (a[0] as Vector2).distance_to(d[0])
		if l < 1e-6:
			continue
		var q := []
		for e: Array in [[a, z0, run], [a, z1, run], [d, z1, run + l], [d, z0, run + l]]:
			var o: Vector2 = e[0][1]
			q.append([Vector3(e[0][0].x, e[0][0].y, e[1]), Vector3(o.x, o.y, 0.0), _c(col, 1.0), Vector2(e[2], e[1])])
		b.quad(Transform3D(), q[0], q[1], q[2], q[3], seed + kind)
		run += l


# A line let into a plate all round, `d` in from its edge and w wide, lying on high().
static func _purfle(k: Dictionary, bucket: String, pts: Array, d: float, w: float, z: float, way: float, high: Callable, col: Color, kind := 0.0) -> void:
	var a := _drawn_in(pts, d)
	var c := _drawn_in(pts, d + w)
	var b := bag(k, bucket)
	var m := pts.size()
	for i in m:
		var q := []
		for p: Vector2 in [a[i], c[i], c[(i + 1) % m], a[(i + 1) % m]]:
			q.append([Vector3(p.x, p.y, z + way * float(high.call(p))), Vector3(0, 0, way), _c(col, 0.9), Vector2(p.y, p.x)])
		b.quad(Transform3D(), q[0], q[1], q[2], q[3], 0.3 + kind)


# A long piece with a rounded section: sts [[middle, half width, half thickness], ...] (tool_shapes.gd's _loft).
static func loft(k: Dictionary, bucket: String, sts: Array, col: Color, add := 0.0, pw := 1.0, steps := 2, n := 12, side := Vector3.RIGHT, dirt := -1.0) -> void:
	fk(k, bucket, Transform3D(), func(st: SurfaceTool) -> void: FH.TS._loft(st, sts, side, col, pw, steps, n), dirt, add)


# A fiddle (s = 1: 60 cm) or, much bigger and deeper, a double bass. Standing: its back at z = 0, its front facing +z, the
# bottom of its body at y = 0.
static func viol(k: Dictionary, s: float, bass: bool, col: Color) -> void:
	var W := "body|g_wood"
	var M := "body|g_brass"
	var L := 0.355 * s
	var depth := (0.058 if bass else 0.034) * s
	var arch := 0.011 * s
	var top := depth + arch
	var yn := L + 0.13 * s   # the nut
	var th := 0.0042 * s
	var pts := _fiddle_outline(s, bass)
	var high := func(p: Vector2) -> float: return arch * _swell(p, s)
	var low := func(p: Vector2) -> float: return arch * 0.6 * _swell(p, s)
	var rings := [0.0, 0.1, 0.24, 0.42, 0.62, 0.82, 1.0]
	var mid := Vector2(0, L * 0.5)
	_plate(k, W, pts, depth, th, 1.0, high, mid, col.lerp(Color(0.86, 0.5, 0.18), 0.22), SPRUCE + JOINED, 0.21, rings)
	_plate(k, W, pts, 0.0, th, -1.0, low, mid, col.lerp(Color(0.8, 0.42, 0.14), 0.12), FLAMED + JOINED, 0.37, rings)
	_ribs(k, W, _drawn_in(pts, 0.0028 * s), th * 0.9, depth - th * 0.9, col.darkened(0.12), FLAMED, 0.55)
	for e: Array in [[depth, 1.0, high], [0.0, -1.0, low]]:
		_purfle(k, W, pts, 0.0052 * s, 0.0011 * s, float(e[0]) + float(e[1]) * 0.0004 * s, e[1], e[2], EBONY)
	# the f-holes: cut slots with a round eye at each end and a nick in the middle
	var ink := bag(k, W)
	for sx: float in [-1.0, 1.0]:
		var line := []
		for i in 13:
			var u := i / 12.0
			var c := Vector2(sx * (0.0405 + 0.0165 * (0.5 + 0.5 * cos(PI * smoothstep(0.0, 1.0, u))) + 0.0045 * sin(TAU * u)) * s, L * (0.435 + 0.215 * u))
			line.append([c, (0.0009 + 0.0017 * pow(sin(PI * u), 0.8)) * s])
		for i in 12:
			var q := []
			for g: Array in [[i, -1.0], [i, 1.0], [i + 1, 1.0], [i + 1, -1.0]]:
				var t: Vector2 = ((line[mini(int(g[0]) + 1, 12)][0] as Vector2) - line[maxi(int(g[0]) - 1, 0)][0]).normalized()
				var p: Vector2 = (line[g[0]][0] as Vector2) + Vector2(-t.y, t.x) * float(line[g[0]][1]) * float(g[1])
				q.append([Vector3(p.x, p.y, depth + float(high.call(p)) + 0.0006 * s), Z, _c(EBONY * 0.45, 0.9), Vector2(p.y, p.x)])
			ink.quad(Transform3D(), q[0], q[1], q[2], q[3], 0.3)
		for g: Array in [[line[0][0] + Vector2(-sx * 0.0022, 0.0004) * s, 0.0042], [line[12][0] + Vector2(sx * 0.0018, -0.0004) * s, 0.0033]]:
			var c: Vector2 = g[0]
			ring(k, W, Vector3(c.x, c.y, depth + float(high.call(c)) - 0.0006 * s), Z, [[float(g[1]) * s, 0.0, 0.9], [float(g[1]) * s, 0.0014 * s, 0.9], [0.0, 0.0014 * s, 0.9]], 10, EBONY * 0.45, 0.3, true)
		var n: Vector2 = line[6][0]
		box(k, W, Vector3(n.x, n.y, depth + float(high.call(n)) + 0.0003 * s), Vector3(0.0085, 0.0014, 0.0008) * s, 0.0001 * s, EBONY * 0.45, 0.3, Basis(Z, sx * 0.3) * Basis(X, 0.0))
	# the neck: its heel on the ribs, the round of its back, the button the back plate leaves for it
	var hl := L - 0.004 * s
	loft(k, W, [[Vector3(0, hl, depth * 0.06), 0.0105 * s, 0.0085 * s], [Vector3(0, hl + 0.001 * s, depth * 0.35), 0.0125 * s, 0.0105 * s], [Vector3(0, hl + 0.004 * s, depth * 0.72), 0.0155 * s, 0.0135 * s], [Vector3(0, hl + 0.006 * s, depth * 1.02), 0.0165 * s, 0.0125 * s]], col.darkened(0.08), FLAMED, 1.0, 2, 12)
	loft(k, W, [[Vector3(0, yn + 0.004 * s, depth - 0.0005 * s), 0.0118 * s, 0.0095 * s], [Vector3(0, yn - 0.02 * s, depth), 0.0122 * s, 0.0098 * s], [Vector3(0, L + 0.03 * s, depth + 0.001 * s), 0.0152 * s, 0.0118 * s], [Vector3(0, L + 0.004 * s, depth - 0.003 * s), 0.0164 * s, 0.0165 * s], [Vector3(0, L - 0.012 * s, depth - 0.002 * s), 0.0164 * s, 0.013 * s]], col.lerp(MAHOG, 0.2), FLAMED, 1.0, 2, 14)
	ring(k, W, Vector3(0, L + 0.001 * s, -0.0002 * s), Z, [[0.0105 * s, 0.0, 0.2], [0.0118 * s, 0.0012 * s, 0.3], [0.0118 * s, th, 0.6], [0.0, th + 0.0002 * s, 0.9]], 18, col.darkened(0.1), 0.37 + FLAMED, true)
	ring(k, W, Vector3(0, L + 0.001 * s, -0.0002 * s), -Z, [[0.0105 * s, 0.0, 0.6], [0.0, 0.0002 * s, 0.9]], 18, col.darkened(0.1), 0.37 + FLAMED, true)
	# the fingerboard, round on top, and the ivory nut
	fk(k, W, Transform3D(), func(st: SurfaceTool) -> void:
		FK.sheet(st, 1, 14, func(i: int, j: int) -> Array:
			var u := float(i)
			var hw := lerpf(0.012, 0.0213, u) * s
			var a := lerpf(-1.0, 1.0, clampf((j - 2) / 10.0, 0.0, 1.0))
			var foot := j < 2 or j > 12
			var x := -1.0 if j < 2 else (1.0 if j > 12 else a)
			var z0 := lerpf(depth + 0.0095 * s, top + 0.0125 * s, u)
			var z := z0 - (0.002 * s if j == 0 or j == 14 else 0.0) + (0.0 if foot and (j == 0 or j == 14) else 0.0028 * s + 0.0032 * s * (1.0 - a * a))
			return [Vector3(x * hw, lerpf(yn, L * 0.6, u), z), _c(EBONY, 0.45 if j in [1, 2, 12, 13] else 1.0), Vector2(u * 0.27 * s, x * hw)], true, 0.4))
	box(k, W, Vector3(0, L * 0.6 + 0.0006 * s, top + 0.0135 * s), Vector3(0.042, 0.0016, 0.0062) * s, 0.0004 * s, EBONY, 0.4)
	loft(k, "body|x_plastic", [[Vector3(-0.0123 * s, yn + 0.0014 * s, depth + 0.0135 * s), 0.0021 * s, 0.0032 * s], [Vector3(0, yn + 0.0014 * s, depth + 0.0142 * s), 0.0021 * s, 0.0036 * s], [Vector3(0.0123 * s, yn + 0.0014 * s, depth + 0.0135 * s), 0.0021 * s, 0.0032 * s]], IVORY, 0.0, 0.5, 1, 8, Y)
	# the pegbox: two cheeks, a floor, open in front; the scroll curled up on it
	var zb0 := depth - 0.008 * s
	var hc := col.darkened(0.06)
	for sx: float in [-1.0, 1.0]:
		loft(k, W, [[Vector3(sx * 0.0105 * s, yn - 0.002 * s, zb0), 0.0028 * s, 0.0125 * s], [Vector3(sx * 0.0101 * s, yn + 0.045 * s, zb0 - 0.001 * s), 0.0027 * s, 0.0118 * s], [Vector3(sx * 0.0088 * s, yn + 0.086 * s, zb0), 0.0026 * s, 0.0105 * s]], hc, FLAMED, 0.3, 2, 12)
	loft(k, W, [[Vector3(0, yn - 0.002 * s, zb0 - 0.0085 * s), 0.011 * s, 0.0042 * s], [Vector3(0, yn + 0.045 * s, zb0 - 0.0092 * s), 0.0105 * s, 0.004 * s], [Vector3(0, yn + 0.086 * s, zb0 - 0.0072 * s), 0.009 * s, 0.0044 * s]], hc, FLAMED, 0.6, 2, 10)
	box(k, W, Vector3(0, yn + 0.043 * s, zb0 - 0.0045 * s), Vector3(0.0165, 0.08, 0.001) * s, 0.0002 * s, EBONY * 0.7, 0.3)
	_curl(k, W, Vector3(0, yn + 0.086 * s, zb0), 0.019 * s, hc)
	if bass:
		_machines(k, s, yn, zb0)
	else:
		for i in 4:   # ebony pegs, their flat heads with a dot of ivory
			var side := 1.0 if i % 2 == 0 else -1.0
			var at := Vector3(-side * 0.0145 * s, yn + (0.018 + 0.017 * i) * s, zb0)
			ring(k, W, at, X * side, [[0.0, 0.0, 1.0], [0.0026 * s, 0.0004 * s, 0.5], [0.0036 * s, 0.028 * s, 1.0], [0.0038 * s, 0.0335 * s, 1.0], [0.0062 * s, 0.0345 * s, 0.4], [0.0062 * s, 0.0365 * s, 0.4], [0.0042 * s, 0.0378 * s, 1.0]], 10, EBONY, 0.4, true)
			ring(k, W, at, X * side, [[0.0042 * s, 0.0375 * s, 1.0], [0.0085 * s, 0.043 * s, 0.9], [0.0114 * s, 0.05 * s, 0.7], [0.0102 * s, 0.0555 * s, 0.6], [0.0045 * s, 0.0575 * s, 0.7], [0.0, 0.0576 * s, 0.8]], 14, EBONY, 0.4, true, 0.42)
			ring(k, "body|x_plastic", at + X * side * 0.0574 * s, X * side, [[0.0016 * s, 0.0, 0.5], [0.0012 * s, 0.0008 * s, 0.5], [0.0, 0.001 * s, 0.5]], 8, IVORY)
	# the tailpiece on its gut, the button (a bass's spike goes through it), the saddle under the gut
	loft(k, W, [[Vector3(0, 0.031 * s, top + 0.0095 * s), 0.0072 * s, 0.0026 * s], [Vector3(0, 0.06 * s, top + 0.0125 * s), 0.0105 * s, 0.0032 * s], [Vector3(0, 0.11 * s, top + 0.0175 * s), 0.018 * s, 0.0036 * s], [Vector3(0, 0.133 * s, top + 0.0195 * s), 0.0212 * s, 0.0036 * s], [Vector3(0, 0.1365 * s, top + 0.0198 * s), 0.0205 * s, 0.0024 * s]], EBONY, 0.0, 0.7, 2, 12)
	box(k, W, Vector3(0, 0.0025 * s, depth + 0.002 * s), Vector3(0.026, 0.0062, 0.0062) * s, 0.001 * s, EBONY, 0.4)
	for sx: float in [-1.0, 1.0]:
		pipe(k, W, bend([Vector3(sx * 0.0042 * s, 0.034 * s, top + 0.0085 * s), Vector3(sx * 0.0045 * s, 0.004 * s, depth + 0.0062 * s), Vector3(sx * 0.0042 * s, -0.0035 * s, depth - 0.001 * s), Vector3(sx * 0.0035 * s, -0.0042 * s, depth * 0.5)], 3), 0.0011 * s, 5, Color(0.72, 0.6, 0.36), [0, 0], {"seed": 0.3})
	ring(k, W, Vector3(0, 0.004 * s, depth * 0.5), -Y, [[0.0062 * s, 0.0, 1.0], [0.0062 * s, 0.0042 * s, 0.7], [0.0044 * s, 0.0062 * s, 1.0], [0.0044 * s, 0.0086 * s, 1.0], [0.0068 * s, 0.0098 * s, 0.5], [0.006 * s, 0.0128 * s, 0.6], [0.0, 0.0142 * s, 0.9]], 14, EBONY, 0.4, true)
	for i in 4:   # the strings' slots, and a fine tuner's screw in each
		var fx := (i - 1.5) * 0.0092 * s
		box(k, W, Vector3(fx, 0.127 * s, top + 0.0226 * s), Vector3(0.0014, 0.012, 0.0012) * s, 0.0002 * s, EBONY * 0.5, 0.3, Basis(X, 0.09))
		ring(k, M, Vector3(fx, 0.1185 * s, top + 0.021 * s), Vector3(0, -0.2, 1.0), [[0.0012 * s, 0.0, 1.0], [0.0012 * s, 0.0042 * s, 1.0], [0.0032 * s, 0.0044 * s, 1.0], [0.0033 * s, 0.0066 * s, 1.0], [0.0, 0.0074 * s, 1.0]], 8, SILVER if not bass else BRASS)
	# the bridge: two feet, a waist, a heart cut through it
	var yb := L * 0.55
	var zb := top - arch * 0.1 + 0.033 * s
	var h := zb - top + arch * 0.14
	var half := [Vector2(0.0052, 0.0), Vector2(0.0205, 0.0), Vector2(0.021, 0.0026), Vector2(0.0155, 0.0052), Vector2(0.0125, 0.0105), Vector2(0.0148, 0.0142), Vector2(0.0205, 0.0165), Vector2(0.0212, 0.0205), Vector2(0.0185, 0.0262)]
	var shape := []
	for p: Vector2 in half:
		shape.append(Vector2(p.x * s, p.y * s * h / (0.0338 * s)))
	for a: float in [0.55, 0.0, -0.55]:
		shape.append(Vector2(a * 0.0232 * s, h * (1.0 - 0.09 * a * a / 0.3)))
	for i in range(half.size() - 1, -1, -1):
		shape.append(Vector2(-half[i].x * s, half[i].y * s * h / (0.0338 * s)))
	shape.append(Vector2(0, 0.0046 * s))
	SW._cast(bag(k, "body|h_wood"), Transform3D(Basis(), Vector3(0, yb - 0.0022 * s, zb - h)), SW._outline(shape), [[0.0, 0.0], [0.0, 0.0044 * s]], Color(0.86, 0.7, 0.46), {"bev": 0.0004 * s})
	var heart := []
	for i in 14:
		var a := TAU * i / 14.0
		heart.append(Vector2(0.0036 * pow(absf(sin(a)), 1.4) * signf(sin(a)), 0.0036 * (cos(a) - 0.42 * cos(2.0 * a) - 0.1)) * s)
	for f: float in [1.0, -1.0]:
		var c := Vector3(0, yb + f * 0.0024 * s, zb - h * 0.42)
		for i in range(1, 13):
			ink.tri(Transform3D(), [c + Vector3(heart[0].x, 0, heart[0].y), Y * f, _c(EBONY * 0.6, 0.9), Vector2.ZERO], [c + Vector3(heart[i].x, 0, heart[i].y), Y * f, _c(EBONY * 0.6, 0.9), Vector2.ZERO], [c + Vector3(heart[i + 1].x, 0, heart[i + 1].y), Y * f, _c(EBONY * 0.6, 0.9), Vector2.ZERO], 0.3)
	if bass:   # its spike: a collar with a thumbscrew, a steel rod, a rubber foot
		ring(k, M, Vector3(0, -0.008 * s, depth * 0.5), -Y, [[0.0052 * s, 0.0, 1.0, 0.6], [0.0056 * s, 0.001 * s, 1.0], [0.0056 * s, 0.0085 * s, 1.0], [0.0048 * s, 0.0095 * s, 1.0], [0.0032 * s, 0.0096 * s, 1.0, 0.8]], 14, BRASS)
		ring(k, M, Vector3(0.0045 * s, -0.013 * s, depth * 0.5), X, [[0.0012 * s, 0.0, 1.0], [0.0012 * s, 0.0045 * s, 1.0], [0.0034 * s, 0.0055 * s, 1.0], [0.0034 * s, 0.0095 * s, 1.0], [0.0, 0.0102 * s, 1.0]], 10, BRASS, 0.2, false, 0.4)
		pipe(k, "body|x_steel", [Vector3(0, -0.012 * s, depth * 0.5), Vector3(0, -0.053 * s, depth * 0.5)], 0.003 * s, 10, Color(0.74, 0.75, 0.78, 0.2), [0, 0], {"uv": 1})
		ring(k, "body|x_plastic", Vector3(0, -0.044 * s, depth * 0.5), -Y, [[0.0031 * s, 0.0, 0.6], [0.0052 * s, 0.0012 * s, 0.6], [0.0064 * s, 0.0105 * s, 0.6], [0.0058 * s, 0.0163 * s, 0.6], [0.0, 0.017 * s, 0.6]], 12, BLACK)
	else:      # a chin rest: a cupped ebony plate on two legs with a screw between them
		fk(k, W, Transform3D(Basis(X, PI * 0.5), Vector3(-0.06 * s, 0.043 * s, depth + 0.0088 * s)), func(st: SurfaceTool) -> void:
			FK.turn(st, FK.curve([[0.0, -0.002 * s, _c(EBONY, 1.0)], [0.022 * s, 0.0004 * s], [0.0345 * s, 0.0048 * s], [0.0375 * s, 0.006 * s, _c(EBONY, 0.2), false, true], [0.0395 * s, 0.004 * s], [0.037 * s, -0.001 * s], [0.026 * s, -0.0046 * s], [0.0, -0.006 * s]].map(func(e: Array) -> Array: return [e[0], -float(e[1])] + e.slice(2)), 2), 24, 0.4, func(_v: float, a: float) -> float: return 1.0 - 0.16 * absf(sin(a))))
		for dx: float in [-0.012, 0.012]:
			var x := (-0.045 + dx) * s
			pipe(k, "body|x_steel", [Vector3(x, -0.0015 * s + 0.018 * s, depth + 0.004 * s), Vector3(x, 0.0035 * s, depth + 0.0045 * s), Vector3(x, 0.0015 * s, depth), Vector3(x, 0.0015 * s, -0.001 * s), Vector3(x, 0.008 * s, -0.004 * s)], 0.0013 * s, 6, SW.STEEL, [0, 2])
	# the strings
	var b := bag(k, "strings|g_brass")
	for i in 4:
		var fx := i - 1.5
		var r := (0.00125 - 0.00018 * i) * s
		SW._round(b, Transform3D(), [Vector3(fx * 0.0092 * s, 0.13 * s, top + 0.0225 * s), Vector3(fx * 0.0115 * s, yb, zb + 0.0005 * s - absf(fx) * 0.0008 * s), Vector3(fx * 0.0058 * s, yn + 0.001 * s, depth + 0.0172 * s),
				Vector3(fx * 0.004 * s, yn + (0.02 + 0.017 * i) * s, zb0 + 0.004 * s)], r, 6, SILVER if i > 0 or bass else BRASS, {"alpha": [1.0, 1.0, 1.0, 1.0]})
	_hinge(k, "strings", Vector3(0, yb, zb))
	k["@notes"] = Vector3(0.0, L * 0.6, top + 0.05 * s)


# The scroll: a band winding in on itself two and a half times, broader toward its eye.
static func _curl(k: Dictionary, bucket: String, at: Vector3, r: float, col: Color) -> void:
	var c := at + Vector3(0.0, r * 0.55, r * 0.45)
	var sts := []
	var n := 26
	for i in n:
		var u := i / (n - 1.0)
		var a := -0.75 + u * 14.6
		var rho := r * lerpf(1.36, 0.16, pow(u, 0.72))
		sts.append([c + Vector3(0.0, sin(a), -cos(a)) * rho, r * lerpf(0.5, 1.04, smoothstep(0.05, 0.95, u)), r * lerpf(0.46, 0.13, pow(u, 0.7))])
	loft(k, bucket, sts, col, FLAMED, 0.6, 1, 10)
	for sx: float in [-1.0, 1.0]:   # (its eye)
		ring(k, bucket, c + X * sx * r * 0.9, X * sx, [[r * 0.3, 0.0, 0.8], [r * 0.3, r * 0.2, 0.4], [r * 0.2, r * 0.27, 0.2], [0.0, r * 0.3, 0.4]], 12, col, 0.37 + FLAMED, true)


# A bass's tuning machines: on each cheek a brass plate, a worm and its wheel, and a flat key to turn it by.
static func _machines(k: Dictionary, s: float, yn: float, z: float) -> void:
	var M := "body|g_brass"
	for sx: float in [-1.0, 1.0]:
		SW._cast(bag(k, M), Transform3D(Basis(Vector3(0, 1, 0), X * sx, Vector3(0, 0, sx)), Vector3(sx * 0.0128 * s, yn + 0.044 * s, z)), SW._soft_rect(0.078 * s, 0.0185 * s, 0.004 * s, 3), [[0.0, 0.0], [0.0, 0.0016 * s]], BRASS, {"bev": 0.0005 * s, "al": 1.0})
		for dy: float in [0.008, 0.044, 0.08]:
			SW._dome(bag(k, M), SW._axis(Vector3(sx * 0.0143 * s, yn + dy * s, z + 0.0055 * s), X * sx), 0.0013 * s, 0.0008 * s, BRASS_D, 6)
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		var y := yn + (0.018 + 0.017 * i) * s
		var c := Vector3(side * 0.0143 * s, y, z)
		var teeth := 16
		var rim := []
		for j in teeth * 2:
			rim.append(Vector2.from_angle(TAU * j / (teeth * 2.0)) * (0.0072 if j % 2 == 0 else 0.0062) * s)
		SW._cast(bag(k, M), SW._axis(c, X * side), SW._poly(rim), [[0.0, 0.0], [0.0, 0.0026 * s]], BRASS_D, {"bev": 0.0003 * s, "al": 1.0})
		ring(k, M, c, X * side, [[0.0024 * s, 0.0024 * s, 0.6, 0.6], [0.0024 * s, 0.0036 * s, 1.0], [0.0, 0.0042 * s, 1.0]], 8, BRASS)
		# the worm across it and the shaft out to the key
		var w0 := Vector3(side * 0.0163 * s, y - 0.0006 * s, z - 0.0082 * s)
		ring(k, M, w0 - X * side * 0.001 * s, X * side, [[0.0022 * s, 0.0, 1.0, 0.4], [0.0034 * s, 0.001 * s, 1.0], [0.0034 * s, 0.004 * s, 1.0], [0.0019 * s, 0.005 * s, 1.0, 0.4], [0.0017 * s, 0.021 * s, 1.0], [0.0034 * s, 0.0222 * s, 1.0], [0.0024 * s, 0.0238 * s, 1.0, 0.4]], 10, BRASS)
		ring(k, M, w0 + X * side * 0.0222 * s, X * side, [[0.0022 * s, 0.0, 1.0, 0.4], [0.0062 * s, 0.0032 * s, 1.0], [0.009 * s, 0.009 * s, 1.0], [0.0082 * s, 0.0136 * s, 1.0], [0.004 * s, 0.0163 * s, 1.0], [0.0, 0.0166 * s, 1.0]], 14, BRASS, 0.3, false, 0.3)
		ring(k, "body|g_wood", Vector3(0, y, z + 0.001 * s) - X * 0.0085 * s, X, [[0.0026 * s, 0.0, 1.0], [0.0026 * s, 0.017 * s, 1.0]], 8, EBONY, 0.4, true)


# A fiddle's bow lying along +x from its frog at the origin, hair down (y = 0).
static func bow(k: Dictionary, s: float) -> void:
	var l := 0.74 * s
	var W := "bow|g_wood"
	var stick := bend([Vector3(-0.02 * s, 0.021 * s, 0), Vector3(l * 0.3, 0.014 * s, 0), Vector3(l * 0.7, 0.011 * s, 0), Vector3(l - 0.012 * s, 0.0165 * s, 0)], 4)
	var sts := []
	for i in stick.size():
		var r := lerpf(0.0043, 0.0029, float(i) / (stick.size() - 1)) * s
		sts.append([stick[i], r, r])
	sts.append_array([[Vector3(l - 0.004 * s, 0.0148 * s, 0), 0.0038 * s, 0.0055 * s], [Vector3(l, 0.0095 * s, 0), 0.004 * s, 0.0052 * s]])
	loft(k, W, sts, Color(0.4, 0.15, 0.075), 0.0, 1.0, 1, 8, Z)
	box(k, "bow|x_plastic", Vector3(l - 0.0015 * s, 0.0038 * s, 0), Vector3(0.013, 0.0022, 0.009) * s, 0.0006 * s, IVORY, 0.1, Basis(Z, 0.12))
	# the frog: ebony with a pearl eye, silver at its heel and the ferrule the hair comes out of
	SW._cast(bag(k, W), Transform3D(Basis(X, -Z, Y), Vector3(0, 0, 0.0062 * s)), SW._outline([Vector2(0.004, 0.0012) * s, Vector2(0.054, 0.0012) * s, Vector2(0.0535, 0.006) * s, Vector2(0.046, 0.0085) * s, Vector2(0.0415, 0.0135) * s, Vector2(0.041, 0.0168) * s, Vector2(0.0045, 0.0172) * s]),
			[[0.0, 0.0], [0.0, 0.0124 * s]], EBONY, {"bev": 0.0009 * s, "seed": 0.4})
	for f: float in [1.0, -1.0]:
		ring(k, "bow|x_plastic", Vector3(0.026 * s, 0.0098 * s, f * 0.0062 * s), Z * f, [[0.0034 * s, -0.0002 * s, 0.4], [0.003 * s, 0.0005 * s, 0.4], [0.0, 0.0006 * s, 0.4]], 12, Color(0.93, 0.93, 0.95))
	box(k, "bow|g_brass", Vector3(0.0495 * s, 0.0034 * s, 0), Vector3(0.01, 0.0066, 0.0138) * s, 0.0012 * s, SILVER, 0.2, Basis(), 1.0)
	ring(k, "bow|g_brass", Vector3(-0.02 * s, 0.021 * s, 0), -X, [[0.0046 * s, -0.004 * s, 1.0, 0.4], [0.0054 * s, -0.003 * s, 1.0], [0.0054 * s, 0.004 * s, 1.0], [0.0046 * s, 0.005 * s, 1.0, 0.7], [0.0055 * s, 0.006 * s, 1.0], [0.0055 * s, 0.014 * s, 1.0], [0.0044 * s, 0.0158 * s, 1.0], [0.0, 0.016 * s, 1.0]], 12, SILVER)
	pipe(k, "bow|x_leather", [Vector3(0.056 * s, 0.0192 * s, 0), Vector3(0.09 * s, 0.0178 * s, 0)], 0.0052 * s, 8, Color(0.16, 0.12, 0.1, 0.8), [1, 1])
	box(k, "bow|x_cloth", Vector3(l * 0.5 + 0.024 * s, 0.0012 * s, 0), Vector3(l - 0.056 * s, 0.0015 * s, 0.0095 * s), 0.0004 * s, Color(0.93, 0.89, 0.78), 0.3)
	b_silver_wrap(k, s)


# The silver thread wound round the bow's stick ahead of the leather.
static func b_silver_wrap(k: Dictionary, s: float) -> void:
	var rows := []
	for i in 9:
		rows.append([(0.0043 if i % 2 == 0 else 0.0048) * s, i * 0.0022 * s, 1.0, 0.7 if i % 2 == 0 else 0.0])
	ring(k, "bow|g_brass", Vector3(0.0905 * s, 0.0178 * s, 0), Vector3(1.0, -0.04, 0), rows, 8, SILVER)


# An acoustic guitar, standing as the fiddle does.
static func guitar(k: Dictionary) -> void:
	var W := "body|g_wood"
	var C := "body|g_brass"
	var V := "body|x_plastic"
	var L := 0.5
	var depth := 0.1
	var top := depth + 0.004
	var yn := 0.825           # the nut; the saddle is 65 cm below it
	var ys := yn - 0.65
	var fine := []
	for i in 241:
		var u := 0.5 - 0.5 * cos(PI * i / 240.0)
		fine.append(Vector2(lerpf(0.213, 0.172, smoothstep(0.3, 0.8, u)) * pow(sin(PI * u), 0.42) * (1.0 - 0.245 * exp(-pow((u - 0.605) / 0.14, 2.0))), u * L))
	var N := 33
	var pts := _even(fine, N)
	for i in range(N - 1, 0, -1):
		pts.append(Vector2(-(pts[i] as Vector2).x, (pts[i] as Vector2).y))
	var hole := Vector2(0.0, 0.345)
	var flat := func(_p: Vector2) -> float: return 0.0
	var crown := func(p: Vector2) -> float: return 0.0028 * (1.0 - pow(clampf(absf(p.x) / 0.19, 0.0, 1.0), 2.0)) * pow(sin(PI * clampf(p.y / L, 0.0, 1.0)), 0.6)
	# the top, open at the sound hole; the back of two matched halves; the sides
	_plate(k, W, pts, top, 0.0045, 1.0, flat, hole, SPRUCE_C, SPRUCE + JOINED, 0.21, [0.0, 0.5, 1.0], 0.05)
	_plate(k, W, pts, 0.0, 0.0045, -1.0, crown, Vector2(0, L * 0.45), MAHOG.lightened(0.05), RIBBON + JOINED, 0.37, [0.0, 0.3, 0.65, 1.0])
	_ribs(k, W, _drawn_in(pts, 0.0008), 0.0043, top - 0.0043, MAHOG, RIBBON, 0.55)
	for e: Array in [[top - 0.0021, 1.0], [0.0021, -1.0]]:   # cream binding round both edges, a dark line let in beside it
		var line := []
		for p: Vector2 in _drawn_in(pts, 0.0006):
			line.append(Vector3(p.x, p.y, e[0]))
		SW._round(bag(k, V), Transform3D(), line, 0.0026, 5, _c(CREAM, 0.6), {"closed": true, "side": Z, "alpha": line.map(func(_p) -> float: return 0.7)})
	_purfle(k, W, pts, 0.0036, 0.0013, top + 0.0003, 1.0, flat, EBONY)
	_purfle(k, W, pts, 0.0062, 0.0011, top + 0.0003, 1.0, flat, ROSE)
	_purfle(k, W, pts, 0.0036, 0.0012, -0.0003, -1.0, crown, EBONY)
	# down the seam of the back a strip of inlay; the end wedge and the strap's button
	for i in 22:
		var y := 0.012 + 0.0217 * i
		var p := Vector2(0, y + 0.0105)
		var q := []
		for d: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var c := Vector2(d.x * 0.0032, p.y + d.y * 0.0104 + (d.x * 0.0026))
			q.append([Vector3(c.x, c.y, -0.0004 - float(crown.call(c))), -Z, _c(CREAM.darkened(0.12) if i % 2 == 0 else MAHOG.darkened(0.45), 0.9), Vector2(c.y, c.x + 0.4)])
		bag(k, W).quad(Transform3D(), q[0], q[1], q[2], q[3], 0.31)
	ring(k, C, Vector3(0, 0.003, depth * 0.5), -Y, [[0.0085, 0.0, 1.0, 0.7, SILVER], [0.0085, 0.0045, 1.0], [0.0045, 0.0062, 1.0, 0.3], [0.0045, 0.0105, 1.0, 0.3], [0.0092, 0.0125, 1.0], [0.0088, 0.0155, 1.0], [0.0, 0.0165, 1.0]], 14, SILVER)
	# the sound hole: the thick of the top, the dark inside with the maker's label in it, the rosette round it
	ring(k, W, Vector3(0, hole.y, top), -Z, [[0.0, 0.042, 1.0, 0.0, ROSE.darkened(0.7)], [0.0498, 0.042, 1.0], [0.0498, 0.0037, 1.0, 0.0, ROSE.darkened(0.55)], [0.0498, 0.0035, 0.9, 0.0, SPRUCE_C.darkened(0.15)], [0.05, 0.0, 0.2]], 32, SPRUCE_C, 0.2, true)
	sticker(k, Vector3(0.004, hole.y - 0.004, top - 0.0412), 0.052, 0.036, 0.72, Basis(), Color(0.86, 0.8, 0.64), "body|g_print")
	var bands := [[0.0515, 0.0528, EBONY], [0.0535, 0.0585, CREAM.darkened(0.08)], [0.0592, 0.0605, EBONY], [0.0612, 0.0622, ROSE]]
	for e: Array in bands:
		ring(k, W, Vector3(0, hole.y, top + 0.0003), Z, [[float(e[1]), 0.0, 0.8], [float(e[0]), 0.0, 0.8]], 32, e[2], 0.25, true)
	for i in 32:   # (small dark chips in the cream band)
		var a := TAU * (i + 0.5) / 32.0
		var d := Vector2(cos(a), sin(a))
		var n := Vector2(-d.y, d.x)
		var q := []
		for e: Vector2 in [Vector2(0.0541, -1), Vector2(0.056, 0.0), Vector2(0.0579, 1.0), Vector2(0.056, 0.2)]:
			var c := hole + d * e.x + n * e.y * 0.0028
			q.append([Vector3(c.x, c.y, top + 0.0005), Z, _c(ROSE, 0.9), Vector2(c.y, c.x)])
		bag(k, W).quad(Transform3D(), q[0], q[1], q[2], q[3], 0.3)
	# the scratch plate under it
	var plate: Array = SW._arc2(hole, 0.0635, -1.32, 0.28, 9)
	var bow := [plate[-1], Vector2(0.0815, 0.352), Vector2(0.0935, 0.327), Vector2(0.0985, 0.293), Vector2(0.092, 0.262), Vector2(0.074, 0.2425), Vector2(0.05, 0.2415), Vector2(0.03, 0.256), plate[0]]
	for i in range(0, 8):   # (rounded: a curve through them, two steps to each)
		if i > 0:
			plate.append(bow[i])
		plate.append((bow[i] as Vector2).cubic_interpolate(bow[i + 1], bow[maxi(i - 1, 0)], bow[mini(i + 2, 8)], 0.5))
	SW._cast(bag(k, V), Transform3D(Basis(X, Z, -Y), Vector3(0, 0, top + 0.0001)), SW._outline(plate.map(func(p: Vector2) -> Vector2: return Vector2(p.x, -p.y))), [[0.0, 0.0], [0.0, 0.0011]], Color(0.17, 0.065, 0.04), {"bev": 0.0004, "al": 0.8})
	# bridge, saddle, six pins
	SW._cast(bag(k, W), Transform3D(Basis(X, Z, -Y), Vector3(0, ys - 0.006, top)), SW._outline([Vector2(-0.086, -0.011), Vector2(-0.04, -0.0165), Vector2(0.0, -0.0185), Vector2(0.04, -0.0165), Vector2(0.086, -0.011), Vector2(0.086, 0.011), Vector2(0.05, 0.0155), Vector2(-0.05, 0.0155), Vector2(-0.086, 0.011)]), [[0.0, 0.0], [0.0, 0.0055], [0.004, 0.0085]], ROSE, {"bev": 0.0008, "seed": 0.44})
	box(k, V, Vector3(0, ys, top + 0.0105), Vector3(0.078, 0.0032, 0.006), 0.001, IVORY, 0.1, Basis(Z, 0.02))
	for i in 6:
		ring(k, V, Vector3((i - 2.5) * 0.0108, ys - 0.0135, top + 0.0083), Z, [[0.0034, 0.0, 0.6], [0.0038, 0.0014, 0.6], [0.0028, 0.0034, 0.6], [0.0, 0.004, 0.6]], 8, IVORY)
		ring(k, V, Vector3((i - 2.5) * 0.0108, ys - 0.0135, top + 0.0122), Z, [[0.0012, 0.0, 0.6], [0.0, 0.0005, 0.6]], 6, BLACK)
	# neck and heel, all one sweep, and the cap on the heel
	loft(k, W, [[Vector3(0, L - 0.001, 0.006), 0.0165, 0.0135], [Vector3(0, L + 0.001, 0.03), 0.019, 0.017], [Vector3(0, L + 0.005, 0.062), 0.0245, 0.0225], [Vector3(0, L + 0.009, 0.0935), 0.0285, 0.0245]], MAHOG, RIBBON, 1.0, 2, 16)
	loft(k, W, [[Vector3(0, yn + 0.006, depth - 0.0035), 0.0212, 0.0115], [Vector3(0, yn - 0.03, depth - 0.0045), 0.0218, 0.0118], [Vector3(0, L + 0.09, depth - 0.0055), 0.0262, 0.0142], [Vector3(0, L + 0.03, depth - 0.0085), 0.0275, 0.0172], [Vector3(0, L - 0.008, depth - 0.0085), 0.028, 0.0125]], MAHOG, RIBBON, 1.0, 2, 16)
	ring(k, V, Vector3(0, L - 0.001, -0.0012), -Z, [[0.0165, -0.004, 0.6], [0.0165, -0.0004, 0.6], [0.0155, 0.0006, 0.6], [0.0, 0.0008, 0.6]], 20, CREAM, 0.1, false, 0.82)
	# fingerboard bound in cream, frets, dots
	SW._cast(bag(k, W), Transform3D(Basis(X, Z, -Y), Vector3(0, 0, top + 0.0004)), SW._poly([Vector2(-0.0295, -0.405), Vector2(0.0295, -0.405), Vector2(0.0222, -yn), Vector2(-0.0222, -yn)]), [[0.0, 0.0], [0.0, 0.0072]], ROSE.darkened(0.3), {"bev": 0.0006, "seed": 0.52})
	var zf := top + 0.0076
	box(k, V, Vector3(0, yn + 0.0022, zf - 0.0006), Vector3(0.0445, 0.0048, 0.008), 0.0012, IVORY)
	for n in range(1, 19):
		var d := 0.65 * (1.0 - pow(2.0, -n / 12.0))
		var hw := lerpf(0.0218, 0.0291, d / 0.42)
		pipe(k, C, [Vector3(-hw, yn - d, zf), Vector3(hw, yn - d, zf)], 0.0011, 5, SILVER, [1, 1], {"alpha": [1.0, 1.0]})
		if n in [3, 5, 7, 9, 12, 15]:
			var dm := 0.65 * (1.0 - pow(2.0, -(n - 0.5) / 12.0))
			for x: float in ([-0.009, 0.009] if n == 12 else [0.0]):
				ring(k, V, Vector3(x, yn - dm, zf - 0.0001), Z, [[0.0034, 0.0, 0.5], [0.0, 0.0004, 0.5]], 10, Color(0.93, 0.92, 0.88))
	# the head, leaning back: a rosewood face, a truss rod's little cover, three machines a side
	var lean := Basis(X, -0.22)
	var hc := Vector3(0, yn + 0.004, depth - 0.006)
	var head := Transform3D(lean * Basis(X, Z, -Y), hc + lean * Vector3(0, 0, -0.0135))
	var shape := [Vector2(-0.0235, 0.008), Vector2(-0.0355, -0.018), Vector2(-0.0375, -0.03), Vector2(-0.0355, -0.17), Vector2(-0.031, -0.1755), Vector2(-0.018, -0.1715), Vector2(-0.008, -0.1765), Vector2(0.0, -0.1795), Vector2(0.008, -0.1765), Vector2(0.018, -0.1715), Vector2(0.031, -0.1755), Vector2(0.0355, -0.17), Vector2(0.0375, -0.03), Vector2(0.0355, -0.018), Vector2(0.0235, 0.008)]
	SW._cast(bag(k, W), head, SW._outline(shape), [[0.0, 0.0], [0.0, 0.0142]], MAHOG.darkened(0.08), {"bev": 0.0012, "seed": 0.63})
	SW._cast(bag(k, W), head * Transform3D(Basis(), Vector3(0, 0.0143, 0)), SW._outline(shape.map(func(p: Vector2) -> Vector2: return p * Vector2(0.985, 0.995))), [[0.0, 0.0], [0.0, 0.002]], ROSE.darkened(0.25), {"bev": 0.0005, "seed": 0.52, "foot": false})
	SW._cast(bag(k, V), head * Transform3D(Basis(), Vector3(0, 0.0164, -0.0125)), SW._outline([Vector2(-0.0085, 0.009), Vector2(-0.0062, -0.006), Vector2(-0.002, -0.0185), Vector2(0.002, -0.0185), Vector2(0.0062, -0.006), Vector2(0.0085, 0.009)]), [[0.0, 0.0], [0.0, 0.0013]], BLACK.lightened(0.02), {"bev": 0.0003, "al": 0.7, "foot": false})
	var b := bag(k, "strings|g_brass")
	for i in 6:
		var side := -1.0 if i < 3 else 1.0
		var row := i if i < 3 else 5 - i
		var post := hc + lean * Vector3(side * 0.022, 0.04 + 0.045 * row, 0.0035)
		var f := lean * Z
		ring(k, C, post - f * 0.001, f, [[0.0058, 0.0, 1.0, 0.5], [0.0054, 0.0012, 1.0], [0.0033, 0.0016, 1.0, 0.4], [0.003, 0.007, 1.0], [0.0024, 0.0088, 1.0, 0.5], [0.003, 0.0105, 1.0], [0.0028, 0.0142, 1.0], [0.0, 0.0148, 1.0]], 10, SILVER)
		var wound := []
		for w in 7:   # (the string's turns round its post)
			wound.append([0.0042 if w % 2 == 1 else 0.0031, 0.006 + 0.0008 * w, 1.0, 0.0 if w % 2 == 1 else 0.8])
		ring(k, C, post, f, wound, 9, BRASS if i < 3 else SILVER)
		# behind: the machine's cast housing on two screws, its shaft, its button
		var m := post - f * 0.0178
		SW._cast(bag(k, C), Transform3D(lean * Basis(X, -Z, Y), m), SW._soft_rect(0.0135, 0.0215, 0.0045, 3), [[0.0, 0.0], [0.0, 0.0042], [0.0022, 0.0066]], SILVER, {"bev": 0.0008, "al": 1.0})
		for sy: float in [-1.0, 1.0]:
			SW._cast(bag(k, C), Transform3D(lean * Basis(X, -Z, Y), m + lean * Vector3(0, sy * 0.0132, 0)), SW._circle(0.0034, 8), [[0.0, 0.0], [0.0, 0.0011]], SILVER, {"bev": 0.0002, "al": 1.0, "foot": false})
			SW._dome(bag(k, C), SW._axis(m + lean * Vector3(0, sy * 0.0132, -0.0011), -f), 0.0019, 0.0009, SILVER.darkened(0.2), 6)
		var out := lean * (X * side)
		var sh := m + lean * Vector3(side * 0.006, 0, -0.0034)
		ring(k, C, sh, out, [[0.0034, 0.0, 1.0, 0.4], [0.0034, 0.0042, 1.0], [0.002, 0.005, 1.0, 0.4], [0.002, 0.0135, 1.0], [0.0034, 0.0142, 1.0], [0.0028, 0.0165, 1.0, 0.4]], 10, SILVER)
		ring(k, V, sh + out * 0.016, out, [[0.0026, 0.0, 0.7], [0.0072, 0.0026, 0.6], [0.0092, 0.0068, 0.6], [0.0084, 0.0108, 0.6], [0.005, 0.0132, 0.6], [0.0, 0.0138, 0.6]], 12, IVORY, 0.1, false, 0.45)
		var fx := i - 2.5
		var r := 0.0012 - 0.00011 * i
		SW._round(b, Transform3D(), [Vector3(fx * 0.0108, ys - 0.0115, top + 0.0088), Vector3(fx * 0.0108, ys, top + 0.0138), Vector3(fx * 0.0075, yn + 0.002, zf + 0.0036), post + f * 0.0078 + lean * Vector3(-side * 0.0036, 0, 0)], r, 6, SILVER if i > 2 else BRASS, {"alpha": [1.0, 1.0, 1.0, 1.0]})
	_hinge(k, "strings", Vector3(0, 0.4, top + 0.014))
	k["@notes"] = Vector3(0.0, 0.345, top + 0.03)


# A folding stand for it: a tripod, two padded arms under the body, a rest behind it.
static func guitar_stand(k: Dictionary) -> void:
	var S := "body|x_iron"
	var R := "body|x_plastic"
	var pt := Color(0.17, 0.17, 0.185, 0.55)
	var hub := Vector3(0, 0.17, -0.1)
	for foot: Vector3 in [Vector3(-0.19, 0.012, 0.06), Vector3(0.19, 0.012, 0.06), Vector3(0, 0.012, -0.3)]:
		var d := (foot - hub).normalized()
		pipe(k, S, [hub + d * 0.012, foot], 0.0078, 10, pt, [0, 0])
		ring(k, R, foot - d * 0.03, d, [[0.0079, 0.0, 0.6], [0.0112, 0.002, 0.6], [0.0112, 0.021, 0.6], [0.0125, 0.025, 0.6], [0.0125, 0.036, 0.6], [0.009, 0.0405, 0.6], [0.0, 0.0415, 0.6]], 12, BLACK)
		ring(k, "body|x_steel", hub + d * 0.02, d, [[0.0079, 0.0, 0.3], [0.0095, 0.0006, 0.1], [0.0095, 0.008, 0.1], [0.0079, 0.0086, 0.3]], 12, SW.STEEL)
	# the hub: a moulded block with a knurled knob through it
	ring(k, R, hub - Y * 0.034, Y, [[0.0, 0.0, 0.6], [0.013, 0.0, 0.5], [0.0185, 0.004, 0.5], [0.0205, 0.03, 0.5], [0.0205, 0.044, 0.5], [0.0155, 0.052, 0.5], [0.0105, 0.054, 0.5], [0.0095, 0.054, 0.5]], 16, BLACK.lightened(0.02))
	var knob := []
	for j in 20:
		knob.append(Vector2.from_angle(TAU * j / 20.0) * (0.0135 if j % 2 == 0 else 0.012))
	SW._cast(bag(k, R), SW._axis(hub + Vector3(0.019, 0.004, 0), X), SW._poly(knob), [[0.0, 0.0], [0.0, 0.009], [0.004, 0.0115]], BLACK, {"bev": 0.0004, "al": 0.6})
	SW._dome(bag(k, "body|x_steel"), SW._axis(hub + Vector3(0.0305, 0.004, 0), X), 0.0042, 0.0016, SW.STEEL, 8)
	# the upright, in two lengths, and the rest behind the neck's foot
	var up := Vector3(0, 0.54, -0.135)
	var u := (up - hub).normalized()
	pipe(k, S, [hub + u * 0.02, hub + u * 0.19], 0.0098, 12, pt, [0, 0])
	pipe(k, "body|x_steel", [hub + u * 0.18, up], 0.0074, 10, Color(0.68, 0.69, 0.71, 0.2), [0, 1], {"uv": 1})
	ring(k, R, hub + u * 0.178, u, [[0.0099, 0.0, 0.6], [0.0142, 0.0015, 0.5], [0.0142, 0.0165, 0.5], [0.011, 0.022, 0.5], [0.0075, 0.0225, 0.6]], 16, BLACK.lightened(0.02))
	loft(k, "body|x_plastic", [[Vector3(-0.044, 0.53, -0.1165), 0.021, 0.0085], [Vector3(-0.03, 0.53, -0.1175), 0.0245, 0.0098], [Vector3(0.03, 0.53, -0.1175), 0.0245, 0.0098], [Vector3(0.044, 0.53, -0.1165), 0.021, 0.0085]], BLACK, 0.0, 0.5, 2, 12, Y)
	SW._cast(bag(k, R), Transform3D(Basis(X, -Z, Y), Vector3(0, 0.528, -0.126)), SW._soft_rect(0.034, 0.03, 0.007, 3), [[0.0, 0.0], [0.0, 0.0185]], BLACK.lightened(0.03), {"bev": 0.001, "al": 0.6})
	for sx: float in [-1.0, 1.0]:
		var arm := bend([hub + Vector3(sx * 0.008, -0.01, 0.004), Vector3(sx * 0.075, 0.078, -0.055), Vector3(sx * 0.09, 0.052, 0.0), Vector3(sx * 0.09, 0.05, 0.105), Vector3(sx * 0.09, 0.064, 0.125), Vector3(sx * 0.09, 0.095, 0.128)], 4)
		pipe(k, S, arm, 0.0065, 9, pt, [0, 2])
		pipe(k, "body|x_plastic", arm.slice(9), 0.0098, 10, _c(BLACK, 0.6), [1, 2])
