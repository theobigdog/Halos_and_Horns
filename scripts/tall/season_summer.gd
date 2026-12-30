# Summer (angel; Dec 8 night, the Four Seasons vs the four Elementals: Ted's pick, "Mother Nature as Spring, Summer,
# Autumn, Winter"). An ORIGINAL design; the SDXL pictures in tools/previews/concepts/beasts/season_summer_* were mood
# only. The season's long golden afternoon as a man: warm, sun-gilded, easy-going, a big open smile.
#   - his head (season_summer_head.gd, from a copy of amari_head.gd): sun-kissed golden skin with freckles over the
#     nose and cheeks, sun-bleached hair tousled back, amber eyes, clean-shaven, Amari's big open smile;
#   - a light linen tunic on the tall men's figure (tall_figure_m.gd, M): short linen sleeves with gold-bordered hems
#     over bare, sun-browned arms; gold bracers engraved with rays;
#   - a gold sun collar round his neck, broad over his chest and back, its lower edge cut into sun rays; gold shoulder
#     caps, rayed at their edges, with a little sky-blue gem each; on his chest a gold sun disc, gently glowing, its
#     face engraved with a sleepy happy smile (whimsy: the sun is enjoying the afternoon too);
#   - a saffron sash round his waist with a gold sun buckle, its ends hanging at his left hip;
#   - a long linen robe to the ankles, a gold-embroidered saffron panel down its front (little suns) and a gold hem of
#     rays; bare feet in gold-strapped sandals (gown_modifier.gd keeps his knees inside the robe);
#   - his crown (crown(), "sunflower_crown"): a gold circlet fitted to his hair, gold sun rays rising all round it and a
#     row of sunflowers across his brow, and a bumblebee that potters round and round it (the shader flies it; no
#     particles);
#   - big gilded wings in span sections (Arm, Forearm, Hand) for the articulated wing system (pearly_bouncer.gd's
#     feather layout, copied; kept 3.5 cm clear of the robe's back as glass_saint.gd's are): gold leaf that catches the
#     light, pale gold toward the leading edge, deep gold to the tips, a warm amber under the wing.
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left, the T-pose), skinned by K's Bag; one
# shader (SHADER) paints everything but his face, his crown and his wings from the rest position, part id, COLOR and UV.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const H = preload("res://scripts/tall/season_summer_head.gd")

const NAME := "SeasonSummer"
const LABEL := "Summer"
const ROLE := "angel"
const CROWN := "sunflower_crown"
const CROWN_LABEL := "Sunflower crown"

# His crouch (TallRig.crouch) in an ankle-length robe: a sinking bend, as the gowned angels', the thighs forward only
# a little so the knees stay inside the robe; the hips drop as far as the bent legs shorten, feet flat.
const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -24.0], "upperleg.r": [Vector3.RIGHT, -24.0],
		"lowerleg.l": [Vector3.RIGHT, 50.0], "lowerleg.r": [Vector3.RIGHT, 50.0],
		"foot.l": [Vector3.RIGHT, -26.0], "foot.r": [Vector3.RIGHT, -26.0],
		"spine": [Vector3.RIGHT, 14.0], "chest": [Vector3.RIGHT, 8.0], "head": [Vector3.RIGHT, -14.0],
	},
	"drop": 0.095,
}

# Colours as seen (the shaders turn them linear). His skin is his head's.
const PALETTE := {
	"skin": "#dcaa86",
	"linen": "#f7eedb", "linen_shade": "#cdb48c",
	"gold": "#f4b83a", "gold_dark": "#97601a", "gold_hi": "#fff1b8",
	"saffron": "#f28a1e", "saffron_dark": "#b4500f",
	"sky": "#36b6d8", "sun": "#ffcf55",
	"sole": "#7a4e2c",
	"petal": "#ffc414", "petal_dark": "#e57c00", "disk": "#4a2a10", "disk_hi": "#9a6a1e", "leaf": "#4f8f2c",
	"bee": "#ffc21a", "bee_dark": "#1c140c",
	"wing": "#fbd068", "wing_dark": "#b8842c", "wing_hi": "#fff6d2",
}

# Part ids (CUSTOM0.w, SHADER)
const P_SKIN := 0.0
const P_LINEN := 1.0      # the tunic (the torso): skin above its neckline
const P_ARM := 2.0        # the arm: the sleeve's linen in to SLEEVE_X, skin beyond
const P_GOLD := 3.0       # COLOR.a: 1 polished; 0.7 engraved with rays (UV: u across, v along; COLOR.r * 100 rays
						  # across u); 0.5 the sun's face (UV -1..1 over it)
const P_HEM := 4.0        # a sleeve's hem (UV.y 0 its top .. 1 turned in)
const P_SKIRT := 5.0
const P_SASH := 6.0       # saffron cloth (UV.x round / across, UV.y along)
const P_FOOT := 7.0       # a bare foot in a sandal
const P_GEM := 8.0        # sky-blue glass
const P_LEG := 9.0        # a bare leg, the sandal's ankle straps

const SLEEVE_X := 0.425

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(H.PALETTE["skin"])
	var m := material(skin, false)
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
		"upper":
			K.put(sk, "Summer_Body", _body_mesh(), m)
			K.put(sk, "Summer_Gold", _gold_mesh(), m)
			K.put(sk, "Summer_Hems", _hem_mesh(), material(skin, true))
		"lower":
			K.put(sk, "Summer_Robe", _skirt_mesh(), material(skin, true))
			K.put(sk, "Summer_Sash", _sash_mesh(), m)
			K.put(sk, "Summer_Legs", _legs_mesh(), m)
			# (an ankle-length robe: the legs keep less than half their swing, so a knee raised by the run never comes
			# through its front, and the knees only a little of their bend, or a heel kicked up behind pokes out of the
			# back of the hem; nobody sees the feet slide under the hem)
			var gown: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			gown.name = "Gown"
			gown.set("keep", {"upperleg.l": 0.42, "upperleg.r": 0.42, "lowerleg.l": 0.3, "lowerleg.r": 0.3})
			gown.set("crouched", {"upperleg.l": 0.06, "upperleg.r": 0.06, "lowerleg.l": 0.04, "lowerleg.r": 0.04})
			sk.add_child(gown)   # (before the rig's crouch: it softens the animation's swing, not the crouch)


static func hull() -> PackedVector3Array:
	return H.hull()


# ================================================================ small tools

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


# ================================================================ the body: tunic (the torso), arms, hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(Color(1, 1, 1, 1), P_LINEN)
	M.torso(b, 48, 1.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_ARM)
		M.arm(b, side, P_LINEN)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SKIN)
		M.hand(b, side)
	_cache["body"] = M.true_normals(b, b.commit())
	return _cache["body"]


# The sleeves' hems: a short loose cuff round each upper arm, flaring a little off it, turned in at its edge (the
# sleeve itself is the arm's own linen paint, in to SLEEVE_X).
static func _hem_mesh() -> ArrayMesh:
	if _cache.has("hems"):
		return _cache["hems"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 1), P_HEM)
	for side: float in [-1.0, 1.0]:
		b.group()
		var rings := []
		var prof := [[0.335, 0.0015], [0.36, 0.003], [0.39, 0.0058], [0.415, 0.0088], [0.437, 0.0108], [0.445, 0.0102],
				[0.447, 0.0072], [0.44, 0.0046], [0.425, 0.0036]]
		for e: Array in prof:
			var ring := []
			for j in 24:
				var phi := TAU * j / 24.0
				# (a soft fall: a little fuller under the arm, where the cloth hangs)
				var hang := 0.0025 * smoothstep(0.2, -0.9, cos(phi)) * smoothstep(0.36, 0.44, float(e[0]))
				ring.append(M.arm_point(side, float(e[0]), phi, float(e[1]) + hang))
			rings.append(ring)
		b.tube(rings, false)
	_cache["hems"] = b.commit()
	return _cache["hems"]


# ================================================================ the gold: collar, shoulder caps, chest sun, bracers

static func _gold_mesh() -> ArrayMesh:
	if _cache.has("gold"):
		return _cache["gold"]
	var b := K.Bag.new()
	b.use(M.rule())
	_collar(b)
	_chest_sun(b)
	for side: float in [-1.0, 1.0]:
		b.use(M.rule())
		_cap(b, side)
		b.use(M.rule())
		_bracer(b, side)
	_cache["gold"] = b.commit()
	return _cache["gold"]


# ---- the sun collar
const COLLAR_TOP := 1.922
const COLLAR_FRONT := 1.752
const COLLAR_BACK := 1.792
const COLLAR_RAYS := 26.0      # ray points round him (only the front's and back's show)
const COLLAR_COLS := 130


# The top of the arm root's foot loop at torso angle a (M._root_dip's loop): the collar stays above it (inside the loop
# the arm's root covers the torso).
static func _loop_top(a: float) -> float:
	var aa := wrapf(a, -PI, PI)
	if absf(aa) > PI * 0.5:
		aa = signf(aa) * PI - aa
	if absf(aa) >= M.FOOT_A:
		return 0.0
	var sn := aa / M.FOOT_A
	var c := sqrt(maxf(1.0 - sn * sn, 0.0))
	var half := (M.FOOT_TOP - M.FOOT_BOT) * 0.5
	var mid := (M.FOOT_TOP + M.FOOT_BOT) * 0.5 - M.FOOT_Y
	return M.FOOT_Y + c * half + c * c * mid


# The collar's lower edge at torso angle a: broad and low over his chest and back, rising to a narrow band round the
# sides of his neck (clear of the arms' roots), cut into rays across the front and back.
static func _collar_lo(a: float) -> float:
	var s := sin(a)
	var aa := absf(asin(clampf(s, -1.0, 1.0)))      # 0 at his side, PI / 2 at his front or back
	var deep := COLLAR_FRONT if s > 0.0 else COLLAR_BACK
	var y := lerpf(1.912, deep, smoothstep(0.62, 1.48, aa))
	y = _smaxf(y, _loop_top(a) + 0.008, 0.012)
	var ray := (0.019 if s > 0.0 else 0.014) * _tooth(a * COLLAR_RAYS / TAU + 0.5) * smoothstep(1.12, 1.32, aa)
	return y - ray


static func _collar_pt(u: float, v: float, lift: float) -> Vector3:
	var a := TAU * u - PI * 0.5
	var y0 := _collar_lo(a)
	var y := lerpf(y0, COLLAR_TOP, pow(v, 0.85))
	var d := 0.0058 + 0.0028 * sin(PI * v) + 0.0016 * g(v - 0.42, 0.07) + lift
	return M.torso_out(y, a, d, 1.0)


static func _collar(b) -> void:
	b.group()
	b.paint(Color(COLLAR_RAYS / 100.0, 1, 1, 0.7), P_GOLD)
	var nv := 8
	var rows := []
	var uvs := []
	for i in nv + 1:
		var v := float(i) / nv
		var row := []
		var uvr := []
		for j in COLLAR_COLS:
			var u := float(j) / COLLAR_COLS
			row.append(_collar_pt(u, v, 0.0))
			uvr.append(Vector2(u, v))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.01) + Vector3(0, 0.3, 0), true, uvs)
	# its edges, turned down to the cloth (lower) and in toward his neck (upper)
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	for v: float in [0.0, 1.0]:
		var top := []
		var low := []
		var inner := []
		for j in COLLAR_COLS + 1:
			var u := float(j % COLLAR_COLS) / COLLAR_COLS
			top.append(_collar_pt(u, v, 0.0))
			low.append(_collar_pt(u, v, -0.0048))
			inner.append(_collar_pt(u, 0.12 if v == 0.0 else 0.88, 0.0))
		b.group()
		_edge_strip(b, top, low, inner)


# ---- the sun on his chest
const SUN_C := Vector2(0.0, 1.603)
const SUN_R := 0.066


# The chest's chart: (x across his front, y up) -> on the tunic, `l` out from it.
static func _chest_at(q: Vector2, l: float) -> Vector3:
	return M.torso_out(q.y, M.front_a(q.y, q.x), 0.0025 + l, 1.0)


static func _chest_sun(b) -> void:
	var out := func(_p: Vector3) -> Vector3: return Vector3(0.0, 0.0, 1.0)
	# the rays: sixteen, long and short, each a ridged blade lying on the cloth (kept under the collar and over the sash)
	for k in 16:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		var ang := TAU * k / 16.0 + PI * 0.5
		var dir := Vector2(cos(ang), sin(ang))
		var perp := Vector2(-dir.y, dir.x)
		var r0 := SUN_R * 0.88
		var r1 := (0.135 if k % 2 == 0 else 0.108) - (0.022 if dir.y < -0.5 else 0.0) - (0.008 if dir.y > 0.9 else 0.0)
		var w := 0.017 if k % 2 == 0 else 0.0135
		var rows := []
		for s: float in [0.0, 0.3, 0.62, 0.86, 1.0]:
			var row := []
			for v: float in [-1.0, -0.4, 0.0, 0.4, 1.0]:
				var ww := w * (1.0 - s) * (1.0 - 0.15 * s)
				var q := SUN_C + dir * lerpf(r0, r1, s) + perp * ww * v
				var l := 0.0014 + 0.0055 * (1.0 - absf(v)) * (1.0 - 0.55 * s)
				row.append(_chest_at(q, l))
			rows.append(row)
		b.grid(rows, out)
	# the disc: a shallow dome, its face engraved (part P_GOLD, COLOR.a 0.5), a rolled rim
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_GOLD)
	var rings := [0.0, 0.18, 0.36, 0.52, 0.66, 0.78, 0.88, 0.95, 1.0]
	var rows := []
	var uvs := []
	var segs := 32
	for r: float in rings:
		var row := []
		var uvr := []
		for j in segs + 1:
			var a := TAU * j / segs
			var q := SUN_C + Vector2(cos(a), sin(a)) * r * SUN_R
			var l := 0.0052 + 0.0085 * (1.0 - r * r)
			row.append(_chest_at(q, l))
			uvr.append(Vector2(cos(a), sin(a)) * r)
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, out, false, uvs)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	var top := []
	var low := []
	var inner := []
	for j in segs + 1:
		var a := TAU * j / segs
		var e := Vector2(cos(a), sin(a))
		top.append(_chest_at(SUN_C + e * SUN_R, 0.0052))
		low.append(_chest_at(SUN_C + e * SUN_R * 1.02, 0.0004))
		inner.append(_chest_at(SUN_C + e * SUN_R * 0.8, 0.0052))
	_edge_strip(b, top, low, inner)


# ---- the shoulder caps: a gold plate over each shoulder, rayed at its outer edge, a sky-blue gem in a boss on it
const CAP_X0 := 0.168
const CAP_PHI := 1.85
const CAP_RAYS := 7.0


static func _cap_end(phi: float) -> float:
	var f := (phi + CAP_PHI) / (2.0 * CAP_PHI)
	return 0.338 + 0.036 * _tooth(f * CAP_RAYS) - 0.03 * pow(absf(phi) / CAP_PHI, 3.0)


static func _cap_d(x: float, phi: float, v: float) -> float:
	var fall := 1.0 - 0.35 * pow(absf(phi) / CAP_PHI, 2.0)
	return 0.0105 + 0.0078 * sin(PI * (0.12 + 0.76 * v)) * fall - 0.003 * v + 0.002 * smoothstep(0.25, 0.17, x)


static func _cap(b, side: float) -> void:
	b.group()
	b.paint(Color(CAP_RAYS / 100.0, 1, 1, 0.7), P_GOLD)
	var sd := side
	var f := func(u: float, v: float, lift: float) -> Vector3:
		var phi := lerpf(-CAP_PHI, CAP_PHI, u)
		var x := lerpf(CAP_X0, _cap_end(phi), v)
		return M.arm_point(sd, x, phi, _cap_d(x, phi, v) + lift)
	var jc := Vector3(M.JOINT.x * side, M.JOINT.y - 0.03, 0.0)
	_plate(b, 42, 10, f, func(p: Vector3) -> Vector3: return p - jc, 0.0052)
	# the gem on its crown, in a gold boss
	var phi0 := 0.12
	var x0 := 0.262
	var c := M.arm_point(side, x0, phi0, _cap_d(x0, phi0, 0.45) - 0.001)
	var n := (M.arm_point(side, x0, phi0, 0.05) - M.arm_point(side, x0, phi0, 0.0)).normalized()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	_boss(b, c, n, 0.019, 0.0055, 16)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GEM)
	_boss(b, c + n * 0.0035, n, 0.011, 0.0048, 14)


# ---- the bracers: gold bands round each forearm, rolled at their edges, engraved with rays
static func _bracer(b, side: float) -> void:
	b.group()
	b.paint(Color(0.12, 1, 1, 0.7), P_GOLD)
	var x0 := 0.79
	var x1 := 0.928
	var prof := [[0.0, -0.0028], [0.06, 0.0005], [0.16, 0.0012], [0.84, 0.0012], [0.94, 0.0005], [1.0, -0.0028]]
	var rows := []
	var uvs := []
	var segs := 24
	for k in prof.size():
		var x := lerpf(x0, x1, float(prof[k][0]))
		var row := []
		var uvr := []
		for j in segs + 1:
			var phi := TAU * j / segs
			row.append(M.arm_point(side, x, phi, 0.0062 + float(prof[k][1])))
			uvr.append(Vector2(float(j) / segs, float(prof[k][0])))
		rows.append(row)
		uvs.append(uvr)
	var ac := Vector3((x0 + x1) * 0.5 * side, M.ARM_Y, K.curve(M.ARM_ZS, (x0 + x1) * 0.5))
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(0, p.y - ac.y, p.z - ac.z), false, uvs)


# ================================================================ the robe

# The bell below the hips: [y, half width, half depth], an easy A-line to the ankles (a man's: straighter than the
# gowned angels'). Above it the robe follows his own waist and hips, eased out (SKIRT_EASE), before it falls.
const SKIRT := [[0.06, 0.36, 0.305], [0.3, 0.35, 0.295], [0.6, 0.33, 0.278], [0.9, 0.302, 0.25], [1.05, 0.282, 0.225],
		[1.15, 0.262, 0.198], [1.25, 0.24, 0.17]]
const SKIRT_TOP := 1.41       # under the sash
const SKIRT_EASE := [[1.12, 0.03], [1.25, 0.018], [1.35, 0.011], [1.42, 0.009]]
const HEM_Y := 0.085


static func _sk_col(k: int) -> Array:
	return SKIRT.map(func(r): return [r[0], r[k]])


# The robe at height y, th round him from his front (0) toward his left.
static func _skirt_pt(y: float, th: float) -> Vector3:
	var fold_k := smoothstep(1.12, 0.25, y)
	var fold := 1.0 + 0.032 * sin(th * 7.0 + 0.5 * sin(th * 3.0)) * fold_k + 0.011 * sin(th * 15.0 + 1.0) * fold_k * fold_k
	var hw := K.curve(_sk_col(1), y)
	var hd := K.curve(_sk_col(2), y)
	var bell := Vector3(sin(th) * hw * fold, y, cos(th) * hd * fold - 0.022 - 0.02 * pow(1.0 - y / 1.25, 2.0))
	var k := smoothstep(1.2, 1.0, y)
	if k >= 1.0:
		return bell
	var yf := maxf(y, M.HIP_Y)
	var fit := M.torso_th(yf, th, K.curve(SKIRT_EASE, yf), 1.0)
	fit.y = y
	return fit.lerp(bell, k)


static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.use(M.skirt_rule())
	b.paint(Color(1, 1, 1), P_SKIRT)
	var rings := []
	var m := 56
	var rows := 33
	for i in rows + 1:
		var y := lerpf(SKIRT_TOP, HEM_Y, pow(float(i) / rows, 0.85))
		var ring := []
		for j in m:
			var th := TAU * j / m   # 0 = front
			var p := _skirt_pt(y, th)
			if i == rows:
				p.y = HEM_Y + 0.004 * sin(th * 7.0)
			ring.append(p)
		rings.append(ring)
	# (a turned-in edge at the hem, so the robe has a thickness seen from below)
	var inner := []
	for p: Vector3 in rings[-1]:
		var d := Vector2(p.x, p.z + 0.022).normalized() * 0.008
		inner.append(Vector3(p.x - d.x, p.y + 0.022, p.z - d.y))
	rings.append(inner)
	b.tube(rings, false)
	_cache["skirt"] = b.commit()
	return _cache["skirt"]


# ================================================================ the sash: round his waist, a sun buckle, ends at his hip

const SASH_LO := 1.352
const SASH_HI := 1.452
const SASH_D := 0.0175
const BUCKLE_Y := 1.402
const KNOT_TH := 0.95          # the knot at his left hip (round from his front)


static func _sash_mesh() -> ArrayMesh:
	if _cache.has("sash"):
		return _cache["sash"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SASH)
	# the band: wrapped round, its edges rolled, soft creases across it
	var prof := [[0.0, -0.005], [0.04, -0.001], [0.14, 0.0], [0.5, 0.0012], [0.86, 0.0], [0.96, -0.001], [1.0, -0.005]]
	var rows := []
	var uvs := []
	var segs := 56
	for k in prof.size():
		var y := lerpf(SASH_LO, SASH_HI, float(prof[k][0]))
		var row := []
		var uvr := []
		for j in segs:
			var a := TAU * j / segs - PI * 0.5
			var crease := 0.0012 * sin(a * 9.0 + y * 80.0)
			row.append(M.torso_out(y, a, SASH_D + float(prof[k][1]) + crease, 1.0))
			uvr.append(Vector2(float(j) / segs, float(prof[k][0])))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), true, uvs)
	# the buckle: a gold sun, a sky-blue heart
	var c2 := M.torso_out(BUCKLE_Y, PI * 0.5, SASH_D + 0.002, 1.0)
	var n2 := M.torso_normal(BUCKLE_Y, PI * 0.5, 1.0)
	var ax: Array = _across(n2)
	for k in 12:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		var a := TAU * k / 12.0
		var dir: Vector3 = (ax[0] as Vector3) * cos(a) + (ax[1] as Vector3) * sin(a)
		var sidev := n2.cross(dir).normalized()
		var len := 0.05 if k % 2 == 0 else 0.041
		var r0 := 0.024
		var i0: int = b.add(c2 + dir * r0 + sidev * 0.0068)
		var i1: int = b.add(c2 + dir * r0 - sidev * 0.0068)
		var i2: int = b.add(c2 + dir * len + n2 * 0.0012)
		var i3: int = b.add(c2 + dir * (r0 + (len - r0) * 0.35) + n2 * 0.0055)
		b.tri(i0, i3, i2, n2 + sidev)
		b.tri(i1, i2, i3, n2 - sidev)
		b.tri(i0, i1, i3, n2 - dir)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	_boss(b, c2, n2, 0.029, 0.008, 20)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GEM)
	_boss(b, c2 + n2 * 0.0055, n2, 0.0145, 0.0058, 16)
	# the knot at his left hip and the two ends hanging from it over the robe
	b.use(M.skirt_rule())
	var kc := M.torso_th(BUCKLE_Y - 0.004, KNOT_TH, SASH_D + 0.008, 1.0)
	var kn := M.torso_normal(BUCKLE_Y - 0.004, PI * 0.5 - KNOT_TH, 1.0)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SASH)
	var kb := Basis(kn.cross(Vector3.UP).normalized(), Vector3.UP, kn)
	_ellipsoid(b, kc, kb, Vector3(0.024, 0.021, 0.013), 7, 12)
	for e: Array in [[KNOT_TH - 0.1, 0.275, -0.05], [KNOT_TH + 0.12, 0.33, 0.06]]:
		_sash_end(b, float(e[0]), float(e[1]), float(e[2]))
	_cache["sash"] = b.commit()
	return _cache["sash"]


# One end of the sash, hanging from the knot down the robe: th round from his front where it hangs, `len` long, `swing`
# its drift across (radians round) by its tip; a swallowtail cut at the end, a gold fringe band (UV.y near 1).
static func _sash_end(b, th0: float, len: float, swing: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SASH)
	var y0 := BUCKLE_Y - 0.01
	var rows := []
	var uvs := []
	var nr := 10
	for i in nr + 1:
		var t := float(i) / nr
		var y := y0 - len * t
		var th := th0 + swing * t * t
		var w := 0.026 + 0.008 * t
		var row := []
		var uvr := []
		for j in 5:
			var v := -1.0 + 2.0 * j / 4.0
			# (the cut at its end: a shallow V)
			var yy := y + (0.018 * absf(v) if i == nr else 0.0)
			var rw := w / maxf(K.curve(_sk_col(1), maxf(yy, 0.9)), 0.2)
			var p := _skirt_pt(yy, th + v * rw)
			var nrm := Vector3(p.x, 0.0, p.z + 0.022).normalized()
			p += nrm * (0.0075 + 0.0035 * (1.0 - v * v) + 0.004 * (1.0 - t))
			row.append(p)
			uvr.append(Vector2((v + 1.0) * 0.5, t))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.022), false, uvs)


# ================================================================ legs and sandals

static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_LEG)
		M.leg(b, side)
		b.group()
		b.paint(Color(1, 1, 1), P_FOOT)
		M.foot(b, side)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# ================================================================ his crown: a gold circlet, sun rays, sunflowers, a bee

const CR_DROP := 0.094         # the circlet's middle this far under the top of his hair (head-bone units)
const CR_TILT := 0.012         # its front this much lower than its back
const CR_H := 0.02             # the band's height
const CR_N := 72               # its points round
const RAYS_N := 22


# The circlet's fit: [centre, [radius at each of CR_N angles], [height at each]] from the head's hull.
static func _crown_fit(hull: PackedVector3Array) -> Array:
	var top := -INF
	for p in hull:
		top = maxf(top, p.y)
	if hull.is_empty():
		top = 0.38
	var yc := top - CR_DROP
	var z0 := INF
	var z1 := -INF
	for p in hull:
		if absf(p.y - yc) < 0.02:
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	var zc := (z0 + z1) * 0.5 if z1 > z0 else 0.0
	var rs := []
	var hs := []
	for i in CR_N:
		var th := TAU * i / CR_N
		var h := yc - CR_TILT * cos(th)
		var r := 0.0
		for p in hull:
			if absf(p.y - h) > 0.014:
				continue
			var dx := p.x
			var dz := p.z - zc
			var pa := atan2(dx, dz)
			if absf(wrapf(pa - th, -PI, PI)) > 0.16:
				continue
			r = maxf(r, sqrt(dx * dx + dz * dz))
		rs.append(r if r > 0.0 else 0.12)
		hs.append(h)
	# smoothed round the loop, so the band runs as one clean curve over the hair's swells
	for _pass in 4:
		var nr := []
		for i in CR_N:
			nr.append((float(rs[(i + CR_N - 1) % CR_N]) + 2.0 * float(rs[i]) + float(rs[(i + 1) % CR_N])) * 0.25)
		rs = nr
	for i in CR_N:
		rs[i] = float(rs[i]) + 0.0035
	return [Vector3(0.0, yc, zc), rs, hs]


static func _cr_at(fit: Array, th: float) -> Array:
	var f := fposmod(th, TAU) / TAU * CR_N
	var i0 := int(f) % CR_N
	var i1 := (i0 + 1) % CR_N
	var t := f - floorf(f)
	var r := lerpf(float(fit[1][i0]), float(fit[1][i1]), t)
	var h := lerpf(float(fit[2][i0]), float(fit[2][i1]), t)
	return [r, h - (fit[0] as Vector3).y]


# A point of the crown at angle th (0 his front), `out` beyond the circlet's surface, `up` above its middle, in the
# holder's space (its origin the circlet's centre).
static func _cr_pt(fit: Array, th: float, out: float, up: float) -> Vector3:
	var e := _cr_at(fit, th)
	var r := float(e[0]) + out
	return Vector3(sin(th) * r, float(e[1]) + up, cos(th) * r)


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "SunflowerCrown"
	var fit := _crown_fit(hull)
	var holder := Node3D.new()
	holder.name = "Crown"
	holder.position = fit[0]
	n.add_child(holder)
	var pal := {}
	for key in ["gold", "gold_dark", "gold_hi", "petal", "petal_dark", "disk", "disk_hi", "leaf", "bee", "bee_dark", "sun"]:
		pal[key + "_col"] = Color(PALETTE[key])
	var mi := MeshInstance3D.new()
	mi.name = "Flowers"
	mi.mesh = _crown_mesh(fit)
	mi.material_override = K.material("summer_crown", CROWN_SHADER.replace("$BEE_R", "%.4f" % BEE_R).replace("$BEE_Y", "%.4f" % BEE_Y), pal)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	# a warm summer glow about his head
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.9, 0.7)
	l.light_energy = 0.12
	l.omni_range = 0.85
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = (fit[0] as Vector3) + Vector3(0, 0.06, 0.05)
	n.add_child(l)
	return n


static func _crown_mesh(fit: Array) -> ArrayMesh:
	var key := "crown_%.4f_%.4f" % [(fit[0] as Vector3).y, float(fit[1][0])]
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(["head"])
	# ---- the circlet (part 0): a gold band with rolled edges round his hair
	b.paint(Color(1, 1, 1, 1), 0.0)
	b.group()
	var path := []
	for i in CR_N:
		path.append(_cr_pt(fit, TAU * i / CR_N, 0.0, 0.0))
	_loop_sweep(b, path, func(_p: Vector3) -> Vector3: return Vector3.UP, 8, func(_i: int, j: int) -> Vector2:
		# a flat band (thin out, tall up), its edges rounded: x outward (along the loop's side), y up
		var a := TAU * (j + 0.5) / 8.0
		var c := cos(a)
		var s := sin(a)
		return Vector2(-(0.0012 + 0.0026 * signf(c) * pow(absf(c), 0.4)), CR_H * 0.5 * signf(s) * pow(absf(s), 0.5)))
	# ---- the rays (part 0, COLOR.a 0.5: glowing toward their tips): rising all round from the band's top edge
	for k in RAYS_N:
		var th := TAU * (k + 0.5) / RAYS_N
		var front := 0.5 + 0.5 * cos(th)
		var len := lerpf(0.045, 0.082, front) * (1.0 if k % 2 == 0 else 0.7)
		var root := _cr_pt(fit, th, -0.001, CR_H * 0.3)
		var outv := Vector3(sin(th), 0.0, cos(th))
		var dir := (Vector3.UP + outv * 0.42).normalized()
		var tip := root + dir * len
		var sidev := Vector3(cos(th), 0.0, -sin(th))
		b.group()
		b.paint(Color(1, 1, 1, 0.5), 0.0)
		var w := 0.0085 * (1.0 if k % 2 == 0 else 0.8)
		var dpt := 0.0024
		var i0: int = b.add(root + sidev * w, Vector2(-1, 0))
		var i1: int = b.add(root - sidev * w, Vector2(1, 0))
		var i2: int = b.add(root + outv * dpt, Vector2(0, 0))
		var i3: int = b.add(root - outv * dpt, Vector2(0, 0))
		var i4: int = b.add(tip, Vector2(0, 1))
		b.tri(i0, i2, i4, outv + sidev)
		b.tri(i2, i1, i4, outv - sidev)
		b.tri(i1, i3, i4, -outv - sidev)
		b.tri(i3, i0, i4, -outv + sidev)
	# ---- leaves (part 3) tucked between the flowers
	for e: Array in [[0.32, 0.6, 0.05], [-0.32, -0.6, 0.05], [0.92, 0.75, 0.044], [-0.92, -0.75, 0.044], [1.42, 0.9, 0.038],
			[-1.42, -0.9, 0.038]]:
		_crown_leaf(b, fit, float(e[0]), float(e[1]), float(e[2]))
	# ---- the sunflowers across his brow: [angle round from his front, disk radius]
	for e: Array in [[0.0, 0.0205], [0.6, 0.0165], [-0.6, 0.0165], [1.13, 0.0128], [-1.13, 0.0128]]:
		_sunflower(b, fit, float(e[0]), float(e[1]))
	# ---- the bee (parts 4, 5), built at its orbit's start (on his left, flying toward his front); CROWN_SHADER flies it
	_bee(b, Vector3(BEE_R, BEE_Y, 0.0))
	_cache[key] = b.commit_rigid()
	return _cache[key]


static func _crown_leaf(b, fit: Array, th: float, turn: float, len: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 1), 3.0)
	var root := _cr_pt(fit, th, 0.006, 0.0)
	var outv := Vector3(sin(th), 0.0, cos(th))
	var sidev := Vector3(cos(th), 0.0, -sin(th))
	var dir := (sidev * sin(turn) + Vector3.UP * cos(turn) * 0.55 + outv * 0.12).normalized()
	var perp := outv.cross(dir).normalized()
	var rows := []
	var uvs := []
	for i in 6:
		var t := float(i) / 5.0
		var w := len * 0.2 * sin(PI * pow(t, 0.8))
		var row := []
		var uvr := []
		for v: float in [-1.0, 0.0, 1.0]:
			var p := root + dir * len * t + perp * w * v + outv * (0.004 * (1.0 - v * v) * sin(PI * t) + 0.008 * t * t)
			row.append(p)
			uvr.append(Vector2(v, t))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(_p: Vector3) -> Vector3: return outv, false, uvs)


# A sunflower on the circlet at angle th: a domed brown disk (part 2, UV over its face -1..1), two rings of petals
# (part 1, UV across -1..1 / along 0..1), a green back (part 3).
static func _sunflower(b, fit: Array, th: float, rd: float) -> void:
	var outv := Vector3(sin(th), 0.0, cos(th))
	var nrm := (outv + Vector3.UP * 0.22).normalized()
	var c := _cr_pt(fit, th, 0.011 + rd * 0.25, 0.004)
	var ax: Array = _across(nrm)
	var e1: Vector3 = ax[0]
	var e2: Vector3 = ax[1]
	# the green back
	b.group()
	b.paint(Color(1, 1, 1, 1), 3.0)
	_lathe(b, c - nrm * 0.003, -nrm, e1, [[0.0, 0.006], [rd * 0.7, 0.005], [rd * 1.05, 0.001], [rd * 1.12, -0.002]], 14)
	# petals: an outer ring and an inner ring between them, each petal cupped and curling back a little at its tip
	for ring in 2:
		var cnt := 15
		var lp := rd * (1.45 if ring == 0 else 1.22)
		var wp := rd * (0.3 if ring == 0 else 0.27)
		for k in cnt:
			var a := TAU * (k + 0.5 * ring) / cnt + th * 0.7
			var dir := e1 * cos(a) + e2 * sin(a)
			var perp := nrm.cross(dir).normalized()
			var seed := K.hash1(k * 3.7 + ring * 11.0 + th * 13.0)
			var lpk := lp * (0.9 + 0.2 * seed)
			b.group()
			b.paint(Color(seed, 1, 1, 1), 1.0)
			var rows := []
			var uvs := []
			for i in 4:
				var t := float(i) / 3.0
				var w := wp * sin(PI * minf(0.15 + t * 0.95, 1.0)) * (1.0 - 0.25 * t)
				var row := []
				var uvr := []
				for v: float in [-1.0, 0.0, 1.0]:
					var lift := (0.0016 * (1.0 - v * v) - 0.002 * t * t) * (1.0 if ring == 0 else 0.6) - 0.0015 * ring
					var p := c + dir * (rd * 0.82 + lpk * t) + perp * w * v + nrm * (lift - 0.0012 * ring - 0.004 * t * t * (1.0 - ring))
					row.append(p)
					uvr.append(Vector2(v, t))
				rows.append(row)
				uvs.append(uvr)
			b.grid(rows, func(_p: Vector3) -> Vector3: return nrm, false, uvs)
	# the disk: a shallow dome of seeds
	b.group()
	b.paint(Color(1, 1, 1, 1), 2.0)
	_lathe(b, c, nrm, e1, [[rd * 1.02, -0.002], [rd, 0.0015], [rd * 0.85, 0.0042], [rd * 0.55, 0.0062], [rd * 0.001, 0.0072]], 18, true)


# ---- the bee: orbiting his crown (CROWN_SHADER turns it round the holder's axis and flaps its wings)
const BEE_R := 0.2
const BEE_Y := 0.06


static func _bee(b, at: Vector3) -> void:
	# flying toward his front (+z) on his left (+x): body along z
	var bs := Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK)
	b.group()
	b.paint(Color(1, 1, 1, 1), 4.0)
	_ellipsoid(b, at + Vector3(0, 0, -0.002), bs, Vector3(0.0085, 0.0085, 0.0125), 7, 10)    # the abdomen and thorax
	b.group()
	_ellipsoid(b, at + Vector3(0, 0.0012, 0.0115), bs, Vector3(0.0058, 0.0056, 0.0055), 5, 8)  # the head
	# wings (part 5): two small ovals each side, lifted, UV2.x how far from the root (the shader flaps by it)
	for sd: float in [-1.0, 1.0]:
		for w in 2:
			b.group()
			b.paint(Color(1, 1, 1, 1), 5.0)
			var root := at + Vector3(sd * 0.004, 0.0068, 0.003 - 0.004 * w)
			var spread := Vector3(sd * 0.95, 0.32, -0.35 - 0.25 * w).normalized()
			var len := 0.016 - 0.004 * w
			var rows := []
			var uv2 := []
			for i in 4:
				var t := float(i) / 3.0
				var ww := len * 0.34 * sin(PI * minf(0.1 + t, 1.0))
				var row := []
				var u2 := []
				for v: float in [-1.0, 1.0]:
					var q := root + spread * len * t + Vector3(0, 0, 1) * ww * v * 0.9
					row.append(q)
					u2.append(Vector2(t, sd))
				rows.append(row)
				uv2.append(u2)
			b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3.UP, false, [], uv2)


# Gold that glows a little toward the rays' tips; petals of warm yellow deepening to orange at their roots, fine veins;
# the disk a spiral of seeds, gold-green at its middle; leaves; the bee striped, its wings clear and flickering.
const CROWN_SHADER := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col;
uniform vec3 petal_col; uniform vec3 petal_dark_col; uniform vec3 disk_col; uniform vec3 disk_hi_col; uniform vec3 leaf_col;
uniform vec3 bee_col; uniform vec3 bee_dark_col; uniform vec3 sun_col;
varying vec3 rp;
varying float part;
varying vec4 vc;

const float BEE_R = $BEE_R;
const float BEE_Y = $BEE_Y;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vc = COLOR;
	if (part > 3.5) {
		// the bee: wings flap; the whole bee wanders round the crown (a lap every seven seconds or so), bobbing,
		// drifting in and out, turned along its way
		vec3 p = VERTEX;
		if (part > 4.5) {
			float flap = sin(TIME * 62.0 + UV2.y);
			p.y += UV2.x * 0.011 * flap;
		}
		float t = TIME;
		float ang = -t * 0.85 - 0.35 * sin(t * 0.37);
		float rr = 1.0 + 0.1 * sin(t * 1.3) + 0.05 * sin(t * 2.9);
		float bob = 0.012 * sin(t * 3.1) + 0.007 * sin(t * 7.3);
		vec3 c0 = vec3(BEE_R, BEE_Y, 0.0);
		vec3 lp = p - c0;
		// (a little bank into the turn)
		float bank = -0.25;
		lp = vec3(lp.x * cos(bank) - lp.y * sin(bank), lp.x * sin(bank) + lp.y * cos(bank), lp.z);
		vec3 q = vec3(BEE_R * rr, BEE_Y + bob, 0.0) + lp;
		float ca = cos(ang);
		float sa = sin(ang);
		VERTEX = vec3(q.x * ca + q.z * sa, q.y, -q.x * sa + q.z * ca);
		vec3 nn = NORMAL;
		NORMAL = vec3(nn.x * ca + nn.z * sa, nn.y, -nn.x * sa + nn.z * ca);
	}
}

float h1(float n) { n = fract(n * 0.1031); n *= n + 33.33; n *= n + n; return fract(n); }

vec3 goldc(vec3 n, vec3 view, mat4 ivm) {
	vec3 rv = (ivm * vec4(reflect(-view, n), 0.0)).xyz;
	float sky = smoothstep(-0.3, 0.8, rv.y);
	float fres = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	vec3 c = mix(gold_dark_col, gold_col, 0.45 + 0.55 * sky);
	return mix(c, gold_hi_col, fres * 0.45 + 0.25 * pow(sky, 6.0));
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 c = vec3(1.0);
	vec3 emit = vec3(0.0);
	float rough = 0.6;
	float metal = 0.0;
	float spec = 0.4;
	float alpha_tr = 0.0;
	if (part < 0.5) {
		c = goldc(n, VIEW, INV_VIEW_MATRIX);
		rough = 0.26;
		metal = 0.6;
		spec = 0.6;
		emit = gold_col * 0.06;
		if (vc.a < 0.75) {
			// a ray: brighter and glowing toward its tip, a fine ridge down its middle
			float t = UV.y;
			c = mix(c, gold_hi_col, smoothstep(0.55, 1.0, t) * 0.5);
			emit = mix(gold_col * 0.1, sun_col * 0.55, smoothstep(0.3, 1.0, t));
		}
	} else if (part < 1.5) {
		// a petal: warm yellow, deepening to orange at its root, fine veins along it, each a touch its own
		float t = UV.y;
		float v = UV.x;
		c = mix(petal_dark_col, petal_col, smoothstep(0.0, 0.45, t));
		c *= 0.94 + 0.1 * h1(vc.r * 97.0);
		float vein = 0.5 + 0.5 * sin(v * 18.0);
		c *= 0.94 + 0.06 * mix(vein, 0.5, smoothstep(0.3, 0.9, fwidth(v * 18.0)));
		c = mix(c, c * 1.08, smoothstep(0.7, 1.0, t) * 0.5);
		rough = 0.55;
		spec = 0.3;
		emit = petal_col * 0.05;
	} else if (part < 2.5) {
		// the disk: seeds in spirals (the golden angle), a gold-green middle, a darker rim
		vec2 q = UV;
		float r = length(q);
		float ang = atan(q.y, q.x);
		float k = r * r * 60.0;
		float sp1 = 0.5 + 0.5 * sin(ang * 13.0 + k * 2.2);
		float sp2 = 0.5 + 0.5 * sin(-ang * 21.0 + k * 2.6);
		float seeds = sp1 * sp2;
		seeds = mix(seeds, 0.3, smoothstep(0.4, 1.4, fwidth(ang * 13.0 + k * 2.2)));
		c = mix(disk_col * 0.7, disk_col * 1.6, seeds);
		c = mix(c, disk_hi_col, (1.0 - smoothstep(0.0, 0.35, r)) * 0.7);
		c = mix(c, disk_col * 0.6, smoothstep(0.82, 1.0, r));
		rough = 0.85;
		spec = 0.2;
	} else if (part < 3.5) {
		// a leaf (and the flowers' green backs): a midrib, lighter toward the tip
		c = leaf_col * (0.85 + 0.25 * smoothstep(0.0, 1.0, UV.y));
		c = mix(c, leaf_col * 1.35, (1.0 - smoothstep(0.0, 0.12, abs(UV.x))) * 0.5);
		rough = 0.55;
		spec = 0.35;
	} else if (part < 4.5) {
		// the bee: fuzzy gold and black stripes, black head, a fuzz of light round her edge
		float z = rp.z;
		float stripe = step(0.5, fract((z + 0.02) * 95.0));
		c = mix(bee_col, bee_dark_col, stripe * step(z, 0.0055));
		if (z > 0.0068) { c = bee_dark_col; }
		float fz = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.0);
		c += bee_col * fz * 0.35;
		rough = 0.8;
		spec = 0.2;
	} else {
		// wings: clear, a faint shimmer at the edges
		float fz = pow(1.0 - clamp(abs(dot(n, VIEW)), 0.0, 1.0), 1.5);
		c = mix(vec3(0.86, 0.93, 1.0), vec3(1.0, 0.96, 0.85), fz);
		rough = 0.15;
		spec = 0.6;
		emit = vec3(0.1, 0.12, 0.14);
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = pow(emit, vec3(2.2));
}
"""


# ================================================================ his wings: gilded feathers, in span sections

const WING_ROOT := Vector3(0.09, 1.72, -0.165)
const WING_SCALE := 1.32
const G_ELBOW := Vector2(0.2, 0.32)
const G_WRIST := Vector2(0.44, 0.68)
const G_HAND := Vector2(0.68, 0.64)
const T_WRIST := 2.0 / 3.0


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var pal := {}
	for key in ["saffron", "saffron_dark", "sun"]:
		pal[key + "_col"] = Color(PALETTE[key])
	pal["gold_col"] = Color(PALETTE["wing"])
	pal["gold_dark_col"] = Color(PALETTE["wing_dark"])
	pal["gold_hi_col"] = Color(PALETTE["wing_hi"])
	var mat := K.material("summer_wing", WING_SHADER, pal)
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
	return n


# A joint of the wing (its plane's point) in the wing node's space.
static func _wj(q: Vector2, side: float) -> Vector3:
	return _wing_warp(Vector3(q.x * side, q.y, 0.0), side) * WING_SCALE


static func _wing_warp(p: Vector3, side: float) -> Vector3:
	var out := absf(p.x)
	var z := -0.12 * out * out - 0.04 * maxf(-p.y, 0.0) * out
	# (the wing rides the chest, the robe the hips and thighs: where the long inner feathers hang down past his waist
	# they lie back over the robe, WING_CLEAR behind it, never in it (glass_saint.gd's rule, Dec 8). Measured with the
	# wing folded back as wing_motion.gd holds it (WING_FOLD: between standing and running) and moved straight back from
	# there, so the fold never swings the moved feathers in across his spine into the other wing. The whole thickness
	# of the wing moves together, so the feathers keep their layers.)
	var root := Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
	var folded := root + Basis(Vector3.UP, side * WING_FOLD) * (Vector3(p.x, p.y, z) * WING_SCALE)
	var push := _robe_push(folded.x, folded.y, folded.z) / WING_SCALE
	return Vector3(p.x + side * sin(WING_FOLD) * push, p.y, p.z + z - cos(WING_FOLD) * push)


# How far a point of the wing's sheet at (x, y, z) (model space) must move back to be WING_CLEAR behind the robe: a soft
# ramp (no crease where the push begins), from a grid of the robe's back made once.
const WING_CLEAR := 0.035
const WING_FOLD := 0.7
const CLEAR_SOFT := 0.025


static func _robe_push(x: float, y: float, z: float) -> float:
	if y > 1.44 or y < 0.9:
		return 0.0
	# (x -0.45..0.45 every 2 cm, y 0.9..1.44 every 2 cm: the wing never reaches lower)
	if not _cache.has("robe_back"):
		var gg := PackedFloat32Array()
		for i in 46:
			for j in 28:
				gg.append(_robe_back(-0.45 + 0.02 * i, 0.9 + 0.02 * j))
		_cache["robe_back"] = gg
	var gb: PackedFloat32Array = _cache["robe_back"]
	var fx := clampf((x + 0.45) / 0.02, 0.0, 44.999)
	var fy := clampf((y - 0.9) / 0.02, 0.0, 26.999)
	var i0 := int(fx)
	var j0 := int(fy)
	var tx := fx - i0
	var ty := fy - j0
	var bk := lerpf(lerpf(gb[i0 * 28 + j0], gb[i0 * 28 + j0 + 1], ty), lerpf(gb[(i0 + 1) * 28 + j0], gb[(i0 + 1) * 28 + j0 + 1], ty), tx)
	var s := z - (bk - WING_CLEAR)
	if s <= -CLEAR_SOFT:
		return 0.0
	if s >= CLEAR_SOFT:
		return s
	return (s + CLEAR_SOFT) * (s + CLEAR_SOFT) / (4.0 * CLEAR_SOFT)


# The robe's back surface (z) behind the point (x, y) (the sash's over it at the waist); 1 (nothing to clear) where x is
# beyond its side.
static func _robe_back(x: float, y: float) -> float:
	var sd := 1.0 if x >= 0.0 else -1.0
	var lo := PI      # (x 0)
	var hi := PI - sd * PI * 0.5   # (his side)
	if absf(_skirt_pt(y, hi).x) < absf(x):
		return 1.0
	for k in 12:
		var m := (lo + hi) * 0.5
		if absf(_skirt_pt(y, m).x) < absf(x):
			lo = m
		else:
			hi = m
	var zb := _skirt_pt(y, (lo + hi) * 0.5).z
	if y > SASH_LO - 0.01:
		zb -= SASH_D
	return zb


# The leading edge at t (0 the shoulder, 1/3 the elbow, 2/3 the wrist, 1 the hand's tip): one smooth curve.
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


# Across the wing at t: in its plane, square to the leading edge, toward the trailing edge.
static func _edge_dn(t: float) -> Vector2:
	var tg := (_edge(minf(t + 0.01, 1.0)) - _edge(maxf(t - 0.01, 0.0))).normalized()
	var dn := Vector2(tg.y, -tg.x)
	return dn if dn.y <= 0.0 else -dn


# The way a feather rooted at t points (angle in the wing's plane, 0 straight out, -PI/2 straight down): the
# secondaries hang down and a little in toward him, the primaries fan out from the wrist toward the tip.
static func _dir_a(t: float) -> float:
	if t < T_WRIST:
		return lerpf(-1.56, -1.34, t / T_WRIST)
	return lerpf(-1.36, -0.56, pow((t - T_WRIST) / (1.0 - T_WRIST), 0.95))


# The section a feather rooted at edge fraction t belongs to.
static func _sec(t: float) -> int:
	return 0 if t < 1.0 / 3.0 else (1 if t < T_WRIST else 2)


# How deep the wing's layers are at t (thick over the arm, thinner over the hand).
static func _thick(t: float) -> float:
	return 0.62 * lerpf(1.0, 0.5, smoothstep(0.5, 1.0, t))


# A layer's own small step at t (each feather a hair deeper than the one before it toward the tip, so neighbours in
# a row never share a plane). `face` 1 above, -1 beneath.
static func _stagger(t: float, face: float) -> float:
	return (-0.006 + 0.008 * t) * face


static var _edge_pts := PackedVector2Array()


# The colour fields at q: [paleness above (white toward the leading edge), greyness beneath (deeper in the wing)].
static func _fields(q: Vector2) -> Vector2:
	if _edge_pts.is_empty():
		for i in 61:
			_edge_pts.append(_edge(float(i) / 60.0))
	var d := INF
	for i in 60:
		var a := _edge_pts[i]
		var ab := _edge_pts[i + 1] - a
		var h := clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		d = minf(d, q.distance_to(a + ab * h))
	return Vector2(0.75 * (1.0 - smoothstep(0.015, 0.13, d)) + 0.12 * smoothstep(0.1, 0.0, q.x) * smoothstep(-0.2, 0.1, q.y),
			smoothstep(0.08, 0.38, d))


# One feather: a vane from `root` along `dir`, `len` long, `hw` its half width (the leading vane `outer` times that),
# rows at `us` along it, columns at `vs` across. shape: 0 a primary (tapering to a rounded point, emarginated when
# `em` > 0), 1 a secondary (blunt, rounded), 2 a covert (short, round). z: its depth; cup lifts its middle, drop
# lowers its tip (toward `face`'s underside), curve bends it back along its length. UV = (across -1..1, along 0..1),
# UV2 = (seed, length), COLOR = (pos, paleness above, greyness beneath, 1), part = kind.
static func _vane(b, side: float, root: Vector2, dir: Vector2, len: float, hw: float, outer: float, z: float, shape: int,
		kind: float, seed: float, pos: float, us: Array, vs: Array, cup: float, drop: float, curve := 0.0, em := 0.0) -> void:
	b.group()
	var perp := Vector2(-dir.y, dir.x)      # (toward the wing's tip / leading edge: the narrow outer vane's side)
	var idx := []
	for u: float in us:
		var w: float
		if shape == 0:
			w = hw * (0.5 + 0.5 * smoothstep(0.0, 0.16, u)) * (1.0 - 0.32 * em * smoothstep(0.42, 0.72, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.7, 0.0) / 0.3, 2.0)))
		elif shape == 1:
			w = hw * (0.55 + 0.45 * smoothstep(0.0, 0.14, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.8, 0.0) / 0.2, 2.0)))
		else:
			w = hw * (0.62 + 0.38 * smoothstep(0.0, 0.3, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.5, 0.0) / 0.5, 2.0)))
		var c := root + dir * len * u - perp * len * curve * u * u
		var row := []
		for v: float in vs:
			var q: Vector2 = c + perp * w * v * (outer if v > 0.0 else 1.0)
			var zz := z - cup * len * (1.0 - v * v) + drop * pow(u, 1.5)
			var f := _fields(q)
			b.paint(Color(pos, f.x, f.y, 1.0), kind)
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, zz), side) * WING_SCALE, Vector2(v, u), Vector2(seed, len)))
		idx.append(row)
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)


const US_PRIMARY := [0.0, 0.12, 0.28, 0.44, 0.58, 0.7, 0.8, 0.88, 0.94, 0.98, 1.0]
const US_SECONDARY := [0.0, 0.22, 0.44, 0.64, 0.8, 0.9, 0.96, 1.0]
const US_COVERT := [0.0, 0.55, 0.86, 1.0]
const VS_FLIGHT := [-1.0, -0.3, 0.3, 1.0]
const VS_COVERT := [-1.0, 0.0, 1.0]


static func _wing_meshes(side: float) -> Array:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var bags := [K.Bag.new(), K.Bag.new(), K.Bag.new()]
	for bg in bags:
		bg.use(["chest"])
	# ---- primaries: ten, from the hand, fanned and separate at their tips, the outer ones longest
	for i in 10:
		var s := float(i) / 9.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.022
		var a := lerpf(-1.38, -0.56, pow(s, 0.95))
		var len := lerpf(0.52, 0.84, s) - 0.07 * pow(s, 5.0)
		var z := (0.001 + 0.007 * s) * _thick(t)
		_vane(bags[2], side, root, Vector2(cos(a), sin(a)), len, 0.045, 0.5, z, 0, 0.0, K.hash1(i + 0.5), s, US_PRIMARY, VS_FLIGHT,
				0.008, 0.045 * len * _thick(t), 0.03, smoothstep(0.6, 1.0, s))
	# ---- secondaries and tertials: along the forearm and arm, hanging to a white trailing edge
	for i in 21:
		var f := float(i) / 20.0
		var t := lerpf(T_WRIST - 0.015, 0.025, f)       # from the wrist in toward him
		var root := _edge(t) + _edge_dn(t) * 0.045
		var a := _dir_a(t)
		var len := lerpf(0.5, 0.45, smoothstep(0.0, 0.6, f)) + 0.05 * smoothstep(0.75, 1.0, f)
		var out := smoothstep(0.06, 0.3, root.x)       # (the innermost ones hang straight, clear of his back)
		var z := (-0.002 + _stagger(t, 1.0)) * _thick(t)
		_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, 0.05, 0.78, z, 1, 1.0, K.hash1(i + 20.5), f, US_SECONDARY,
				VS_FLIGHT, 0.006, 0.035 * len * out, 0.015)
	# ---- coverts, above (face 1) and beneath (face -1): rows of [kind of row, offset behind the edge, length, half
	# width, count, t from, t to, layer depth]
	for face: float in [1.0, -1.0]:
		var rows := [
			["greater", 0.1, 0.2, 0.034, 21, 0.01, T_WRIST - 0.01, 0.013],
			["primary", 0.045, 0.19, 0.026, 10, T_WRIST + 0.005, 0.97, 0.016],
			["median", 0.068, 0.13, 0.03, 19, 0.0, T_WRIST - 0.02, 0.021],
			["lesser", 0.036, 0.085, 0.027, 18, 0.0, T_WRIST - 0.02, 0.029],
			["marginal", 0.012, 0.06, 0.021, 26, 0.0, 0.975, 0.037],
		]
		for r: Array in rows:
			if face < 0.0 and r[0] == "median":
				continue        # (beneath: greater, lesser and marginal underwing coverts)
			var cnt: int = r[4]
			for i in cnt:
				var t := lerpf(float(r[5]), float(r[6]), (float(i) + 0.5) / cnt)
				var dn := _edge_dn(t)
				var root := _edge(t) + dn * float(r[1])
				var a := _dir_a(t) + (0.12 if r[0] == "marginal" else 0.0)
				var len: float = float(r[2]) * lerpf(1.0, 0.8, smoothstep(T_WRIST, 1.0, t))
				var z := (-float(r[7]) * face + _stagger(t, face)) * _thick(t)
				_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, float(r[3]), 0.9, z, 2, 2.0,
						K.hash1(i * 7.3 + float(r[1]) * 131.0 + face), t, US_COVERT, VS_COVERT, 0.008 * face, 0.002 * face)
		# the alula: three small stiff feathers at the wrist, lying along the hand's leading edge
		for i in 3:
			var t := T_WRIST + 0.01
			var a := -0.18 - 0.12 * i
			_vane(bags[2], side, _edge(t) + _edge_dn(t) * (0.006 + 0.006 * i), Vector2(cos(a), sin(a)), 0.075 - 0.012 * i, 0.014,
					0.6, (-0.05 * face - 0.002 * i * face) * _thick(t), 2, 2.0, K.hash1(i + 40.0 + face), t, US_COVERT, VS_COVERT,
					0.01 * face, 0.002 * face)
	_edge_tube(bags, side)
	var out := []
	for bg in bags:
		out.append(bg.commit_rigid())
	_cache[key] = out
	return out


# The wing's leading edge: a soft rounded edge over the bones, one per section, from just in front of the edge line
# back over the marginal coverts' roots (above and beneath), slimmer toward the tip. COLOR.a: 1 its upper side.
static func _edge_tube(bags: Array, side: float) -> void:
	var sides := 8
	var n := 8
	for k in 3:
		var b = bags[k]
		b.group()
		var ids := []
		var cens := []
		for i in n:
			var t := (float(k) + float(i) / (n - 1)) / 3.0
			var e := _edge(t)
			var dn := _edge_dn(t)
			var endk := sqrt(1.0 - smoothstep(0.9, 1.0, t))       # (closing to a point at the very tip)
			var aw := 0.021 * lerpf(1.0, 0.6, smoothstep(0.5, 1.0, t)) * endk
			var az := 0.047 * _thick(t) * endk
			var cen := e + dn * 0.012
			var row := []
			for j in sides:
				var ph := TAU * j / sides
				var q := cen + dn * aw * cos(ph)
				var f := _fields(q)
				b.paint(Color(t, f.x, f.y, smoothstep(0.35, -0.35, sin(ph))), 3.0)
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


# Gilded feathers: gold leaf that catches the light (the room faked from the reflected view, as the gold's), pale gold
# toward the leading edge, deep gold out to the flight feathers' tips, which brighten as if the sun were behind them;
# barbs drawn along each vane, a darker quill; a warm saffron-amber under the wing.
const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col; uniform vec3 saffron_col; uniform vec3 saffron_dark_col;
uniform vec3 sun_col;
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
	vec3 n = normalize(NORMAL);
	vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	float sky = smoothstep(-0.3, 0.8, rv.y);
	float fres = pow(1.0 - clamp(abs(dot(n, VIEW)), 0.0, 1.0), 3.0);
	// the gold: lit by the faked room, a fresnel sheen at grazing angles
	vec3 base = mix(gold_dark_col, gold_col, 0.42 + 0.58 * sky);
	base = mix(base, gold_hi_col, fres * 0.4 + 0.22 * pow(sky, 6.0));
	vec3 col = base;
	float shine = 1.0;
	if (kind > 2.5) {
		// the leading edge: pale gold, tiny feathers over it in offset scallops
		col = mix(base, gold_hi_col, 0.35);
		vec2 sp = vec2(UV.y * 150.0, UV.x * 14.0);
		sp.x += 0.5 * floor(sp.y);
		float sc = length(vec2(fract(sp.x) - 0.5, (fract(sp.y) - 0.15) * 0.6));
		float scf = smoothstep(0.25, 0.9, fwidth(sp.x));
		col *= mix(0.9 + 0.12 * smoothstep(0.15, 0.5, sc), 0.97, scf);
	} else {
		float av = abs(v);
		// paler toward the leading edge, deeper gold out along the flight feathers
		col = mix(base, mix(base, gold_hi_col, 0.4), pale * 0.6);
		if (kind < 1.5) { col = mix(col, col * vec3(0.95, 0.86, 0.7), smoothstep(0.2, 0.8, u) * 0.3 * (1.0 - pale)); }
		if (!top) {
			// beneath: warm saffron-amber, softer and less metal
			col = mix(col, mix(gold_col, saffron_col, 0.35 + 0.3 * deep), 0.3);
			shine = 0.6;
		}
		// barbs sweeping out from the quill toward the tip (faded where they would shimmer)
		float ph = (u * len - av * 0.025) * 650.0;
		float barbs = 0.5 + 0.5 * sin(ph + seed * 40.0);
		barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(ph) / 6.2832));
		col *= 0.94 + 0.1 * barbs;
		// the quill: a fine darker gold line
		float rw = mix(0.03, 0.008, u);
		float rl = (1.0 - smoothstep(rw, rw + 2.0 * fwidth(v), av)) * (1.0 - smoothstep(0.75, 0.95, u));
		col = mix(col, gold_dark_col * 0.85, rl * 0.5);
		// sunlit tips on the flight feathers
		if (kind < 1.5) {
			col = mix(col, gold_hi_col * 1.05, smoothstep(0.82, 0.97, u) * (kind < 0.5 ? 0.55 : 0.4));
		}
		// soft shading: the covered root darker, the vane's edge a touch darker, each feather a hair different
		col *= 1.0 - 0.18 * (1.0 - smoothstep(0.0, 0.45, u)) * (kind > 1.5 ? 0.7 : 1.0);
		col *= 1.0 - 0.08 * smoothstep(0.7, 1.0, av);
		col *= 0.95 + 0.1 * h1(seed * 29.0);
	}
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = mix(0.6, 0.38, shine);
	METALLIC = 0.32 * shine;
	SPECULAR = 0.5;
	// a faint warm glow, more toward the tips (the summer light in them)
	EMISSION = pow(sun_col, vec3(2.2)) * (0.025 + 0.05 * smoothstep(0.75, 1.0, u) * step(kind, 1.5));
	BACKLIGHT = pow(gold_col, vec3(2.2)) * 0.16;
}
"""

# ================================================================ the material

static func material(skin: String, two_sided: bool) -> ShaderMaterial:
	var params := {"skin_col": Color(skin)}
	for k in PALETTE:
		if k != "skin":
			params[k + "_col"] = Color(PALETTE[k])
	return K.material("season_summer" + ("2" if two_sided else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")) + _code(), params)


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var s := SHADER.replace("$SLEEVE_X", "%.4f" % SLEEVE_X).replace("$HEM_Y", "%.4f" % HEM_Y)
	s = s.replace("$SKIRT_TOP", "%.4f" % SKIRT_TOP)
	_cache["code"] = s
	return s


const SHADER := """
uniform vec3 skin_col;
uniform vec3 linen_col; uniform vec3 linen_shade_col;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col;
uniform vec3 saffron_col; uniform vec3 saffron_dark_col;
uniform vec3 sky_col; uniform vec3 sun_col; uniform vec3 sole_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

const float SLEEVE_X = $SLEEVE_X;
const float HEM_Y = $HEM_Y;
const float SKIRT_TOP = $SKIRT_TOP;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float ih(ivec3 c) {
	uint h = uint(c.x) * 374761393u + uint(c.y) * 668265263u + uint(c.z) * 2147483647u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	h = h ^ (h >> 16u);
	return float(h & 65535u) / 65535.0;
}
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float tooth(float f) { return 1.0 - abs(2.0 * fract(f) - 1.0); }

// polished gold: the room's light faked from the reflected view (so it never mirrors the flat preview sky brown)
vec3 goldc(vec3 n, vec3 view, mat4 ivm) {
	vec3 rv = (ivm * vec4(reflect(-view, n), 0.0)).xyz;
	float sky = smoothstep(-0.3, 0.8, rv.y);
	float fres = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	vec3 c = mix(gold_dark_col, gold_col, 0.45 + 0.55 * sky);
	return mix(c, gold_hi_col, fres * 0.45 + 0.25 * pow(sky, 6.0));
}

// sun-bleached linen: a fine plain weave, slubs running across it, soft blotches; shading warmly toward its turning
// edges and undersides, so it reads as cloth and never blows out to flat white
vec3 linen(vec3 p, vec3 n, vec3 view, mat4 ivm) {
	float k = 2600.0;
	float wv = (0.5 + 0.5 * sin(p.y * k)) * (0.5 + 0.5 * sin((p.x + p.z) * k));
	wv = mix(wv, 0.25, smoothstep(0.3, 1.0, fwidth(p.y * k)));
	float slub = n3(vec3(p.x * 60.0, p.y * 1400.0, p.z * 60.0));
	slub = mix(slub, 0.5, smoothstep(0.4, 1.2, fwidth(p.y * 1400.0)));
	float blot = n3(p * 22.0);
	vec3 c = linen_col * (0.955 + 0.04 * wv + 0.035 * (slub - 0.5) + 0.03 * blot);
	float facing = clamp(dot(n, view), 0.0, 1.0);
	vec3 wn = (ivm * vec4(n, 0.0)).xyz;
	c = mix(linen_shade_col, c, 0.5 + 0.5 * pow(facing, 0.55));
	c *= 0.86 + 0.14 * smoothstep(-0.7, 0.6, wn.y);
	return c;
}

vec3 skin(vec3 p) { return skin_col * (0.97 + 0.05 * n3(p * 120.0)); }

// a little sun: a disc and rays, d from its middle (q in its own units: 1 its rays' reach)
float little_sun(vec2 q) {
	float r = length(q);
	float a = atan(q.y, q.x);
	float rays = smoothstep(0.75, 0.95, tooth(a * 8.0 / 6.2832 + 0.5)) * step(0.5, r) * (1.0 - smoothstep(0.85, 1.0, r - 0.05 * tooth(a * 8.0 / 6.2832 + 0.5)));
	float disc = 1.0 - smoothstep(0.38, 0.44, r);
	return clamp(max(disc, rays), 0.0, 1.0);
}

// the sun on his chest: a sleepy, happy face engraved in it (closed smiling eyes, a broad smile, warm cheeks)
vec4 sun_face(vec2 q) {
	float r = length(q);
	float eng = 0.0;
	eng = max(eng, band(r - 0.9, 0.025));
	eng = max(eng, band(r - 0.8, 0.012) * 0.7);
	// the eyes: closed, curving up (happy)
	for (int s = -1; s <= 1; s += 2) {
		vec2 e = q - vec2(0.3 * float(s), 0.2);
		float arc = band(length(e - vec2(0.0, -0.09)) - 0.15, 0.028) * step(-0.02, e.y);
		eng = max(eng, arc);
	}
	// the smile
	vec2 m = q - vec2(0.0, 0.08);
	float sm = band(length(m) - 0.42, 0.03) * step(m.y, -0.2) * step(abs(m.x), 0.34);
	eng = max(eng, sm);
	// rosy cheeks (warmer gold)
	float ck = 0.0;
	for (int s = -1; s <= 1; s += 2) {
		ck = max(ck, 1.0 - smoothstep(0.06, 0.14, length(q - vec2(0.46 * float(s), -0.12))));
	}
	return vec4(eng, ck, 0.0, 0.0);
}

void fragment() {
	vec3 c = vec3(1.0);
	float rough = 0.82;
	float spec = 0.3;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float rim = 0.1;
	vec3 nv = normalize(NORMAL);
	float a = vcol.a;
	if (part < 0.5) {
		c = skin(rp);
		rough = 0.5;
		spec = 0.42;
		back = skin_col * vec3(0.8, 0.4, 0.28) * 0.24;
		rim = 0.2;
	} else if (part < 1.5) {
		// the tunic, and the skin above its neckline (under the collar's edge: they meet out of sight)
		c = linen(rp, nv, VIEW, INV_VIEW_MATRIX);
		back = linen_col * 0.12;
		float sk = smoothstep(1.893, 1.899, rp.y);
		if (sk > 0.0) {
			c = mix(c, skin(rp), sk);
			rough = mix(rough, 0.5, sk);
			spec = mix(spec, 0.42, sk);
		}
	} else if (part < 2.5) {
		// the arm: the sleeve's linen in to SLEEVE_X, bare sun-browned skin beyond
		float ax = abs(rp.x);
		float sl = 1.0 - smoothstep(SLEEVE_X - 0.002, SLEEVE_X + 0.002, ax);
		c = mix(skin(rp), linen(rp, nv, VIEW, INV_VIEW_MATRIX), sl);
		rough = mix(0.5, 0.82, sl);
		spec = mix(0.42, 0.3, sl);
		back = mix(skin_col * vec3(0.8, 0.4, 0.28) * 0.24, linen_col * 0.12, sl);
		rim = mix(0.2, 0.1, sl);
	} else if (part < 3.5) {
		c = goldc(nv, VIEW, INV_VIEW_MATRIX);
		rough = 0.27;
		metal = 0.6;
		spec = 0.6;
		emit = gold_col * 0.04;
		if (a < 0.6) {
			// the sun's face: engraved lines darker, its cheeks warmer, the whole disc glowing softly
			vec4 f = sun_face(UV);
			c = mix(c, mix(c, sun_col * 1.1, 0.35), 1.0 - smoothstep(0.7, 0.9, length(UV)));
			c = mix(c, c * vec3(1.0, 0.7, 0.45), f.y * 0.45);
			c = mix(c, gold_dark_col * 0.7, f.x * 0.85);
			emit = sun_col * (0.3 + 0.16 * (1.0 - length(UV))) * (1.0 - f.x * 0.8);
		} else if (a < 0.85) {
			// engraved: grooves along it (one per ray, COLOR.r * 100 across), a double line near each edge, little suns
			float nr = floor(vcol.r * 100.0 + 0.5);
			float u = UV.x * nr;
			float v = UV.y;
			bool collar = nr > 20.0;
			float g0 = collar ? 0.05 : 0.22;
			float g1 = collar ? 0.3 : 0.86;
			float eng = band(fract(u) - 0.5, 0.014) * smoothstep(g0, g0 + 0.04, v) * (1.0 - smoothstep(g1 - 0.04, g1, v));
			if (!collar) {
				// (the caps and bracers: only a fine border, and the rays as faint lines on the bracers)
				eng = 0.0;
				if (nr > 10.0) { eng = max(band(v - 0.15, 0.008), band(fract(u) - 0.5, 0.012) * 0.6 * step(0.2, v) * step(v, 0.8)); }
			}
			c = mix(c, gold_dark_col, clamp(eng, 0.0, 1.0) * 0.5);
			rough = collar ? 0.33 : 0.3;
			if (collar) {
				// a row of sky-blue inlay dots round the upper tier
				float frontness = smoothstep(0.7, 0.85, abs(cos(6.2832 * UV.x)));
				float dot_ = (1.0 - smoothstep(0.1, 0.13, length(vec2(fract(u) - 0.5, (v - 0.62) * 3.2)))) * frontness;
				c = mix(c, sky_col, dot_ * 0.9);
				if (dot_ > 0.5) { metal = 0.0; rough = 0.15; emit = sky_col * 0.14; }
			}
		}
	} else if (part < 4.5) {
		// a sleeve's hem: linen, a gold-embroidered border round its edge (and inside the turn)
		c = linen(rp, nv, VIEW, INV_VIEW_MATRIX);
		float v = UV.y;
		float border = smoothstep(0.42, 0.46, v);
		float zig = band(v - 0.55 - 0.06 * (tooth(UV.x * 24.0) - 0.5), 0.02);
		vec3 gc = mix(gold_dark_col, gold_col, 0.5 + 0.5 * smoothstep(0.0, 0.8, (INV_VIEW_MATRIX * vec4(nv, 0.0)).y));
		c = mix(c, saffron_col * 0.95, border);
		c = mix(c, gc * 1.1, (band(v - 0.47, 0.012) + band(v - 0.7, 0.012) + zig) * border);
		back = linen_col * 0.12;
	} else if (part < 5.5) {
		// the robe: linen, a saffron panel down its front embroidered with little gold suns, a gold hem of rays
		c = linen(rp, nv, VIEW, INV_VIEW_MATRIX);
		back = linen_col * 0.12;
		float th = atan(rp.x, rp.z + 0.022);
		float y = rp.y;
		float pw = 0.052 + 0.03 * clamp((SKIRT_TOP - y) / 1.3, 0.0, 1.0);
		float ax = abs(rp.x);
		float front = step(0.0, rp.z);
		float in_p = (1.0 - smoothstep(pw - 0.001, pw + 0.001, ax)) * front;
		vec3 gc = mix(gold_dark_col, gold_col, 0.55 + 0.45 * smoothstep(-0.2, 0.8, (INV_VIEW_MATRIX * vec4(nv, 0.0)).y));
		{
			// gold-embroidered wheat: a stalk every few centimetres round him, each its own height and lean, a ripe ear
			// of paired grains and a few awns at its top (stitched gold, a darker outline so it holds on the white)
			float hy0 = y - HEM_Y;
			float rr = max(length(rp.xz), 0.05);
			float N = 52.0;
			float uu = (th / 6.2832 + 0.5) * N;
			vec3 wc = mix(gold_dark_col, gc * 1.05, 0.75);
			float wsum = 0.0;
			for (int o = -1; o <= 1; o++) {
				float cid = floor(uu) + float(o);
				int ci = int(mod(cid, N));
				float hs = ih(ivec3(ci, 3, 5));
				float hs2 = ih(ivec3(ci, 9, 1));
				float lx = (fract(uu) - 0.5 - float(o)) * 6.2832 * rr / N;
				float top = 0.2 + 0.17 * hs;
				float yy = hy0 - 0.06;
				float k = clamp(yy / top, 0.0, 1.0);
				float sx = lx - (hs2 - 0.5) * 0.045 * k * k;
				float stalk = band(sx, 0.0017) * step(0.0, yy) * step(yy, top - 0.045);
				// a leaf partway up, curving out
				float ly = yy - top * (0.35 + 0.2 * hs2);
				float ls = hs2 > 0.5 ? 1.0 : -1.0;
				float leaf = band(sx - ls * (ly * 0.55 + 18.0 * ly * ly), 0.0018 * (1.0 - smoothstep(0.0, 0.045, ly))) * step(0.0, ly) * step(ly, 0.045);
				float ey = yy - (top - 0.05);
				float ear = 0.0;
				if (ey > -0.006 && ey < 0.085) {
					for (int s = -1; s <= 1; s += 2) {
						float gi = floor((ey - float(s + 1) * 0.002) / 0.0085);
						for (int gj = 0; gj <= 1; gj++) {
							float gk = clamp(gi + float(gj), 0.0, 5.0);
							float taper = 1.0 - 0.35 * gk / 5.0;
							vec2 gcn = vec2(float(s) * 0.0036 * taper, (gk + 0.5) * 0.0085 + float(s + 1) * 0.002);
							vec2 gq = vec2(sx, ey) - gcn;
							float ca = 0.5 * float(s);
							gq = vec2(gq.x * cos(ca) - gq.y * sin(ca), gq.x * sin(ca) + gq.y * cos(ca));
							ear = max(ear, 1.0 - smoothstep(0.85, 1.05, length(gq / vec2(0.003 * taper, 0.0055))));
						}
					}
					ear = max(ear, band(sx, 0.0011) * step(ey, 0.052));
					for (int s = -1; s <= 1; s++) {
						float ay = ey - 0.046;
						ear = max(ear, band(sx - float(s) * ay * 0.32, 0.0005) * step(0.0, ay) * step(ay, 0.032 - 0.008 * abs(float(s))));
					}
				}
				wsum = max(wsum, max(max(stalk, leaf * 0.9), ear));
			}
			// little suns scattered over the white above the wheat (a half-drop lattice)
			float sv = (y - 0.62) / 0.17;
			float row = floor(sv);
			float su = (th / 6.2832 + 0.5) * 14.0 + 0.5 * mod(row, 2.0);
			vec2 sq = vec2((fract(su) - 0.5) * 6.2832 * rr / 14.0, (fract(sv) - 0.5) * 0.17) / 0.024;
			float sun_s = little_sun(sq) * step(0.62, y) * step(y, SKIRT_TOP - 0.07);
			wsum = max(wsum, sun_s);
			float far_w = smoothstep(0.004, 0.012, fwidth(y));
			c = mix(c, wc, clamp(wsum, 0.0, 1.0) * mix(0.95, 0.6, far_w));
			if (wsum > 0.6) { rough = 0.42; spec = 0.5; metal = 0.25; }
		}
		if (in_p > 0.0) {
			vec3 pc = saffron_col * (0.94 + 0.06 * n3(rp * 300.0));
			// little suns down it, every 13 cm
			float cell = (y - 0.2) / 0.13;
			vec2 q = vec2(rp.x / (pw * 0.62), (fract(cell) - 0.5) * 0.13 / (pw * 0.62));
			float ls = little_sun(q) * step(0.18, y);
			pc = mix(pc, gc, ls);
			// a gold line down each edge, a fine one inside it
			pc = mix(pc, gc, band(ax - pw + 0.005, 0.0028) + band(ax - pw + 0.012, 0.0011) * 0.8);
			c = mix(c, pc, in_p);
			if (ls * in_p > 0.5) { rough = 0.4; spec = 0.5; metal = 0.3; }
		}
		// the hem: a gold band of rays standing up from it, a saffron line over them
		float hy = y - HEM_Y;
		float ray_h = 0.058 * tooth(th * 36.0 / 6.2832 + 0.5);
		float hem = 1.0 - smoothstep(0.03 + ray_h - 0.001, 0.03 + ray_h + 0.001, hy);
		float line_ = band(hy - 0.108, 0.005);
		c = mix(c, saffron_col, line_);
		c = mix(c, gc, hem);
		if (hem > 0.5) { rough = 0.4; spec = 0.5; metal = 0.3; }
		c = mix(c, gold_dark_col, band(hy - 0.026, 0.0016) * 0.6);
	} else if (part < 6.5) {
		// saffron silk-linen: soft sheen across its folds, a gold fringe band at the sash's ends
		float facing = clamp(dot(nv, VIEW), 0.0, 1.0);
		c = mix(saffron_dark_col, saffron_col, 0.45 + 0.55 * pow(facing, 0.6));
		c *= 0.95 + 0.08 * n3(vec3(rp.x * 40.0, rp.y * 900.0, rp.z * 40.0));
		c = mix(c, saffron_col * 1.18, pow(1.0 - facing, 3.0) * 0.4);
		rough = 0.55;
		spec = 0.4;
		back = saffron_col * 0.18;
		if (rp.y < 1.34) {
			// an end: a gold band near its tip, a fringe below it
			float v = UV.y;
			vec3 gc = goldc(nv, VIEW, INV_VIEW_MATRIX);
			float gb = smoothstep(0.8, 0.82, v) * (1.0 - smoothstep(0.88, 0.9, v));
			c = mix(c, gc, gb);
			float fr = smoothstep(0.9, 0.91, v) * (0.5 + 0.5 * sin(UV.x * 120.0));
			c = mix(c, gc * 0.9, fr * 0.7);
			if (gb > 0.5) { metal = 0.5; rough = 0.3; }
		}
	} else if (part < 7.5) {
		// a bare foot in a sandal: a leather sole, gold straps over the toes and the instep, a gold sun on the instep
		c = skin(rp);
		rough = 0.5;
		spec = 0.42;
		back = skin_col * vec3(0.8, 0.4, 0.28) * 0.24;
		float sd = rp.x > 0.0 ? 1.0 : -1.0;
		float lx = rp.x - 0.145303 * sd;
		float z = rp.z;
		vec3 gc = goldc(nv, VIEW, INV_VIEW_MATRIX);
		float sole = 1.0 - smoothstep(0.0085, 0.0105, rp.y);
		float toe = band(z - 0.122, 0.0075) * step(0.012, rp.y);
		float inst = band(z - 0.018 - 0.35 * abs(lx), 0.0065) * step(0.012, rp.y);
		float heel = band(rp.y - 0.034, 0.0055) * step(z, -0.03);
		float post = band(lx + 0.012 * sd - 0.0 * z, 0.0035) * step(0.122, z) * step(z, 0.19) * step(0.012, rp.y);
		float medal = 1.0 - smoothstep(0.0095, 0.011, length(vec2(lx, z - 0.022)));
		medal *= step(0.04, rp.y);
		float strap = clamp(toe + inst + heel + post + medal, 0.0, 1.0);
		c = mix(c, sole_col * (0.9 + 0.1 * n3(rp * 400.0)), sole);
		c = mix(c, gc, strap * (1.0 - sole));
		if (strap * (1.0 - sole) > 0.5) { metal = 0.6; rough = 0.3; spec = 0.6; back = vec3(0.0); }
	} else if (part < 8.5) {
		// sky-blue glass: deep in the middle, bright at its rim, a glint
		float facing = clamp(dot(nv, VIEW), 0.0, 1.0);
		c = mix(sky_col * 1.3, sky_col * 0.55, facing);
		c = mix(c, vec3(0.9, 1.0, 1.0), pow(1.0 - facing, 4.0) * 0.5);
		rough = 0.08;
		spec = 0.8;
		emit = sky_col * 0.25;
	} else {
		// a bare leg: the sandals' gold ankle wraps
		c = skin(rp);
		rough = 0.5;
		spec = 0.42;
		back = skin_col * vec3(0.8, 0.4, 0.28) * 0.24;
		rim = 0.2;
		float wrap = band(rp.y - 0.118, 0.0055) + band(rp.y - 0.152, 0.0048);
		float ang = atan(rp.x - (rp.x > 0.0 ? 0.145303 : -0.145303), rp.z + 0.06);
		float cross_ = band(rp.y - 0.118 - 0.034 * fract(ang / 6.2832 * 2.0 + 0.25), 0.0042) * step(rp.y, 0.156);
		float st = clamp(wrap + cross_, 0.0, 1.0) * step(rp.y, 0.17);
		vec3 gc = goldc(nv, VIEW, INV_VIEW_MATRIX);
		c = mix(c, gc, st);
		if (st > 0.5) { metal = 0.6; rough = 0.3; spec = 0.6; back = vec3(0.0); }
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
