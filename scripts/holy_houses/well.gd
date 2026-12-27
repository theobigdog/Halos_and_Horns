# Heavenly / Hellish Well (base medieval/building_well_blue: refined_village_a.gd `_well`, a round rubble well-head
# with a dressed coping, two oak posts on stone pads carrying a little shingled roof (ridge along x, gable ends at the
# sides), a windlass between the posts with rope wound on its drum, a bucket standing on the back of the rim).
# Third pass (note #25, Dec 18), rebuilt from an empty file. One well, two waters:
#   heaven: a well of living water. The water stands clear and high in the shaft, rippling out from the middle and
#     glinting; the bucket on the rim is full of it and a dove stands on the coping drinking; the rope is gone for a
#     gilt chain; a polished brass dipper hangs on its chain from a hook on the right-hand post for anyone who passes;
#     the crank handles are sleeved in brass; a bed of white lilies and daisies rings the foot of the well, a white
#     rose climbs the left-hand post, two pots of white flowers stand on the coping; a brass lantern hangs from the
#     ridge beam with a soft warm light; a dove on the ridge.
#   hell: no water at all (lava_well.gd: the lava, the bones, the light). Lava has welled up near to the rim under a
#     cracked crust, a skull, ribs and long bones half sunk in it, a skeleton's hand over the coping, and has spilled in
#     three runs down the wall into cooling pools in the grass. Somebody tried to shut it: planks were nailed across the
#     shaft and the windlass chained and padlocked, but the planks are broken upward from below and claw marks score
#     the coping. The rope has burnt through; the bucket on the rim is full of lava, a rusted one lies spilled in the grass; dead stalks and thistles round the foot, a dead bramble on the left-hand post, a fallen
#     coping stone and rubble, bones; shakes slipped and missing on the roof; a rusted lantern hanging askew from the
#     ridge beam with a sickly light; ravens on the windlass and the ridge.
# Everything is placed in the builder's raw coordinates (measured off _well) and mapped onto the fitted model by F().
# Ornaments stand 5 mm or more off the faces they sit on; none share a plane.
extends RefCounted

const LK = preload("res://scripts/holy_houses/lantern_kit.gd")
const HH = preload("res://scripts/holy_houses.gd")
const Potting = preload("res://scripts/potting.gd")

const LW = preload("res://scripts/holy_houses/lava_well.gd")

const GOLD := Color(0.96, 0.8, 0.42)

# the builder's numbers (raw space)
const RO := 1.18          # the shaft wall, outside (28-gon) ...
const RI := 0.8           # ... inside
const COP_O := 1.25       # the coping's outer and inner edges, its top (1.04 .. 1.06 stone to stone)
const COP_I := 0.75
const COP_Y := 1.06
const PX := 1.36          # the posts' middles (x mirrored), 0.19 square, on 0.16 high pads
const PH := 0.095
const AY := 1.75          # the windlass axle (r 0.085, x +-1.52), its drum's coils (r 0.13, x +-0.42)
const BK := Vector3(0.55, 1.05, -0.62)   # the bucket's foot (r 0.2, 0.34 high, its water at 1.322)
const YE := 3.2           # the roof's top at the eaves (z +-2.22) and the ridge
const YR := 4.86
const HALF := 2.22
const RS := 0.5986        # sin and cos of the pitch
const RC := 0.8006
const RIDGE_Y := 4.9      # standing on the ridge
const RB_Y := 4.61        # the ridge beam's underside
const WATER_Y := 0.8      # heaven's water, hell's lava
const TAR_Y := 0.86

const WATER_SHADER := """
shader_type spatial;
render_mode cull_disabled;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float hsh(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float hgt(vec2 p, float t) {
	float r = length(p);
	return sin(r * 34.0 - t * 2.4) * 0.45 * exp(-r * 1.2) + sin(dot(p, vec2(9.0, 5.0)) + t * 1.3) * 0.3 + sin(dot(p, vec2(-6.0, 10.0)) - t * 1.6) * 0.25;
}
void fragment() {
	vec2 org = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz;
	vec2 p = wp.xz - org;
	float t = TIME;
	vec2 e = vec2(0.008, 0.0);
	float hx = (hgt(p + e.xy, t) - hgt(p - e.xy, t)) / 0.016;
	float hz = (hgt(p + e.yx, t) - hgt(p - e.yx, t)) / 0.016;
	vec3 nw = normalize(vec3(-hx * 0.01, 1.0, -hz * 0.01));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float r = length(p);
	vec3 deep = vec3(0.04, 0.3, 0.38);
	vec3 shal = vec3(0.3, 0.72, 0.78);
	vec3 col = mix(shal, deep, smoothstep(0.0, 0.6, r));
	ALBEDO = mix(col, vec3(0.75, 0.9, 1.0), f * 0.6);
	ROUGHNESS = 0.04;
	SPECULAR = 0.9;
	vec2 cell = floor(p * 46.0);
	float tw = hsh(cell + floor(t * 2.5 + hsh(cell) * 7.0));
	float glint = step(0.986, tw) * smoothstep(0.5, 0.0, length(fract(p * 46.0) - 0.5));
	EMISSION = col * 0.35 + vec3(1.0, 0.97, 0.85) * glint * 2.5;
}
"""

static var _own := {}
static var _ropes := {}


# The fitted model: _fit scales the raw build by (1.000256, 1.006294, 0.974048), no offset.
static func F(p: Vector3) -> Vector3:
	return Vector3(p.x * 1.000256, p.y * 1.006294, p.z * 0.974048)


static func material(bucket: String) -> Material:
	if _own.has(bucket):
		return _own[bucket]
	var RV: GDScript = load("res://scripts/refined_village_a.gd")
	var RM: GDScript = load("res://scripts/refined_models.gd")
	var m: Material
	match bucket:
		"own_lava", "own_bone":
			m = LW.material(bucket)
		"own_water":
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(WATER_SHADER)
			var sm := ShaderMaterial.new()
			sm.shader = sh
			m = sm
		"own_oak_hell":
			m = HH.cond_mat(RV._mat("oak"), 1.0)
		"own_oak_holy":
			m = HH.cond_mat(RV._mat("oak"), -1.0)
		"own_stone_hell":
			m = HH.cond_mat(RV._mat("stone"), 1.0)
		"own_glow_holy":
			m = RM._glow(Color(1.0, 0.84, 0.58), 1.3)
		"own_glow_hell":
			m = RM._glow(Color(0.6, 0.95, 0.28), 1.6)
		_:
			m = RM._paint(Color.WHITE, 0.8, 0.0)
	_own[bucket] = m
	return m


static func _colors(hv: bool, look: int) -> Dictionary:
	if hv:
		return {
			"white": Color(0.96, 0.96, 0.94),
			"petal": Color(0.99, 0.98, 0.95),
			"cream": Color(0.98, 0.9, 0.62),
			"yolk": Color(0.96, 0.76, 0.22),
			"leaf": Color(0.25, 0.48, 0.21),
			"leaf2": Color(0.36, 0.58, 0.27),
			"soil": Color(0.28, 0.2, 0.14),
			"clay": [Color(0.74, 0.44, 0.3), Color(0.92, 0.9, 0.86)][look],
			"cane": Color(0.36, 0.42, 0.24),
			"metal": GOLD,
		}
	return {
		"rust": Color(0.3, 0.15, 0.08),
		"dead": Color(0.2, 0.14, 0.09),
		"dead2": Color(0.3, 0.2, 0.12),
		"bone": Color(0.72, 0.65, 0.5),
		"bird": Color(0.06, 0.06, 0.075),
		"board": [Color(0.34, 0.29, 0.24), Color(0.38, 0.32, 0.27)][look],
		"rope": Color(0.27, 0.24, 0.17),
		"shake": [Color(0.22, 0.17, 0.13), Color(0.36, 0.14, 0.1)][look],
		"stone": [Color(0.33, 0.28, 0.27, 0.2), Color(0.52, 0.2, 0.15, 0.2)][look],
		"metal": Color(0.3, 0.15, 0.08),
	}


static func build(k, hv: bool, look: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9251 + (0 if hv else 50) + look * 7
	var C := _colors(hv, look)
	if hv:
		_heaven(k, C, rng)
	else:
		_hell(k, C, rng)


# The rope's hanging run (from the drum to the bucket) goes, both themes: heaven has its chain, hell its rotten rope.
# Rope more than 14 cm off the axle is dropped (the wound coils reach 13 cm).
static func adjust(root: Node3D, hv: bool, _look: int) -> void:
	if not hv:
		LW.light(root)
	for mi in root.find_children("Rope", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if not (m.mesh is ArrayMesh):
			continue
		var key := m.mesh.get_instance_id()
		if not _ropes.has(key):
			_ropes[key] = _strip_rope(m.mesh)
		m.mesh = _ropes[key]


static func _strip_rope(src: ArrayMesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vs.size()))
		var keep := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			var ok := true
			for q in 3:
				var v: Vector3 = vs[idx[t + q]]
				# (Dec 20: the mesh's own space, the axle at AY: measured from AY * 1.006294, 1.1 cm high, the cut took
				# each coil's lowest triangles and left it open underneath)
				if Vector2(v.y - AY, v.z).length() > 0.14:
					ok = false
			if ok:
				keep.append_array([idx[t], idx[t + 1], idx[t + 2]])
		arr[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(s, src.surface_get_material(s))
	return out


# ================================================================ small parts

static func _box(k, st: SurfaceTool, c: Vector3, sz: Vector3, col: Color, bas := Basis(), ch := 0.004, grain := false) -> void:
	if grain:
		k.board(st, F(c), sz, col, bas, ch)
	else:
		k.cbox(st, F(c), sz, ch, col, bas)


static func _bar(k, st: SurfaceTool, a: Vector3, b: Vector3, r: float, col: Color, n := 8) -> void:
	k.bar(st, F(a), F(b), r, col, n)


static func _tube(k, st: SurfaceTool, pts: Array, r: float, col: Color, n := 6) -> void:
	k.tube(st, pts.map(func(p: Vector3) -> Vector3: return F(p)), r, col, n)


static func _axis(ax: Vector3) -> Basis:
	ax = ax.normalized()
	var x := ax.cross(Vector3.FORWARD if absf(ax.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, ax, x.cross(ax))


static func _nail(k, st: SurfaceTool, at: Vector3, out: Vector3, col: Color) -> void:
	var x := out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).normalized()
	k.lathe(st, [[0.0, -0.002, col], [0.008, -0.002], [0.008, 0.002], [0.0, 0.004]], 6, F(at), Callable(), Basis(x, out, x.cross(out)))


static func _leaf(k, st: SurfaceTool, root: Vector3, dir: Vector3, nrm: Vector3, len: float, wid: float, col: Color) -> void:
	dir = dir.normalized()
	var w := nrm.cross(dir).normalized()
	nrm = dir.cross(w).normalized() * signf(dir.cross(w).dot(nrm))
	var tip := root + dir * len
	var a := root + dir * len * 0.38 + w * wid * 0.5 - nrm * wid * 0.12
	var b := root + dir * len * 0.38 - w * wid * 0.5 - nrm * wid * 0.12
	# (Dec 20: the back sheet on the front's own corners, each in its own smoothing group: a closed card,
	# no open rim to see past; an offset back let rays slip past its edge onto the front's back)
	k.grp(st)
	k.tri(st, F(root), F(a), F(tip), col, nrm)
	k.tri(st, F(root), F(tip), F(b), col, nrm)
	k.grp(st)
	k.tri(st, F(root), F(a), F(tip), col.darkened(0.15), -nrm)
	k.tri(st, F(root), F(tip), F(b), col.darkened(0.15), -nrm)


# A level disc (a liquid's surface) of n sides, its middle at c.
static func _disc(k, st: SurfaceTool, c: Vector3, r: float, n: int, col: Color) -> void:
	k.grp(st)
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		k.tri(st, F(c), F(c + Vector3(cos(a0), 0, sin(a0)) * r), F(c + Vector3(cos(a1), 0, sin(a1)) * r), col, Vector3.UP)


# A point on the ring round the foot (angle a, radius r).
static func _ring(a: float, r: float, y := 0.0) -> Vector3:
	return Vector3(cos(a) * r, y, sin(a) * r)


# Angles clear of the posts' pads (on the x axis).
static func _clear(a: float) -> bool:
	var c := absf(sin(a))
	return c > 0.3


# A perching bird (dove or raven), feet at `feet`, facing `face` (level), scale sc.
static func _bird(k, feet: Vector3, face: Vector3, sc: float, col: Color, beak: Color, eye: Color, st: SurfaceTool, eye_st: SurfaceTool, leg: Color, raven := false, stoop := 0.0) -> void:
	var CH: GDScript = load("res://scripts/cloud_houses.gd")
	var f := Vector3(face.x, 0, face.z).normalized()
	var s := Vector3.UP.cross(f).normalized()
	var bf := (f * cos(0.3 - stoop) + Vector3.UP * sin(0.3 - stoop)).normalized()
	var bu := bf.cross(s).normalized()
	if bu.y < 0.0:
		bu = -bu
	var c := feet + Vector3.UP * 0.085 * sc
	CH._ell(k, st, F(c), Basis(bf, bu, s), Vector3(0.11, 0.07, 0.066) * sc, col, 7, 14)
	var head := c + f * (0.1 + stoop * 0.04) * sc + Vector3.UP * (0.075 - stoop * 0.13) * sc
	k.blob(st, F(head), Vector3.ONE * (0.05 if raven else 0.046) * sc, col, 7, 12)
	if raven:
		k.blob(st, F(head - Vector3.UP * 0.035 * sc + f * 0.005 * sc), Vector3(0.04, 0.035, 0.04) * sc, col, 5, 10, 0.3)
	k.lathe(st, [[0.0, -0.004, beak], [0.017 * sc, 0.0], [0.0, (0.085 if raven else 0.05) * sc]], 8, F(head + f * 0.034 * sc - Vector3.UP * 0.004 * sc), Callable(), _axis(f + Vector3.DOWN * ((0.18 if raven else 0.1) + stoop * 1.5)))
	for sg: float in [-1.0, 1.0]:
		k.blob(eye_st, F(head + f * 0.022 * sc + s * sg * 0.041 * sc + Vector3.UP * 0.012 * sc), Vector3.ONE * 0.0085 * sc, eye, 4, 8)
	var td := (-f * cos(0.32 + stoop * 0.5) - Vector3.UP * sin(0.32 - stoop * 0.8)).normalized()
	var tn := td.cross(s).normalized()
	CH._ell(k, st, F(c + td * 0.15 * sc), Basis(td, tn, s), Vector3(0.1, 0.012, 0.04 if not raven else 0.045) * sc, col.darkened(0.06), 4, 10)
	for sg: float in [-1.0, 1.0]:
		var wd := (bf * cos(0.25) - Vector3.UP * sin(0.25)).normalized()
		var ws := s * sg
		var wn := wd.cross(ws).normalized()
		CH._ell(k, st, F(c + ws * 0.048 * sc + Vector3.UP * 0.012 * sc - bf * 0.03 * sc), Basis(wd, wn, ws), Vector3(0.115, 0.047, 0.016) * sc, col.darkened(0.08), 5, 12)
		var hip := c - Vector3.UP * 0.05 * sc + s * sg * 0.022 * sc
		k.bar(st, F(hip), F(feet + s * sg * 0.022 * sc + Vector3.UP * 0.006), 0.0055 * sc, leg, 5)
		for t: float in [-0.5, 0.0, 0.5]:
			var td2 := (f.rotated(Vector3.UP, t) * 0.035 * sc)
			k.bar(st, F(feet + s * sg * 0.022 * sc + Vector3.UP * 0.006), F(feet + s * sg * 0.022 * sc + td2 + Vector3.UP * 0.004), 0.0035 * sc, leg, 4)


# A lantern hanging from the ridge beam over the shaft on a short chain. Heaven: brass, a soft warm light. Hell:
# rusted, hanging askew, a pane broken out, a sickly light.
static func _lantern(k, C: Dictionary, hv: bool) -> void:
	var ms: SurfaceTool = k.st("gilt") if hv else k.st("iron")
	var col: Color = C["metal"]
	var x := -0.62
	# a staple in the beam's underside, links down
	_tube(k, ms, [Vector3(x - 0.02, RB_Y + 0.01, 0), Vector3(x - 0.02, RB_Y - 0.02, 0), Vector3(x + 0.02, RB_Y - 0.02, 0), Vector3(x + 0.02, RB_Y + 0.01, 0)], 0.005, col, 5)
	var p := Vector3(x, 3.32, 0)
	_bar(k, ms, Vector3(x, RB_Y - 0.02, 0), p + Vector3(0, 0.02, 0), 0.009, col, 6)
	k.torus(ms, F(p + Vector3(0, 0.0, 0)), Vector3.BACK, 0.02, 0.005, col, 10, 4)
	var n := 2 if hv else 3
	for i in n:
		var nxt := p + Vector3(0.0 if hv else 0.006, -0.05, 0.0 if hv else 0.004)
		k.torus(ms, F((p + nxt) * 0.5), Vector3.RIGHT if i % 2 == 0 else Vector3.BACK, 0.022, 0.005, col, 10, 4)
		p = nxt
	LK.hang(k, F(p), Basis(Vector3.BACK, 0.0 if hv else 0.09), "holy" if hv else "hell")


# The roof (front slope sz +1, back -1): a point d up the slope from the eave, at x, h off the shakes.
static func _roof_pt(sz: float, d: float, x: float, h: float) -> Vector3:
	return Vector3(x, YE, sz * HALF) + Vector3(0, RS, -sz * RC) * d + Vector3(0, RC, sz * RS) * h


static func _roof_basis(sz: float, ang: float) -> Basis:
	var n := Vector3(0, RC, sz * RS)
	return Basis(n, ang) * Basis(Vector3.RIGHT, n, Vector3.RIGHT.cross(n))


# ================================================================ heaven

static func _heaven(k, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var w: SurfaceTool = k.st("own_water")
	_disc(k, w, Vector3(0, WATER_Y, 0), 0.812, 28, Color.WHITE)
	_disc(k, w, BK + Vector3(0, 0.285, 0), 0.169, 14, Color.WHITE)
	_chain(k)
	_dipper(k, C)
	_sleeves(k)
	_lantern(k, C, true)
	_bed(k, C, rng)
	_rose(k, C, rng)
	for a: float in [2.15, 3.75]:
		_coping_pot(k, _ring(a, 1.0, COP_Y + 0.004), C, rng)
	var ps: SurfaceTool = k.st("paint")
	var white: Color = C["white"]
	var pink := Color(0.86, 0.6, 0.56)
	var dark := Color(0.08, 0.06, 0.06)
	var da := 2.55
	_bird(k, _ring(da, 0.88, COP_Y + 0.004), -_ring(da, 1.0), 0.95, white, pink, dark, ps, ps, pink, false, 0.45)
	_bird(k, Vector3(0.9, RIDGE_Y, 0.0), Vector3(-0.6, 0, 0.8), 1.0, white, pink, dark, ps, ps, pink)


# The gilt chain in place of the rope's hanging run, from the drum down and up to the bucket's bail.
static func _chain(k) -> void:
	var g: SurfaceTool = k.st("gilt")
	var p0 := Vector3(0.42, AY - 0.04, -0.125)
	var p1 := Vector3(0.5, 1.3, -0.42)
	var p2 := Vector3(0.55, 1.585, -0.62)
	var path := []
	for i in 61:
		var t := i / 60.0
		path.append(p0 * (1.0 - t) * (1.0 - t) + p1 * 2.0 * (1.0 - t) * t + p2 * t * t)
	var acc := 0.0
	var n := 0
	for i in range(1, path.size()):
		var a: Vector3 = path[i - 1]
		var b: Vector3 = path[i]
		acc += a.distance_to(b)
		if acc < 0.05:
			continue
		acc = 0.0
		var tg := (b - a).normalized()
		var side := tg.cross(Vector3.UP).normalized() if absf(tg.y) < 0.95 else Vector3.RIGHT
		side = side.rotated(tg, (PI * 0.5) * (n % 2))
		_link(k, g, b, tg, side, 0.032, 0.017, 0.0065, GOLD)
		n += 1


# One oval link (centre c, long half-axis la along tg, short lb along side, wire radius r: 64 triangles). Its square
# wire is framed in the link's own plane at every point.
# (Dec 20: k.tube(closed) carried its frame round the loop and met itself twisted at the join: one link's last
# segment folded through itself, faces flipped)
static func _link(k, st: SurfaceTool, c: Vector3, tg: Vector3, side: Vector3, la: float, lb: float, r: float, col: Color) -> void:
	var nn := tg.cross(side).normalized()
	var pts := []
	var rings := []
	for q in 8:
		var ang := TAU * q / 8.0
		pts.append(c + tg * cos(ang) * la + side * sin(ang) * lb)
	for q in 8:
		var t: Vector3 = ((pts[(q + 1) % 8] as Vector3) - (pts[(q + 7) % 8] as Vector3)).normalized()
		var inp := nn.cross(t).normalized()
		var ring := []
		for j in 4:
			var a := TAU * j / 4.0
			ring.append((pts[q] as Vector3) + (inp * cos(a) + nn * sin(a)) * r)
		rings.append(ring)
	k.grp(st)
	for q in 8:
		var q1 := (q + 1) % 8
		var mid := ((pts[q] as Vector3) + (pts[q1] as Vector3)) * 0.5
		for j in 4:
			var j1 := (j + 1) % 4
			var a: Vector3 = rings[q][j]
			var b: Vector3 = rings[q1][j]
			var cc: Vector3 = rings[q1][j1]
			var d: Vector3 = rings[q][j1]
			k.quad(st, F(a), F(b), F(cc), F(d), col, (a + cc) * 0.5 - mid)


# The brass dipper: a hook in the right-hand post's front face, two links, a small cup with a handle.
static func _dipper(k, C: Dictionary) -> void:
	var g: SurfaceTool = k.st("gilt")
	var z := PH + 0.006
	_box(k, g, Vector3(PX, 1.5, z), Vector3(0.05, 0.07, 0.012), GOLD)
	_tube(k, g, [Vector3(PX, 1.5, z + 0.005), Vector3(PX, 1.5, z + 0.05), Vector3(PX, 1.53, z + 0.06)], 0.006, GOLD, 5)
	var p := Vector3(PX, 1.49, z + 0.045)
	for i in 2:
		var nxt := p + Vector3(0, -0.045, 0)
		k.torus(g, F((p + nxt) * 0.5), Vector3.RIGHT if i % 2 == 0 else Vector3.BACK, 0.02, 0.004, GOLD, 10, 4)
		p = nxt
	# the handle hangs from the last link; the cup at its foot, mouth out
	var cup := p + Vector3(0, -0.15, 0.03)
	_bar(k, g, p + Vector3(0, -0.01, 0), cup + Vector3(0, 0.035, -0.02), 0.006, GOLD, 6)
	k.lathe(g, [[0.0, 0.0, GOLD], [0.04, 0.0], [0.046, 0.06, null, true], [0.042, 0.06], [0.036, 0.008], [0.0, 0.008]], 14, F(cup + Vector3(0, -0.03, 0)), Callable(), _axis(Vector3(0, 1.0, 0.25)))


# Brass sleeves on the crank handles.
static func _sleeves(k) -> void:
	var g: SurfaceTool = k.st("gilt")
	_bar(k, g, Vector3(1.62, 1.41, 0), Vector3(1.94, 1.41, 0), 0.036, GOLD, 10)
	_bar(k, g, Vector3(-1.62, 2.09, 0), Vector3(-1.94, 2.09, 0), 0.036, GOLD, 10)
	for x: float in [1.62, 1.94, -1.62, -1.94]:
		k.torus(g, F(Vector3(x, 2.09 if x < 0.0 else 1.41, 0)), Vector3.RIGHT, 0.038, 0.006, GOLD, 12, 4)


# The bed round the foot: a ring of dark soil with white lilies and daisies, clear of the posts' pads.
static func _bed(k, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("paint")
	# (Dec 20: traced from the outside in, so it faces up: traced the other way it faced the ground)
	k.lathe(k.st("soil"), [[RO + 0.3, -0.01, C["soil"]], [RO + 0.25, 0.012], [RO + 0.12, 0.035], [RO - 0.01, 0.045]], 40, F(Vector3.ZERO))
	var n := 0
	var a := 0.0
	while a < TAU:
		if _clear(a):
			var r := RO + rng.randf_range(0.08, 0.2)
			var base := _ring(a, r, 0.03)
			var out := _ring(a, 1.0)
			if n % 3 == 0:
				_lily(k, base, rng.randf_range(0.32, 0.46), (out + Vector3.UP * 0.3).normalized(), C, rng)
			else:
				_daisies(k, base, out, C, rng)
			n += 1
		a += 0.17 + rng.randf_range(-0.04, 0.04)


# A white lily: a stem, blades round its foot, a six-lobed trumpet facing `face`, stamens.
static func _lily(k, base: Vector3, h: float, face: Vector3, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("paint")
	var top := base + Vector3.UP * h + face * h * 0.15
	_tube(k, st, [base, base + Vector3.UP * h * 0.55 + face * h * 0.04, top], 0.006, C["leaf"], 5)
	for i in 4:
		var a := rng.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		var dir := (d * 0.5 + Vector3.UP).normalized()
		_leaf(k, st, base + Vector3.UP * 0.01, dir, dir.cross(Vector3(-d.z, 0, d.x)), h * rng.randf_range(0.45, 0.65), 0.03, C["leaf"])
	var b := _axis((face + Vector3.UP * 0.2).normalized())
	var lobes := func(an: float) -> float: return absf(cos(an * 3.0))
	var p: Color = C["petal"]
	# (Dec 20: one closed lathe, up the outside from a point under the foot, over the rim and down the inside to a
	# point in the throat: the two open sheets it was let rays past their rims onto the backs)
	k.lathe(st, [[0.0, 0.0, p.darkened(0.1)], [0.006, 0.0], [0.012, 0.025], [0.022, 0.05, p], [0.04, 0.07, null, false, 0.35],
			[0.056, 0.08, null, true, 0.6], [0.052, 0.082, p.darkened(0.05), true, 0.6], [0.036, 0.072, null, false, 0.35],
			[0.02, 0.052], [0.01, 0.027], [0.0, 0.012]], 12, F(top), lobes, b)
	for i in 3:
		var an := TAU * i / 3.0
		var tip := top + b * Vector3(cos(an) * 0.014, 0.075, sin(an) * 0.014)
		k.bar(st, F(top + b * Vector3(0, 0.012, 0)), F(tip), 0.0016, C["leaf2"], 3)
		k.blob(st, F(tip), Vector3(0.004, 0.006, 0.004), Color(0.82, 0.46, 0.16), 3, 5)


# A clump of daisies: leaves at the foot, three or four flowers on stalks.
static func _daisies(k, base: Vector3, out: Vector3, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("paint")
	for i in 5:
		var a := rng.randf() * TAU
		_leaf(k, st, base + Vector3.UP * 0.005, Vector3(cos(a), 0.35, sin(a)), Vector3.UP, 0.08, 0.035, C["leaf2"].darkened(rng.randf_range(0.0, 0.15)))
	for i in 3 + (rng.randi() % 2):
		var a := rng.randf() * TAU
		var head := base + Vector3(cos(a) * 0.05, rng.randf_range(0.12, 0.2), sin(a) * 0.05) + out * 0.03
		_bar(k, st, base, head, 0.0028, C["leaf"], 3)
		var face := (out * 0.6 + Vector3.UP).normalized()
		var b := _axis(face)
		for j in 10:
			var an := TAU * j / 10.0
			_leaf(k, st, head, b * Vector3(cos(an), 0.1, sin(an)), face, 0.03, 0.012, C["petal"])
		k.blob(st, F(head + face * 0.003), Vector3(0.011, 0.007, 0.011), C["yolk"], 3, 6)


# A white rose climbing the left-hand post's front and back faces: canes up to the braces, leaves and blooms.
static func _rose(k, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("paint")
	for side: float in [1.0, -1.0]:
		for c in 2:
			var z := side * (PH + 0.022 + 0.008 * c)
			var pts := []
			var y := 0.02
			var x := -PX + (0.04 if c == 0 else -0.04)
			while y < 2.75 - c * 0.35:
				pts.append(Vector3(x + rng.randf_range(-0.035, 0.035), y, z))
				y += 0.22
			if pts.size() > 0:
				pts[0] = Vector3(-PX + 0.08 * side, 0.02, side * 0.2)
			_tube(k, st, pts, 0.008, C["cane"], 5)
			for i in range(1, pts.size()):
				var p: Vector3 = pts[i]
				var o := Vector3(0, 0, side)
				for j in 2:
					var d := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.3, 0.8), 0.4 * side).normalized()
					_leaf(k, st, p + Vector3(0, j * 0.06, 0), d, o, 0.06, 0.035, C["leaf"] if j == 0 else C["leaf2"])
				if p.y > 0.4 and (i + c) % 2 == 0:
					var bc := p + Vector3(rng.randf_range(-0.04, 0.04), 0.03, side * 0.025)
					k.blob(st, F(bc), Vector3(0.034, 0.03, 0.034), C["petal"], 5, 9, 0.22)
					k.blob(st, F(bc + o * 0.02 + Vector3.UP * 0.005), Vector3.ONE * 0.016, C["cream"], 4, 7, 0.2)


# A small pot of white flowers standing on the coping.
static func _coping_pot(k, foot: Vector3, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("paint")
	var cl: Color = C["clay"]
	Potting.kit_pot(k, "clay", [[0.0, 0.0, cl.darkened(0.12)], [0.06, 0.0], [0.072, 0.11, cl], [0.083, 0.115, null, true], [0.083, 0.14], [0.073, 0.14, null, true], [0.07, 0.125, C["soil"]], [0.0, 0.129]], 18, F(foot))
	var top := foot + Vector3(0, 0.125, 0)
	for i in 6:
		var a := TAU * i / 6.0 + rng.randf_range(-0.2, 0.2)
		_leaf(k, st, top, Vector3(cos(a), 0.6, sin(a)), Vector3.UP, 0.08, 0.04, C["leaf"].darkened(rng.randf_range(0.0, 0.15)))
	for i in 5:
		var a := TAU * i / 5.0
		var c := top + Vector3(cos(a) * 0.04, rng.randf_range(0.06, 0.1), sin(a) * 0.04)
		k.blob(st, F(c), Vector3(0.026, 0.022, 0.026), C["petal"], 5, 8, 0.25)
		k.blob(st, F(c + Vector3.UP * 0.014), Vector3.ONE * 0.01, C["cream"], 3, 6)


# ================================================================ hell

static func _hell(k, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var lava: SurfaceTool = k.st("own_lava")
	LW.bubbles(k, lava)   # (first: they set the bucket's UV2)
	_disc(k, lava, Vector3(0, TAR_Y, 0), 0.812, 28, Color.WHITE)
	_disc(k, lava, BK + Vector3(0, 0.318, 0), 0.169, 14, Color(0.9, 0.9, 0.9))
	LW.bones(k, C["bone"])
	for i in 9:   # (no lava runs down the wall any more: Ted, Dec 19, "looks like plastic or wax": its random numbers are still drawn, so nothing else moves)
		rng.randf()
	_boards(k, C, rng)
	_claws(k, C)
	_windlass_chain(k, C)
	_rotten_rope(k, C, rng)
	_fallen_bucket(k, C)
	_lantern(k, C, false)
	_dead_ring(k, C, rng)
	_bramble(k, C, rng)
	# a coping stone fallen, rubble and bones in the grass
	var sst: SurfaceTool = k.st("own_stone_hell")
	_box(k, sst, _ring(4.1, 1.5, 0.06), Vector3(0.32, 0.13, 0.42), Color(0.5, 0.48, 0.45, 0.2), Basis(Vector3.UP, 0.6) * Basis(Vector3.BACK, 0.18), 0.02)
	_rubble(k, _ring(3.95, 1.42), 0.2, C, rng, 9)
	_rubble(k, _ring(1.1, 1.45), 0.16, C, rng, 6)
	LW.grass_bones(k, _ring(2.0, 1.5), C["bone"])
	_roof_damage(k, C, rng)
	var ir: SurfaceTool = k.st("iron")
	var eye: SurfaceTool = k.st("ember")
	_bird(k, Vector3(-0.85, AY + 0.084, 0.0), Vector3(0.2, 0, 1.0), 1.15, C["bird"], Color(0.13, 0.12, 0.12), Color(1, 0.3, 0.1), ir, eye, Color(0.08, 0.07, 0.07), true, 0.35)
	_bird(k, Vector3(0.95, RIDGE_Y, 0.0), Vector3(-0.8, 0, -0.5), 1.25, C["bird"], Color(0.13, 0.12, 0.12), Color(1, 0.3, 0.1), ir, eye, Color(0.08, 0.07, 0.07), true)


# The planks that were nailed across the shaft: one still whole, one broken in two and both halves lifted from below,
# the third gone but for its two nailed ends.
static func _boards(k, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("own_oak_hell")
	var ir: SurfaceTool = k.st("iron")
	var col: Color = C["board"]
	var y := COP_Y + 0.0175
	col = col.darkened(0.35)   # (scorched from below)
	_box(k, st, Vector3(0, y, 0.64), Vector3(1.9, 0.025, 0.17), col.lightened(0.05), Basis(), 0.005, true)
	for x: float in [-0.88, -0.64, 0.64, 0.88]:
		_nail(k, ir, Vector3(x, y + 0.0125, 0.64), Vector3.UP, C["metal"])
	# the broken one: each half hinged up on its outer end
	for s: float in [-1.0, 1.0]:
		var outer := s * 1.12
		var inner := s * (0.22 if s < 0.0 else 0.5)
		var L := absf(outer - inner)
		var ang := -s * (0.32 if s < 0.0 else 0.42)
		var piv := Vector3(outer, COP_Y + 0.005, -0.12)
		var B := Basis(Vector3.BACK, ang)
		var c := piv + B * Vector3(-s * L * 0.5, 0.0125, 0)
		_box(k, st, c, Vector3(L, 0.025, 0.19), col.darkened(rng.randf_range(0.0, 0.1)), B, 0.005, true)
		# splinters at the broken end
		var e := piv + B * Vector3(-s * L, 0.0125, 0)
		for q in 4:
			var zz := -0.08 + q * 0.055
			var d := (B * Vector3(-s, rng.randf_range(-0.2, 0.25), 0)).normalized()
			k.lathe(st, [[0.012, 0.0, col.lightened(0.15)], [0.0, rng.randf_range(0.04, 0.09)]], 4, F(e + Vector3(0, 0, zz)), Callable(), _axis(d))
		_nail(k, ir, piv + B * Vector3(-s * 0.06, 0.025, 0.05), B * Vector3.UP, C["metal"])
		_nail(k, ir, piv + B * Vector3(-s * 0.06, 0.025, -0.05), B * Vector3.UP, C["metal"])
	# the stubs of the third
	for s: Array in [[-0.8, -0.6], [0.84, 1.03]]:
		var x0: float = s[0]
		var x1: float = s[1]
		_box(k, st, Vector3((x0 + x1) * 0.5, y + 0.001, -0.72), Vector3(absf(x1 - x0), 0.025, 0.18), col.darkened(0.15), Basis(Vector3.UP, 0.04), 0.005, true)
		var inner := x0 if absf(x0) < absf(x1) else x1
		for q in 3:
			k.lathe(st, [[0.012, 0.0, col.lightened(0.1)], [0.0, 0.06]], 4, F(Vector3(inner, y, -0.78 + q * 0.06)), Callable(), _axis(Vector3(-signf(inner), 0.15, 0)))
		_nail(k, ir, Vector3((x0 + x1) * 0.5, y + 0.0135, -0.72), Vector3.UP, C["metal"])


# Claw marks scored across the coping where the planks broke.
static func _claws(k, C: Dictionary) -> void:
	var st: SurfaceTool = k.st("paint")
	var a := 3.3
	for i in 4:
		var aa := a + i * 0.045
		var p0 := _ring(aa, COP_I + 0.03, COP_Y + 0.0035)
		var p1 := _ring(aa + 0.06, COP_I + 0.3, COP_Y + 0.0035)
		var d := p1 - p0
		k.cbox(st, F((p0 + p1) * 0.5), Vector3(d.length(), 0.003, 0.012), 0.001, Color(0.08, 0.06, 0.05), Basis(Vector3.UP, -atan2(d.z, d.x)))


# The windlass chained: two turns of rusted chain round the drum, run across to a padlock on the right-hand post.
static func _windlass_chain(k, C: Dictionary) -> void:
	var ir: SurfaceTool = k.st("iron")
	var col: Color = C["metal"]
	for x: float in [-0.22, 0.12]:
		var pts := []
		for i in 21:
			var a := TAU * i / 20.0
			pts.append(Vector3(x + 0.08 * i / 20.0, AY + sin(a) * 0.15, cos(a) * 0.15))
		_chain_links(k, ir, pts, col)
	_chain_links(k, ir, [Vector3(0.2, AY - 0.15, 0.0), Vector3(0.55, AY - 0.26, 0.08), Vector3(0.95, AY - 0.3, 0.12), Vector3(PX - 0.06, 1.44, PH + 0.04)], col)
	# the padlock on a staple in the post
	var pl := Vector3(PX, 1.38, PH + 0.05)
	_tube(k, ir, [Vector3(PX - 0.02, 1.45, PH - 0.005), Vector3(PX - 0.02, 1.45, PH + 0.03), Vector3(PX + 0.02, 1.45, PH + 0.03), Vector3(PX + 0.02, 1.45, PH - 0.005)], 0.006, col, 5)
	k.torus(ir, F(pl + Vector3(0, 0.05, 0)), Vector3.BACK, 0.025, 0.007, col, 12, 4)
	_box(k, ir, pl, Vector3(0.07, 0.07, 0.03), col.darkened(0.15), Basis(), 0.006)
	_box(k, k.st("paint"), pl + Vector3(0, -0.01, 0.0155), Vector3(0.008, 0.018, 0.002), Color(0.02, 0.02, 0.02), Basis(), 0.0005)


static func _chain_links(k, ir: SurfaceTool, path: Array, col: Color) -> void:
	var pts := []
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		var n := maxi(1, int(a.distance_to(b) / 0.045))
		for j in n:
			pts.append(a.lerp(b, float(j) / n))
	pts.append(path[-1])
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := (b - a).normalized()
		var side := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var ax := side if i % 2 == 0 else d.cross(side)
		k.torus(ir, F((a + b) * 0.5), ax, 0.02, 0.006, col.darkened(0.1 * (i % 2)), 8, 4)


# The rotten rope: down from the drum into the tar, frayed where it thins; a second snapped end hanging short.
static func _rotten_rope(k, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("paint")
	var col: Color = C["rope"]
	_tube(k, st, [Vector3(0.3, AY - 0.12, -0.04), Vector3(0.3, 1.4, -0.06), Vector3(0.295, 1.24, -0.065)], 0.013, col, 7)
	# (burnt through above the lava: a charred end, an ember on it)
	_tube(k, st, [Vector3(0.295, 1.245, -0.065), Vector3(0.293, 1.19, -0.067), Vector3(0.288, 1.15, -0.066)], 0.0115, Color(0.05, 0.04, 0.035), 6)
	k.blob(k.st("ember"), F(Vector3(0.288, 1.148, -0.066)), Vector3(0.009, 0.008, 0.009), Color.WHITE, 3, 6)
	_tube(k, st, [Vector3(-0.32, AY - 0.12, 0.03), Vector3(-0.33, 1.45, 0.05), Vector3(-0.34, 1.33, 0.06)], 0.012, col.darkened(0.1), 7)
	var e := Vector3(-0.34, 1.33, 0.06)
	for i in 6:
		var a := TAU * i / 6.0
		var d := Vector3(cos(a) * 0.4, -1.0, sin(a) * 0.4).normalized()
		_tube(k, st, [e + Vector3(0, 0.02, 0), e + d * 0.04, e + d * rng.randf_range(0.07, 0.11) + Vector3(cos(a), 0, sin(a)) * 0.02], 0.003, col.lightened(0.08), 3)


# A rusted bucket lying on its side in the grass, tar spilled from its mouth.
static func _fallen_bucket(k, C: Dictionary) -> void:
	var c := Vector3(-0.55, 0.0, 1.5)
	var ax := Vector3(0.85, 0.0, 0.5).normalized()
	var b := _axis(ax)
	var st: SurfaceTool = k.st("own_oak_hell")
	var ir: SurfaceTool = k.st("iron")
	var col: Color = C["board"]
	var foot := c + Vector3(0, 0.19, 0) - ax * 0.17
	k.lathe(st, [[0.0, 0.0, col.darkened(0.1)], [0.19, 0.0], [0.17, 0.32, col], [0.155, 0.32, null, true], [0.17, 0.03], [0.0, 0.03]], 14, F(foot), Callable(), b)
	for t: float in [0.06, 0.27]:
		k.torus(ir, F(foot + ax * 0.32 * t / 0.32), ax, 0.19 - 0.02 * t / 0.32 + 0.006, 0.007, C["metal"], 18, 4)
	var mouth := foot + ax * 0.33 + Vector3(0, -0.14, 0)
	k.blob(k.st("own_lava"), F(mouth + ax * 0.16 + Vector3(0, -0.04, 0)), Vector3(0.22, 0.03, 0.16), Color(0.5, 0.5, 0.5), 4, 18)


# Dead stalks and thistles round the foot, where the flowers would be.
static func _dead_ring(k, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("paint")
	var a := 0.0
	var n := 0
	while a < TAU:
		if _clear(a):
			var base := _ring(a, RO + rng.randf_range(0.06, 0.2), 0.0)
			var out := _ring(a, 1.0)
			for i in 4:
				var d := (Vector3.UP + out * rng.randf_range(0.0, 0.8) + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))).normalized()
				var h := rng.randf_range(0.15, 0.4)
				var mid := base + d * h * 0.6
				var tip := mid + (d + out * rng.randf_range(0.3, 1.2) - Vector3.UP * rng.randf_range(0.2, 1.2)).normalized() * h * 0.45
				_tube(k, st, [base, mid, tip], 0.0035, C["dead"] if i % 2 == 0 else C["dead2"], 3)
			if n % 3 == 1:
				# a thistle: a tall stalk, a spiny dead head
				var head := base + Vector3(0, rng.randf_range(0.35, 0.5), 0) + out * 0.05
				_bar(k, st, base, head, 0.005, C["dead2"], 4)
				k.blob(st, F(head), Vector3(0.03, 0.035, 0.03), Color(0.25, 0.2, 0.16), 4, 7)
				for j in 8:
					var an := TAU * j / 8.0
					var dd := Vector3(cos(an), 0.5 + 0.3 * (j % 2), sin(an)).normalized()
					k.lathe(st, [[0.004, 0.0, Color(0.3, 0.25, 0.2)], [0.0, 0.035]], 3, F(head + dd * 0.02), Callable(), _axis(dd))
				for j in 3:
					var an := rng.randf() * TAU
					_leaf(k, st, base + Vector3(0, 0.08 + 0.08 * j, 0), Vector3(cos(an), -0.3, sin(an)), Vector3.UP, 0.08, 0.03, C["dead"])
			n += 1
		a += 0.34 + rng.randf_range(-0.06, 0.06)


# A dead bramble on the left-hand post, black canes with thorns wandering up both faces.
static func _bramble(k, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("paint")
	var col := Color(0.2, 0.16, 0.14)
	for side: float in [1.0, -1.0]:
		var pts := []
		var y := 0.02
		var x := -PX
		while y < 2.2 + side * 0.25:
			pts.append(Vector3(x + rng.randf_range(-0.05, 0.05), y, side * (PH + 0.024)))
			y += 0.2
		pts[0] = Vector3(-PX + 0.1, 0.02, side * 0.22)
		pts.append(Vector3(x + 0.12, y - 0.05, side * (PH + 0.05)))
		pts.append(Vector3(x + 0.2, y - 0.28, side * (PH + 0.09)))
		_tube(k, st, pts, 0.008, col, 5)
		for i in range(1, pts.size() - 1):
			var p: Vector3 = pts[i]
			var t := ((pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)).normalized()
			for q in 2:
				var nrm := Vector3(rng.randf_range(-1.0, 1.0), 0, side).normalized()
				k.lathe(st, [[0.003, 0.0, col], [0.0, 0.016]], 4, F(p + t * 0.04 * q + nrm * 0.005), Callable(), _axis(nrm + t * 0.4))
			if rng.randf() < 0.25:
				_leaf(k, st, p, Vector3(rng.randf_range(-0.6, 0.6), -1.0, side * 0.3), Vector3(0, 0.2, side), 0.05, 0.028, C["dead2"])


static func _rubble(k, c: Vector3, r: float, C: Dictionary, rng: RandomNumberGenerator, n: int) -> void:
	var st: SurfaceTool = k.st("own_stone_hell")
	for i in n:
		var a := rng.randf() * TAU
		var dd := rng.randf_range(0.0, r)
		var s := rng.randf_range(0.06, 0.12) * (1.0 - dd / r * 0.4)
		var p := c + Vector3(cos(a) * dd, s * 0.45 + (r - dd) * 0.2, sin(a) * dd)
		k.blob(st, F(p), Vector3(s * 1.2, s * 0.8, s), C["stone"] * Color(rng.randf_range(0.8, 1.1), rng.randf_range(0.8, 1.1), rng.randf_range(0.8, 1.1), 1.0), 6, 12, 0.25)


# The roof: shakes slipped askew and gaps where they are gone, a few fallen in the grass under the eaves.
static func _roof_damage(k, C: Dictionary, rng: RandomNumberGenerator) -> void:
	var st: SurfaceTool = k.st("paint")
	var sh: Color = C["shake"]
	for h: Array in [[1.0, 1.1, -0.6], [-1.0, 1.6, 0.7], [1.0, 2.2, 0.9], [-1.0, 0.6, -1.0]]:
		var sz: float = h[0]
		var d0: float = h[1]
		var x0: float = h[2]
		var n := 9
		var rim := []
		for i in n:
			var a := TAU * i / n
			rim.append(Vector2(sin(a) * 0.2 * rng.randf_range(0.6, 1.0), cos(a) * 0.16 * rng.randf_range(0.6, 1.0)))
		var c := F(_roof_pt(sz, d0, x0, 0.016))
		var nrm := Vector3(0, RC, sz * RS)
		for i in n:
			var p: Vector2 = rim[i]
			var q: Vector2 = rim[(i + 1) % n]
			k.tri(st, c, F(_roof_pt(sz, d0 + p.y, x0 + p.x, 0.016)), F(_roof_pt(sz, d0 + q.y, x0 + q.x, 0.016)), Color(0.02, 0.016, 0.014), nrm)
		# a batten across the gap
		_box(k, k.st("own_oak_hell"), _roof_pt(sz, d0 + 0.02, x0, 0.024), Vector3(0.44, 0.02, 0.04), Color(0.35, 0.26, 0.18), _roof_basis(sz, 0.0), 0.003, true)
	for s: Array in [[1.0, 0.5, 1.2, 0.4], [1.0, 1.7, -1.3, -0.3], [-1.0, 2.0, 0.3, 0.5], [-1.0, 0.9, 1.4, -0.6], [1.0, 0.35, 0.1, 0.25]]:
		_box(k, st, _roof_pt(float(s[0]), float(s[1]), float(s[2]), 0.03), Vector3(0.13, 0.014, 0.32), sh.lightened(rng.randf_range(0.0, 0.15)), _roof_basis(float(s[0]), float(s[3])), 0.002)
	var i := 0
	for p: Array in [[-0.9, 2.05], [0.4, 2.25], [1.2, -2.0], [-0.3, -2.3], [1.5, 1.9]]:
		_box(k, st, Vector3(p[0], 0.011 + 0.004 * i, p[1]), Vector3(0.13, 0.014, 0.32), sh.darkened(rng.randf_range(0.0, 0.2)), Basis(Vector3.UP, rng.randf() * TAU), 0.002)
		i += 1
