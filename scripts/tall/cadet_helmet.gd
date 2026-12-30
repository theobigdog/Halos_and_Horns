# The Oddest Cadet's helmet (cadet_angel.gd, cadet_demon.gd; cadet_look.gd has both palettes): no face to see, only what
# the instrument plays on its glass.
#   - a round globe in the suit's color with panel seams and three painted stripes over the top, on a padded rim;
#   - at each ear a walnut cheek plate (the demon's: plum lacquer) with a big fluted knob in metal, a lit ring round its cap;
#     a stubby antenna behind his left one, a glowing patch cable from his right one to the graphite box on the back, where
#     a row of step lights runs. Nothing stands on the top: halos and horns sit there (hull());
#   - a big dark visor in a metal rim, bulged, a made-up room of soft lamps mirrored in it. On it a scope's line drifts, and
#     nearly half of the time the line bends into a smile with two eyes over it (VISOR_SHADER). The demon's wave is clipped
#     square, its smile a jagged grin under two slanted bars, and its rim dips over the brow and has a bent edge;
#   - the neck seal: soft rubber bellows from inside his collar up into the rim, so no skin shows on any set's collar. Its
#     foot rides the chest as his skin does and its top the head, each ring turning as one.
# Model space at rest (tall_kit.gd: +Z his front, +X his left). Two meshes: Cadet_Helmet (SHADER) and Cadet_Visor.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const L = preload("res://scripts/tall/cadet_look.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")

const C := Vector3(0, 2.13, 0.015)     # the globe's middle
const R := 0.186

# Part ids (CUSTOM0.w)
const P_SHELL := 0.0     # UV (round the visor 0..1, meters from its edge)
const P_BEZEL := 1.0     # UV (round it 0..1, across it 0 at the glass .. 1)
const P_PAD := 2.0       # the padded rim: UV (round 0..1, round its section 0..1)
const P_WOOD := 3.0      # a cheek plate: UV its own meters, COLOR.r 1 on top .. 0 at its foot
const P_METAL := 4.0     # COLOR.r a shade
const P_RUBBER := 5.0    # COLOR.r 1 on a ring's ridge .. 0 in the fold
const P_BOX := 6.0       # the box on the back: UV its own meters, COLOR.r as the wood's
const P_CABLE := 7.0     # UV.y along it
const P_LAMP := 8.0      # a small light

# The visor's outline: half its width and its height up and down from its middle (radians round the globe).
const V_EL := 0.05
const V_AZ := 1.07
const V_UP := 0.72
const V_DOWN := 0.64
const V_POW := 2.5
const V_R := 0.1835            # the glass at its edge (under the rim)
const V_BULGE := 0.0145        # and how much further out its middle is

const EAR_AZ := 1.69           # the knobs' place: a touch behind his ears
const EAR_EL := -0.03
const PLATE := Vector2(0.055, 0.064)
const PLATE_H := 0.011
const BOX_EL := -0.34
const BOX := Vector2(0.079, 0.04)
const BOX_H := 0.012

const PAD_Y := 1.977
const PAD_R := 0.1165
const PAD_T := 0.0195

static var _cache := {}


# ================================================================ the contract

static func add(sk: Skeleton3D, variant: String) -> void:
	var mats := materials(variant)
	K.put(sk, "Cadet_Helmet", _shell_mesh(variant), mats[0])
	K.put(sk, "Cadet_Visor", _visor_mesh(variant), mats[1])


static func materials(variant: String) -> Array:
	var p := L.params(variant)
	var demon := variant == "demon"
	var shell := p.duplicate()
	shell["worn"] = 1.0 if demon else 0.3
	shell["gloss"] = 0.8 if demon else 0.35
	shell["pad_col"] = (L.hex(variant, "panel_hi") if demon else L.hex(variant, "suit").lerp(L.hex(variant, "suit_shade"), 0.3)).linear_to_srgb()
	var glass := {"overdrive": 1.0 if demon else 0.0}
	for k: String in ["glass_col", "light_col", "light2_col", "light3_col"]:
		glass[k] = p[k]
	return [K.material("cadet_helmet", SHADER.replace("$LOOK", L.UNIFORMS + L.WAVE), shell),
			K.material("cadet_visor", VISOR_SHADER.replace("$WAVE", L.WAVE), glass)]


# The globe alone, from the padded rim up, in head-bone space (crowns fit to it; the knobs and the antenna are left out).
static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for i in 15:
		var el := lerpf(-0.95, PI * 0.5, i / 14.0)
		for j in 28:
			out.append(to_bone * (C + _dir(TAU * j / 28.0, el) * (R + 0.001)))
	_cache["hull"] = out
	return out


# The box on the back stands out behind hull(): a disc behind the head hangs this much further back (Characters.tilt_crown).
static func crown_behind() -> float:
	return 0.012


# ================================================================ small tools

# az round from his front toward his left, el up.
static func _dir(az: float, el: float) -> Vector3:
	return Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el))


static func _g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# A point `h` over the globe, u and v meters from `mid` along the globe (v up, u to the right of someone looking at it).
static func _on(mid: Vector3, uv: Vector2, h: float) -> Vector3:
	var ex := Vector3.UP.cross(mid).normalized()
	var ey := mid.cross(ex)
	var l := uv.length()
	if l < 1e-6:
		return C + mid * (R + h)
	var a := l / R
	return C + (mid * cos(a) + (ex * uv.x + ey * uv.y) / l * sin(a)) * (R + h)


# The visor's outline (az, el from its middle) at `a` round it, 0 his left, PI / 2 the top.
static func _outline(a: float, demon: bool) -> Vector2:
	var c := cos(a)
	var s := sin(a)
	var k := pow(pow(absf(c), V_POW) + pow(absf(s), V_POW), -1.0 / V_POW)
	var q := Vector2(c * k * V_AZ, s * k * (V_UP if s > 0.0 else V_DOWN))
	if demon and s > 0.0:     # a frown: the rim dips over his brow
		q.y -= 0.17 * _g(q.x, 0.4)
	return q


static func _edge_dir(a: float, demon: bool) -> Vector3:
	var q := _outline(a, demon)
	return _dir(q.x, V_EL + q.y)


# Rows of points as a grid with a color each: [[point, uv, shade], ...] a row.
static func _sheet(b, rows: Array, out: Callable, wrap: bool) -> void:
	var base: int = b.v.size()
	var n: int = rows[0].size()
	for row: Array in rows:
		for e: Array in row:
			b.cur_col = Color(e[2], 0.0, 0.0, 1.0)
			b.add(e[0], e[1])
	for i in rows.size() - 1:
		for j in (n if wrap else n - 1):
			var j2 := (j + 1) % n
			var a := base + i * n + j
			var d := base + (i + 1) * n + j
			var bb := base + i * n + j2
			var c := base + (i + 1) * n + j2
			var o: Vector3 = out.call((b.v[a] + b.v[c]) * 0.5)
			b.tri(a, bb, c, o)
			b.tri(a, c, d, o)


# A turned piece: prof rows [radius, height, shade] along `axis` from `at`; every other corner stands `flute` further in on
# rows f0 to f1.
static func _turned(b, at: Vector3, axis: Vector3, prof: Array, segs: int, flute := 0.0, f0 := 0, f1 := -1) -> void:
	var ax := axis.normalized()
	var xa := (Vector3.UP - ax * ax.y).normalized() if absf(ax.y) < 0.95 else Vector3.RIGHT
	var ya := ax.cross(xa)
	var base: int = b.v.size()
	for i in prof.size():
		b.cur_col = Color(prof[i][2], 0.0, 0.0, 1.0)
		for j in segs:
			var a := TAU * j / segs
			var r: float = prof[i][0]
			if i >= f0 and i <= f1 and j % 2 == 1:
				r -= flute
			b.add(at + ax * float(prof[i][1]) + (xa * cos(a) + ya * sin(a)) * r, Vector2(cos(a), sin(a)) * r)
	for i in prof.size() - 1:
		var dr: float = prof[i + 1][0] - prof[i][0]
		var dh: float = prof[i + 1][1] - prof[i][1]
		for j in segs:
			var j2 := (j + 1) % segs
			var a := TAU * (j + 0.5) / segs
			var o := (xa * cos(a) + ya * sin(a)) * dh - ax * dr
			var p := base + i * segs
			b.tri(p + j, p + j2, p + segs + j2, o)
			b.tri(p + j, p + segs + j2, p + segs + j, o)


# ================================================================ the visor

static func _visor_mesh(variant: String) -> ArrayMesh:
	var key := "visor_" + variant
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color.WHITE, 0.0)
	var rows := []
	for i in 9:
		var t := sin(i / 8.0 * PI * 0.5) * 1.015
		var row := []
		for j in 48:
			var q := _outline(TAU * j / 48.0, variant == "demon") * t
			row.append([C + _dir(q.x, V_EL + q.y) * (V_R + V_BULGE * maxf(1.0 - t * t, 0.0)), q * R, 1.0])
		rows.append(row)
	_sheet(b, rows, func(p: Vector3) -> Vector3: return p - C, true)
	_cache[key] = b.commit()
	return _cache[key]


# ================================================================ the shell and everything on it

static func _shell_mesh(variant: String) -> ArrayMesh:
	var key := "shell_" + variant
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(K.HEAD)
	_globe(b, variant == "demon")
	_bezel(b, variant == "demon")
	_pad(b)
	for side: float in [1.0, -1.0]:
		_ear(b, side)
	_box(b)
	_antenna(b)
	_cable(b)
	_seal(b)
	_cache[key] = b.commit()
	return _cache[key]


# From the visor's edge round to the back, nothing where the padded rim and the neck are.
static func _globe(b, demon: bool) -> void:
	b.group()
	b.paint(Color.WHITE, P_SHELL)
	var mid := _dir(0.0, V_EL)
	var n := 56
	var rows := 18
	var base: int = b.v.size()
	for i in rows + 1:
		for j in n + 1:
			var e := _edge_dir(TAU * j / n, demon)
			var a0 := acos(clampf(e.dot(mid), -1.0, 1.0))
			var side := (e - mid * cos(a0)).normalized()
			var a := lerpf(a0, PI, float(i) / rows)
			b.add(C + (mid * cos(a) + side * sin(a)) * R, Vector2(float(j) / n, (a - a0) * R))
	for i in rows:
		for j in n:
			var q := [base + i * (n + 1) + j, base + i * (n + 1) + j + 1, base + (i + 1) * (n + 1) + j + 1, base + (i + 1) * (n + 1) + j]
			var hidden := true
			for k: int in q:
				var p: Vector3 = b.v[k]
				hidden = hidden and p.y < PAD_Y and Vector2(p.x, p.z - C.z).length() < PAD_R
			if hidden:
				continue
			var o: Vector3 = (b.v[q[0]] as Vector3) + b.v[q[2]] - C * 2.0
			b.tri(q[0], q[1], q[2], o)
			b.tri(q[0], q[2], q[3], o)


# The visor's metal rim: its section swept round the outline (the first two rows are the gasket against the glass).
static func _bezel(b, demon: bool) -> void:
	b.group()
	b.paint(Color.WHITE, P_BEZEL)
	var mid := _dir(0.0, V_EL)
	var sec := [Vector2(-0.0105, -0.005), Vector2(-0.0105, 0.0035), Vector2(-0.0065, 0.0088), Vector2(0.001, 0.0108), Vector2(0.008, 0.0092),
			Vector2(0.0125, 0.004), Vector2(0.0135, -0.002)]
	var n := 60
	var rows := []
	for i in sec.size():
		rows.append([])
	for j in n + 1:
		var a := TAU * j / n
		var d := _edge_dir(a, demon)
		var tg := (_edge_dir(a + 0.01, demon) - _edge_dir(a - 0.01, demon)).normalized()
		var out := d.cross(tg).normalized()
		if out.dot(d - mid) < 0.0:
			out = -out
		# (the demon's has been knocked in at one corner)
		var dent := 0.011 * _g(a - 0.66, 0.13) if demon else 0.0
		for i in sec.size():
			var s: Vector2 = sec[i]
			rows[i].append([C + d * (R + s.y - dent * 0.25 * smoothstep(0.0, 0.0088, s.y)) - out * dent * 0.75 + out * s.x, Vector2(float(j) / n, i / 6.0), 1.0 - dent * 50.0])
	_sheet(b, rows, func(p: Vector3) -> Vector3: return p - C, false)


# The padded rim the globe sits on: a ring of soft puffs.
static func _pad(b) -> void:
	b.group()
	b.paint(Color.WHITE, P_PAD)
	var n := 48
	var c := Vector3(0.0, PAD_Y, 0.004)
	var rows := []
	for i in 9:
		var s := TAU * i / 8.0
		var row := []
		for j in n + 1:
			var a := TAU * j / n
			var puff := 1.0 - 0.09 * pow(absf(cos(a * 8.0)), 4.0)
			var out := Vector3(cos(a), 0.0, sin(a))
			row.append([c + out * (PAD_R + cos(s) * PAD_T * puff) + Vector3.UP * sin(s) * PAD_T * puff, Vector2(float(j) / n, i / 8.0), puff])
		rows.append(row)
	_sheet(b, rows, func(p: Vector3) -> Vector3:
		var o := Vector3(p.x - c.x, 0.0, p.z - c.z).normalized()
		return p - (c + o * PAD_R), false)


# A raised plate on the globe, its corners round: rings from its middle out, over the edge and down.
static func _plate(b, part: float, mid: Vector3, half: Vector2, h: float, turn: float, power: float) -> void:
	b.group()
	b.paint(Color.WHITE, part)
	var prof := [[0.0, h], [0.55, h], [0.9, h], [0.97, h * 0.86], [1.0, h * 0.55], [1.0, -0.002]]
	var rows := []
	for e: Array in prof:
		var row := []
		for j in 28:
			var a := TAU * j / 28.0
			var k := pow(pow(absf(cos(a)), power) + pow(absf(sin(a)), power), -1.0 / power)
			var q := Vector2(cos(a) * half.x, sin(a) * half.y) * k * float(e[0])
			row.append([_on(mid, q.rotated(turn), float(e[1])), q, clampf(float(e[1]) / h, 0.0, 1.0)])
		rows.append(row)
	_sheet(b, rows, func(p: Vector3) -> Vector3: return p - C + (p - (C + mid * R)) * 2.0, true)


static func _ear_dir(side: float) -> Vector3:
	return _dir(EAR_AZ * side, EAR_EL)


static func _ear(b, side: float) -> void:
	var d := _ear_dir(side)
	_plate(b, P_WOOD, d, PLATE, PLATE_H, 0.14 * side, 3.4)
	# the knob: a flat skirt, the fluted grip, a cap with a lit ring sunk in it
	var at := C + d * (R + PLATE_H - 0.002)
	b.group()
	b.paint(Color(1, 0, 0), P_METAL)
	_turned(b, at, d, [[0.0445, -0.007, 0.2], [0.0445, 0.005, 0.5], [0.0415, 0.0078, 0.75], [0.0375, 0.008, 0.2]], 28)
	b.group()
	_turned(b, at, d, [[0.0368, 0.006, 0.3], [0.036, 0.0235, 0.8], [0.0325, 0.028, 1.0], [0.0225, 0.0288, 0.9]], 28, 0.0032, 0, 1)
	b.group()
	b.paint(Color(0, 0, 0), P_LAMP)
	_turned(b, at, d, [[0.0228, 0.0286, 0.0], [0.0205, 0.0268, 0.0], [0.0182, 0.0282, 0.0]], 28)
	b.group()
	b.paint(Color(1, 0, 0), P_METAL)
	_turned(b, at, d, [[0.0184, 0.028, 0.6], [0.0165, 0.0318, 1.0], [0.009, 0.0342, 1.0], [0.0004, 0.0348, 1.0]], 28)


static func _box(b) -> void:
	_plate(b, P_BOX, _dir(PI, BOX_EL), BOX, BOX_H, 0.0, 5.0)


# A stub of rubber on a metal foot behind his left knob, a small light at its tip.
static func _antenna(b) -> void:
	var foot := _on(_ear_dir(1.0), Vector2(0.041, 0.047).rotated(0.14), PLATE_H - 0.002)
	var up := Vector3(0.3, 1.0, -0.34).normalized()
	b.group()
	b.paint(Color(1, 0, 0), P_METAL)
	_turned(b, foot, up, [[0.011, -0.008, 0.3], [0.011, 0.007, 0.8], [0.0085, 0.0105, 1.0], [0.0066, 0.0108, 0.5]], 12)
	b.group()
	b.paint(Color(1, 0, 0), P_RUBBER)
	_turned(b, foot, up, [[0.0068, 0.01, 0.4], [0.0062, 0.036, 0.8], [0.0054, 0.062, 1.0]], 10)
	b.group()
	b.paint(Color(0, 0, 0), P_LAMP)
	_turned(b, foot, up, [[0.0054, 0.0615, 0.0], [0.0082, 0.066, 0.0], [0.0082, 0.0715, 0.0], [0.0052, 0.0765, 0.0], [0.0003, 0.078, 0.0]], 10)


# The patch cable: out of his right cheek plate, round the back of the globe into the box's side.
static func _cable(b) -> void:
	var e := _ear_dir(-1.0)
	var x := _dir(PI, BOX_EL)
	var p0 := _on(e, Vector2(-0.038, -0.044).rotated(-0.14), PLATE_H - 0.002)
	var p5 := _on(x, Vector2(BOX.x + 0.001, 0.004), BOX_H * 0.45)
	var n0 := (p0 - C).normalized()
	var s5 := Vector3.UP.cross(x).normalized()
	var pts := [p0 + n0 * 0.012, p0 + n0 * 0.026 + Vector3(0, -0.004, -0.008)]
	for k in 3:
		var t := (k + 1) / 4.0
		var m := (p0 - C).normalized().slerp((p5 + s5 * 0.02 - C).normalized(), t)
		m = (m + Vector3.DOWN * 0.2 * sin(PI * t)).normalized()
		pts.append(C + m * (R + lerpf(0.027, 0.013, t)))
	pts.append_array([p5 + s5 * 0.026, p5 + s5 * 0.012])
	b.group()
	b.paint(Color(1, 0, 0), P_CABLE)
	b.round_tube(K.spline(pts, 18), Vector3.UP, 6, func(_t: float) -> float: return 0.0052, false)
	for q: Array in [[p0, n0], [p5, s5]]:
		b.group()
		b.paint(Color(1, 0, 0), P_METAL)
		_turned(b, q[0], q[1], [[0.0105, -0.003, 0.3], [0.0105, 0.003, 0.7], [0.0082, 0.0045, 0.9], [0.0082, 0.0145, 1.0], [0.005, 0.0165, 0.6]], 10)


# ================================================================ the neck

const SEAL_Y0 := 1.9225        # the cuff ends in the first fold here
const SEAL_Y1 := 1.9685        # and the last ring is up inside the padded rim here
const SEAL_RINGS := 3


# How far his skin is from the middle of his neck at height y, toward `a` (0 his left, PI / 2 his front).
static func _skin_r(y: float, a: float) -> float:
	var zc := M.neck_zc(y)
	var t := a
	var p := Vector3.ZERO
	for k in 5:
		p = M.torso_point(y, t)
		t += wrapf(a - atan2(p.z - zc, p.x), -PI, PI)
	return Vector2(p.x, p.z - zc).length()


# The cuff's edge toward `a`: down where his neck runs out into the chest and the shoulders.
static func _cuff_y(a: float) -> float:
	var y := 1.884
	while y < 1.916 and _skin_r(y, a) > 0.1022:
		y += 0.0005
	return y


# At its foot it moves as his skin does there, at its top as the head.
static func _seal_weights(p: Vector3) -> Dictionary:
	var h := smoothstep(1.908, SEAL_Y1 - 0.004, p.y)
	var w := M.body_weights(p)
	var out := {}
	for k in w:
		out[k] = float(w[k]) * (1.0 - h)
	out["head"] = float(out.get("head", 0.0)) + h
	return M._top4(out)


# A smooth cuff lying on his skin, then the bellows. No wider than 0.105 under y 1.94: the suit's ring stands round it.
static func _seal(b) -> void:
	b.group()
	b.paint(Color.WHITE, P_RUBBER)
	b.use(_seal_weights)
	var n := 32
	var edge := []
	for j in n:
		edge.append(_cuff_y(TAU * j / n))
	for k in 3:     # (evened out round him)
		edge = range(n).map(func(j: int) -> float: return maxf(0.25 * edge[j - 1] + 0.5 * edge[j] + 0.25 * edge[(j + 1) % n], _cuff_y(TAU * j / n)))
	var cols := []
	for j in n:
		var a := TAU * j / n
		var foot: float = edge[j]
		var col := [[foot - 0.001, _skin_r(foot, a) - 0.003, 0.3], [foot, _skin_r(foot, a) + 0.0024, 0.7]]
		for i in 4:
			var t := (i + 1) / 4.0
			var y := lerpf(foot, SEAL_Y0, t)
			col.append([y, maxf(_skin_r(y, a) + 0.003, lerpf(0.1035, 0.0965, pow(t, 3.0))), lerpf(0.95, 0.15, pow(t, 4.0))])
		for i in SEAL_RINGS * 4:
			var t := (i + 1) / (SEAL_RINGS * 4.0)
			var up := pow(absf(sin(PI * t * SEAL_RINGS)), 0.75)
			col.append([lerpf(SEAL_Y0, SEAL_Y1, t), lerpf(0.0955, 0.105, up), up])
		col.append([SEAL_Y1 + 0.006, 0.114, 0.0])      # (out into the pad: no light through from below)
		cols.append(col)
	var rows := []
	for i in cols[0].size():
		var row := []
		for j in n:
			var e: Array = cols[j][i]
			var a := TAU * j / n
			row.append([Vector3(cos(a) * float(e[1]), e[0], sin(a) * float(e[1]) + M.neck_zc(e[0])), Vector2(float(j) / n, e[0]), e[2]])
		rows.append(row)
	_sheet(b, rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), true)
	b.use(K.HEAD)


# ================================================================ the shaders

const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
$LOOK
uniform float worn = 0.3;
uniform float gloss = 0.35;
uniform vec3 pad_col;
varying flat float part;
varying vec3 rp;
varying vec4 vc;

void vertex() {
	part = CUSTOM0.w;
	rp = CUSTOM0.xyz;
	vc = COLOR;
}

float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cad_hash(i), cad_hash(floor(i + vec2(1.5, 0.5))), f.x), mix(cad_hash(floor(i + vec2(0.5, 1.5))), cad_hash(floor(i + 1.5)), f.x), f.y);
}
vec3 bump(vec3 n, vec3 p, float h) {
	vec3 px = dFdx(p), py = dFdy(p);
	vec3 r1 = cross(py, n), r2 = cross(n, px);
	float det = dot(px, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(max(abs(det), 1e-12) * n - g);
}
// a groove w wide at x = 0: 1 in it; as it nears a pixel it widens and fades
float groove(float x, float w) {
	float px = max(fwidth(x), 1e-6);
	return (1.0 - smoothstep(w * 0.5, w * 0.5 + max(px, w * 0.5), abs(x))) * min(w / px, 1.0);
}
// the same groove as relief: round, and gone before it is as fine as the pixels (it broke into dashes)
float dip(float x, float w) {
	float px = max(fwidth(x), 1e-6);
	return exp(-(x * x) / (w * w)) * (1.0 - smoothstep(0.25, 0.8, px / w));
}
// where it has scraped past things: here and there three short lines side by side, all leaning one way (crossed, they read
// as signs)
float graze(vec2 p, float px) {
	vec2 c = floor(p / 0.05);
	float on = step(0.7, cad_hash(c));
	vec2 q = p - (c + 0.5) * 0.05 - (vec2(cad_hash(c + 17.0), cad_hash(c + 41.0)) - 0.5) * 0.016;
	float a = 0.3 + 0.35 * cad_hash(c + 71.0);
	q = vec2(q.x * cos(a) + q.y * sin(a), q.y * cos(a) - q.x * sin(a));
	float s = 0.0;
	for (int i = 0; i < 3; i++) {
		float len = 0.004 + 0.012 * pow(abs(cad_hash(c + vec2(float(i) * 7.0, 101.0))), 2.0);
		float y = q.y - (float(i) - 1.0) * (0.0015 + 0.0016 * cad_hash(c + vec2(float(i), 61.0))) - 6.0 * q.x * q.x * (cad_hash(c + 9.0) - 0.5);
		float x = q.x - (cad_hash(c + vec2(5.0, float(i) * 3.0)) - 0.5) * 0.004;
		float w = 0.0003 * (1.0 - smoothstep(len * 0.3, len, abs(x)));
		s = max(s, (1.0 - smoothstep(w, w + max(px, 0.0003), abs(y))) * smoothstep(0.0, 0.0002, w) * min(0.0009 / max(px, 0.0009), 1.0));
	}
	return s * on * (0.5 + 0.5 * cad_hash(c + 3.0));
}
float isp(float p) { return 1.0 - step(0.5, abs(part - p)); }

void fragment() {
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 rf = reflect(-vw, nw);
	vec3 q = rp - vec3(0.0, 2.13, 0.015);
	vec3 d = normalize(q);
	vec3 col = suit_col;
	vec3 glow = vec3(0.0);
	float h = 0.0;                // relief, model units
	float rough = 0.5;
	float spec = 0.4;

	// ---- the globe
	float sh = isp(0.0);
	float edge = UV.y;                                                  // meters from the visor's edge
	vec3 nb = normalize(vec3(0.0, 0.16, 1.0));
	float back = dot(d, nb) * 0.186 + 0.014;                            // the seam over the top from ear to ear
	float g1 = groove(edge - 0.034, 0.0026);
	float past = smoothstep(0.034, 0.036, edge);
	float g2 = groove(back, 0.0026) * past;
	float g3 = groove(q.y + 0.06, 0.0026) * (1.0 - smoothstep(-0.002, 0.002, back));
	float dips = max(dip(edge - 0.034, 0.0024), max(dip(back, 0.0024) * past, dip(q.y + 0.06, 0.0024) * (1.0 - smoothstep(-0.002, 0.002, back))));
	float seam = max(g1, max(g2, g3));
	float mott = n2(q.xy * 46.0 + q.z * 31.0) * 0.6 + n2(q.zy * 120.0 + q.x * 60.0) * 0.4;
	vec3 sc = suit_col * (0.98 + 0.03 * mott);
	sc = mix(sc, suit_col * 1.05, (1.0 - past) * 0.5);
	// three stripes over the top, from the brow to the box on the back
	float sx = q.x;
	float spx = max(fwidth(sx), 1e-5);
	float on = past * smoothstep(-0.034, -0.026, q.y);
	for (int i = -1; i <= 1; i++) {
		float s = 1.0 - smoothstep(0.0042 - spx * 0.5, 0.0042 + spx * 0.5, abs(sx - float(i) * 0.0118));
		vec3 lc = i < 0 ? light2_col : (i == 0 ? light_col : light3_col);
		sc = mix(sc, mix(lc, suit_shade_col, 0.14) * 0.96, s * on * (0.92 - 0.35 * worn * smoothstep(0.5, 0.75, mott)));
	}
	// shade: under the plates and the box, by the rim, low down
	float eard = length(vec2(q.y + 0.0056, (abs(q.x) - 0.185) * 0.4 + (q.z + 0.022)));
	float ao = 1.0 - 0.34 * smoothstep(0.022, 0.010, edge);
	ao *= 1.0 - 0.3 * smoothstep(0.095, 0.05, eard) * step(0.1, abs(q.x));
	ao *= 1.0 - 0.42 * smoothstep(-0.07, -0.15, q.y);
	sc = mix(suit_shade_col * 0.9, sc, ao);
	sc = mix(sc, suit_shade_col * 0.45, seam * 0.85);
	// scuffs: short, pale (the demon's many), and a rubbed line along the seams
	float px = max(length(fwidth(q)), 1e-6);
	float scuff = graze(vec2(atan(d.x, d.z), asin(clamp(d.y, -1.0, 1.0))) * 0.186, px) * worn * (1.0 - smoothstep(0.75, 0.95, abs(d.y)));
	scuff += smoothstep(0.006, 0.0, abs(abs(back) - 0.0016)) * past * worn * 0.35 * smoothstep(0.45, 0.7, mott) * (1.0 - smoothstep(0.0012, 0.004, px));
	sc = mix(sc, mix(suit_col * 1.3 + 0.05, metal_col, 0.35), clamp(scuff, 0.0, 1.0) * 0.6);
	col = mix(col, sc, sh);
	h += sh * (-0.0014 * dips - 0.00012 * scuff);
	rough = mix(rough, 0.4 + 0.06 * mott + 0.2 * clamp(scuff, 0.0, 1.0), sh);

	// ---- metal: a made-up sky and floor in it
	float me = max(isp(4.0), isp(1.0));
	float up = smoothstep(-0.55, 0.75, rf.y + 0.25 * rf.x);
	float lamp = pow(clamp(dot(rf, normalize(vec3(0.35, 0.8, 0.48))), 0.0, 1.0), 14.0) + 0.7 * pow(clamp(dot(rf, normalize(vec3(-0.7, 0.45, -0.55))), 0.0, 1.0), 14.0);
	vec3 mc = mix(metal_dark_col * 0.75, metal_col * 0.96, up);
	mc += lamp * 0.2;
	mc *= mix(0.62, 1.0, mix(vc.r, 1.0, isp(1.0)));
	// (far off the rim is thinner than a pixel, and its corners' stray normals sparkled: one even gray there)
	float calm = smoothstep(0.0025, 0.008, px);
	mc = mix(mc, mix(metal_dark_col, metal_col, 0.55), calm);
	float gasket = isp(1.0) * (1.0 - smoothstep(0.20, 0.24, UV.y));
	// screws round the rim
	float su = UV.x * 14.0 + 0.5;
	vec2 sp = vec2((fract(su) - 0.5) * 0.92 / 14.0, (UV.y - 0.6) * 0.03);
	float sd = length(sp);
	float spw = max(length(fwidth(vec2(UV.x * 0.92, UV.y * 0.03))), 1e-6);
	float scr = isp(1.0) * (1.0 - smoothstep(0.0034, 0.0034 + max(spw, 0.0006), sd)) * (1.0 - smoothstep(0.002, 0.005, spw));
	float slot = scr * (1.0 - smoothstep(0.0005, 0.0005 + max(spw, 0.0004), abs(sp.x * 0.8 + sp.y * 0.6)));
	mc = mix(mc, metal_dark_col * 0.8, scr * 0.5);
	mc = mix(mc, metal_dark_col * 0.25, slot * 0.8);
	float mw = n2(q.xy * 90.0 + q.z * 70.0);
	float mw2 = n2(vec2(q.x * 60.0 + q.z * 45.0, q.y * 330.0));
	mc *= 1.0 - 0.3 * worn * smoothstep(0.35, 0.85, mw);
	mc = mix(mc, metal_col * 1.1, smoothstep(0.72, 0.86, mw2) * 0.16 * worn * (1.0 - smoothstep(0.0015, 0.004, px)));
	mc = mix(mc, metal_col * 1.15, isp(1.0) * smoothstep(0.98, 0.6, vc.r) * smoothstep(0.35, 0.6, UV.y) * 0.5);
	mc = mix(mc, rubber_col * 0.55, gasket);
	col = mix(col, mc, me);
	rough = mix(rough, mix(0.36, 0.7, gasket), me);
	spec = mix(spec, 0.6, me);
	h -= scr * 0.0007;

	// ---- the padded rim: soft cloth, stitched between the puffs
	float pa = isp(2.0);
	float pu = fract(UV.x * 16.0 + 0.5) - 0.5;                          // (0 at a seam between two puffs)
	float crease = exp(-abs(pu) * 11.0);
	float weave = n2(vec2(UV.x * 520.0, UV.y * 70.0));
	float under = sin(6.2831853 * UV.y);                                 // 1 against the globe .. -1 at its underside
	vec3 pc = pad_col * (0.94 + 0.09 * weave * (1.0 - smoothstep(0.0008, 0.003, px)));
	pc *= 1.0 - 0.5 * crease;
	pc *= 1.0 - 0.38 * smoothstep(0.0, -1.0, under) - 0.4 * smoothstep(0.55, 1.0, under);
	h -= pa * crease * 0.0022 * (1.0 - smoothstep(0.06, 0.3, fwidth(UV.x * 16.0)));
	col = mix(col, pc, pa);
	rough = mix(rough, 0.85, pa);
	spec = mix(spec, 0.2, pa);

	// ---- walnut, or plum lacquer
	float wo = isp(3.0);
	vec2 wq = UV;
	float bend = n2(vec2(wq.y * 26.0, wq.x * 9.0) + 3.0) * 0.016 + wq.y * wq.y * 1.6;
	float gx = (wq.x + bend) * 150.0;
	float gpx = fwidth(gx);
	float ring = 0.5 + 0.5 * sin(gx * 2.2 + 2.0 * n2(vec2(gx * 0.35, wq.y * 12.0)));
	float fine = n2(vec2(gx * 5.0, wq.y * 60.0));
	float grain = mix(0.5, ring * 0.65 + fine * 0.35, 1.0 - smoothstep(0.5, 1.6, gpx));
	vec3 wc = mix(wood_dark_col, wood_col, 0.25 + 0.75 * grain) * mix(1.12, 1.25, gloss);
	wc += wood_col * 0.35 * smoothstep(0.6, 0.95, vc.r) * (1.0 - smoothstep(0.95, 1.0, vc.r));
	wc *= mix(0.4, 1.0, smoothstep(0.0, 0.6, vc.r));
	wc *= 1.0 - 0.4 * smoothstep(0.056, 0.044, length(UV));
	col = mix(col, wc, wo);
	rough = mix(rough, mix(0.45, 0.22, gloss), wo);
	spec = mix(spec, 0.5, wo);

	// ---- rubber
	float ru = isp(5.0);
	vec3 rc = rubber_col * mix(0.32, 1.12, smoothstep(0.0, 0.9, vc.r));
	rc += rubber_col * 0.6 * smoothstep(0.8, 1.0, vc.r) * smoothstep(0.1, 0.8, nw.y);
	col = mix(col, rc, ru);
	rough = mix(rough, 0.62, ru);

	// ---- the box on the back: a row of step lights, a grille, two small sockets
	float bo = isp(6.0);
	vec2 bq = UV;
	vec3 bc = panel_col * mix(0.7, 1.0, smoothstep(0.0, 0.8, vc.r));
	bc = mix(bc, panel_hi_col, 0.55 * smoothstep(0.5, 0.86, vc.r) * (1.0 - smoothstep(0.9, 1.0, vc.r)));
	float lx = bq.x / 0.0195 + 0.5;
	float li = clamp(floor(lx), -2.0, 3.0);
	vec2 lp = vec2((lx - li - 0.5) * 0.0195, bq.y - 0.0165);
	float ld = length(lp) / 0.0053;
	vec2 led = cad_led(ld);
	float lit = 0.12 + 0.88 * cad_step(li + 2.0, 6.0, TIME);
	vec3 lcol = mod(li + 2.0, 3.0) < 0.5 ? light_col : (mod(li + 2.0, 3.0) < 1.5 ? light2_col : light3_col);
	float boxtop = smoothstep(0.95, 1.0, vc.r);
	vec2 hole = vec2(fract(bq.x / 0.0058) - 0.5, fract(bq.y / 0.0058) - 0.5);
	float hpx = max(fwidth(bq.x / 0.0058), fwidth(bq.y / 0.0058));
	float hl = (1.0 - smoothstep(0.26, 0.26 + max(hpx, 0.1), length(hole))) * step(bq.y, 0.0) * step(-0.0232, bq.y) * step(abs(bq.x), 0.0406);
	hl *= 1.0 - smoothstep(0.35, 0.8, hpx);
	float frame = groove(max(abs(bq.x) / 0.07, abs(bq.y) / 0.0325) - 1.0, 0.03) * boxtop;
	bc = mix(bc, panel_col * 0.25, max(hl * 0.9, frame * 0.6) * boxtop);
	bc = mix(bc, lcol * mix(0.28, 1.0, lit), led.x * boxtop);
	vec3 bg = lcol * (led.x * 1.15 + led.y * 0.22) * lit * boxtop;
	col = mix(col, bc, bo);
	glow += bg * bo;
	rough = mix(rough, 0.5, bo);

	// ---- the patch cable: rubber lit from inside, a soft pulse running along it
	float ca = isp(7.0);
	float run = 0.5 + 0.5 * sin(6.2831853 * (UV.y * 1.0 - TIME * 0.4));
	vec3 cc = light2_col * 0.72;
	col = mix(col, cc, ca);
	glow += ca * light2_col * (0.22 + 0.5 * run * run);
	rough = mix(rough, 0.4, ca);

	// ---- the small lights
	float la = isp(8.0);
	float br = 0.72 + 0.28 * sin(6.2831853 * TIME / 3.0);
	col = mix(col, light_col, la);
	glow += la * light_col * 1.1 * br;

	NORMAL = bump(NORMAL, VERTEX, h * 0.72);
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	EMISSION = pow(clamp(glow, 0.0, 1.25), vec3(2.2));
	ROUGHNESS = mix(rough, 0.85, calm);
	SPECULAR = spec * (1.0 - 0.85 * calm);
}
"""

# The glass and what plays on it, in meters along the globe from the visor's middle (+x his left, a viewer's right).
# One line is drawn from line(): the distance to it is measured to a few short pieces of it near the pixel, so its width
# and its glow stay even on the demon's steep flanks. mood: -1 by the clock, 0 the wave, 1 the smile.
const VISOR_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 glass_col; uniform vec3 light_col; uniform vec3 light2_col; uniform vec3 light3_col;
uniform float overdrive = 0.0;      // 0 the clean signal, 1 the demon's
uniform float mood = -1.0;
varying vec3 rp;
$WAVE
void vertex() { rp = CUSTOM0.xyz; }

const float CYCLE = 9.0;            // s; the smile is up for 45% of it (3600 / CYCLE is whole: no jump when TIME starts over)

const float TOOTH = 0.0384;         // the grin's teeth, m apart
const float STEP = 0.0024;           // the line's pieces (a tooth's corners fall on their ends: they stay sharp)

float ease(float x) {               // in and out, a hair past its end and back: it springs
	x = clamp(x, 0.0, 1.0);
	return x * x * (3.0 - 2.0 * x) + 0.09 * sin(3.14159265 * x) * x * x;
}
// how far the smile (x) and its eyes (y, a little later) are up
vec2 smiling() {
	if (mood >= 0.0) { return vec2(clamp(mood, 0.0, 1.0)); }
	float t = mod(TIME + overdrive * 4.5, CYCLE) - 2.4;
	float a = ease(t / 0.6) * (1.0 - ease((t - 3.75) / 0.6));
	float b = ease((t - 0.22) / 0.5) * (1.0 - ease((t - 3.6) / 0.45));
	return vec2(a, b);
}
// the line's height at x; lag: the paler second trace runs behind
float line(float x, float m, float lag, float far) {
	float qx = clamp(x, -0.1, 0.1);
	float over = (abs(x) - abs(qx)) * 0.3;             // (past the smile's ends it runs out level)
	float t = TIME - lag;
	float env = 1.0 - smoothstep(0.02, 0.2, abs(x));
	float w, s;
	if (overdrive < 0.5) {
		float a = 0.033 + 0.009 * sin(6.2831853 * t / 6.0);
		w = 0.004 + env * (a * cad_wave(x / 0.128 - t * 0.3, 0.22) + 0.011 * sin(6.2831853 * (x / 0.071 + t * 0.2)));
		s = -0.069 + 6.0 * qx * qx + 0.0022 * sin(6.2831853 * t / 1.8) * (1.0 - 200.0 * qx * qx) + over;
	} else {
		float a = 0.036 + 0.006 * sin(6.2831853 * t / 6.0);
		w = 0.002 + env * (a * cad_wave(x / 0.122 - t * 0.35, 2.0) + 0.006 * sin(6.2831853 * (x / 0.04 + t * 0.3)));
		float tooth = 4.0 * abs(fract(x / TOOTH + 0.5) - 0.5) - 1.0;
		s = -0.057 + 5.0 * qx * qx + 0.17 * (1.0 - 0.5 * far) * qx - 0.012 * far + over + 0.0125 * (1.0 - 0.75 * far) * clamp(tooth * 1.3333, -1.0, 1.0) * (1.0 - smoothstep(0.08, 0.1, abs(x)));
	}
	return mix(w, s, m);
}
float seg(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	return length(p - a - ab * clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-9), 0.0, 1.0));
}
float trace(vec2 p, float m, float lag, float half_w, int n, float far) {
	float dist = 1.0;
	vec2 a = vec2(0.0);
	float x0 = floor(p.x / STEP + 0.5);
	for (int i = 0; i <= 2 * n; i++) {
		float x = clamp((x0 + float(i - n)) * STEP, -half_w, half_w);
		vec2 b = vec2(x, line(x, m, lag, far));
		if (i > 0) { dist = min(dist, seg(p, a, b)); }
		a = b;
	}
	return dist;
}
// an eye: the angel's a round arc like a hill, the demon's a slanted bar; up 0..1 opens it
float eye(vec2 p, float up, float far) {
	float side = p.x < 0.0 ? -1.0 : 1.0;
	vec2 q = vec2(abs(p.x), p.y);
	if (overdrive < 0.5) {
		q -= vec2(0.066, 0.034 + 0.003 * sin(6.2831853 * TIME / 1.8));
		float ap = 1.25 * up;                        // half the arc's opening
		float r = 0.031;
		vec2 e = vec2(sin(ap), cos(ap));
		q.x = abs(q.x);
		return (e.y * q.x > e.x * q.y) ? length(q - e * r) : abs(length(q) - r);
	}
	vec2 a = vec2(0.034, 0.030 + 0.016 * far);
	vec2 b = vec2(0.088, 0.062 + 0.012 * far);
	if (side < 0.0) { a.y += 0.004; b = vec2(0.084, 0.076); }       // one lifted: up to something
	vec2 mid = (a + b) * 0.5;
	return seg(q, mix(mid, a, up), mix(mid, b, up));
}
// a soft-edged square lamp in the mirrored room: which way it hangs, its half sizes
float lampbox(vec3 r, vec3 to, vec2 size, float soft) {
	vec3 ax = normalize(cross(vec3(0.02, 1.0, 0.05), to));
	vec3 ay = cross(to, ax);
	float f = dot(r, to);
	vec2 q = abs(vec2(dot(r, ax), dot(r, ay)) / max(f, 0.05));
	vec2 s = 1.0 - smoothstep(size - soft, size + soft, q);
	return s.x * s.y * smoothstep(0.0, 0.15, f);
}

void fragment() {
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 rf = reflect(-vw, nw);
	float ndv = clamp(dot(nw, vw), 0.0, 1.0);
	// (from the way it lies from the globe's middle, not from the mesh's UV: the line had a corner at every triangle)
	vec3 d = normalize(rp - vec3(0.0, 2.13, 0.015));
	vec2 p = vec2(atan(d.x, d.z), asin(clamp(d.y, -1.0, 1.0)) - 0.05) * 0.186;
	float px = max(length(fwidth(p)) * 0.7071, 1e-6);     // a pixel, in the same meters
	float far = smoothstep(0.007, 0.022, px);

	// ---- the glass: dark, the room in it
	float fres = pow(1.0 - ndv, 4.0);
	float wall = 0.10 + 0.20 * smoothstep(-0.12, 0.5, rf.y) - 0.10 * smoothstep(0.5, 1.0, rf.y);
	wall = mix(0.045, wall, smoothstep(-0.16, 0.02, rf.y));
	float lamps = lampbox(rf, normalize(vec3(0.5, 0.75, 0.55)), vec2(0.42, 0.26), 0.07);
	lamps += lampbox(rf, normalize(vec3(-0.62, 0.62, -0.5)), vec2(0.42, 0.26), 0.07);
	lamps += 0.7 * lampbox(rf, normalize(vec3(-0.75, 0.5, 0.6)), vec2(0.16, 0.36), 0.06);
	lamps += 0.7 * lampbox(rf, normalize(vec3(0.8, 0.5, -0.55)), vec2(0.16, 0.36), 0.06);
	vec3 tint = mix(vec3(0.82, 0.88, 1.0), vec3(1.0, 0.84, 0.95), overdrive);
	vec3 col = glass_col + tint * wall * (0.34 + 0.9 * fres) + tint * lamps * (0.3 + 0.5 * fres);

	// ---- the scope: ticks along two axes, dots between, all faint
	float fade = 1.0 - smoothstep(0.0012, 0.0036, px);
	vec2 gq = p / 0.03;
	vec2 gd = abs(fract(gq + 0.5) - 0.5) * 0.03;
	float lw = max(0.0006, px * 0.6);
	float inside = 1.0 - smoothstep(0.75, 1.0, length(p / vec2(0.185, 0.115)));
	float axis = (1.0 - smoothstep(lw, lw * 2.0, abs(p.y))) + (1.0 - smoothstep(lw, lw * 2.0, abs(p.x)));
	vec2 td = abs(fract(p / 0.0075 + 0.5) - 0.5) * 0.0075;
	float ticks = (1.0 - smoothstep(lw, lw * 2.0, td.x)) * (1.0 - smoothstep(0.003, 0.0036, abs(p.y)));
	ticks += (1.0 - smoothstep(lw, lw * 2.0, td.y)) * (1.0 - smoothstep(0.003, 0.0036, abs(p.x)));
	float dots = (1.0 - smoothstep(lw * 1.6, lw * 3.0, length(gd)));
	float scope = clamp(axis * 0.5 + ticks * 0.8 + dots * 0.7, 0.0, 1.0) * inside * fade;

	// ---- the line and the face it makes
	vec2 m = smiling();
	vec2 f = p / (1.0 + 0.16 * far * clamp(m.x, 0.0, 1.0));          // (the face a little bigger far off)
	float half_w = mix(0.215, 0.1, clamp(m.x, 0.0, 1.0));
	float w0 = mix(0.0034, 0.0062, clamp(m.x, 0.0, 1.0));
	float w = max(w0, px * (0.75 - 0.15 * overdrive * clamp(m.x, 0.0, 1.0)));
	float dim = mix(1.0, w0 / w, 0.4);
	float aa = max(px * 0.75, 0.0009);
	float dl = trace(f, m.x, 0.0, half_w, 8, far);
	float de = trace(p, 0.0, 0.55, half_w, 3, far);
	float dy = eye(f, clamp(m.y, 0.001, 1.0), far);
	float ew = max(0.0066 + 0.001 * overdrive, px * (0.75 - 0.15 * overdrive));
	// toward the glass's edge the wave dies away; as a smile it is whole to its ends
	float reach = mix(1.0 - smoothstep(0.12, 0.2, abs(p.x)), 1.0, clamp(m.x, 0.0, 1.0));
	float core = (1.0 - smoothstep(w - aa, w + aa, dl)) * reach;
	float halo = (exp(-dl / 0.0085) * 0.55 + exp(-dl / 0.034) * 0.2) * reach;
	float ecore = (1.0 - smoothstep(ew - aa, ew + aa, dy)) * clamp(m.y * 1.6, 0.0, 1.0);
	float ehalo = (exp(-dy / 0.0085) * 0.55 + exp(-dy / 0.034) * 0.16) * clamp(m.y * 1.3, 0.0, 1.0);
	float ghost = (1.0 - smoothstep(max(0.0016, px * 0.6) - aa, max(0.0016, px * 0.6) + aa, de)) * reach * (1.0 - clamp(m.x * 1.4, 0.0, 1.0));
	// the clean signal glows one color; the overdriven one burns from magenta to orange along it
	vec3 lc = mix(light_col, mix(light_col, light2_col, smoothstep(-0.075, 0.085, p.x)), overdrive);
	vec3 hot = mix(lc, vec3(1.0, 0.95, 0.86), 0.3);
	vec3 glow = hot * max(core, ecore) * 1.12 * dim;
	glow += lc * max(halo, ehalo) * (1.0 - max(core, ecore)) * 0.8;
	glow += mix(light2_col, light3_col, overdrive) * ghost * 0.5 * (1.0 - core);
	glow += mix(light2_col, light3_col, overdrive) * scope * 0.2 * (1.0 - max(core, ecore));
	// two soft pink cheeks under the angel's eyes
	vec2 cq = (vec2(abs(p.x), p.y) - vec2(0.118, 0.002)) / vec2(0.02, 0.0135);
	glow += light3_col * exp(-dot(cq, cq)) * 0.55 * clamp(m.y, 0.0, 1.0) * (1.0 - overdrive);

	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	EMISSION = pow(clamp(glow, 0.0, 1.2), vec3(2.2)) + ALBEDO * 0.12;
	ROUGHNESS = 0.3;      // (wide and dim: the sun's own spot sat on an eye)
	SPECULAR = 0.05;
}
"""
