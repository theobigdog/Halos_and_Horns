# Heaven's Road Captain (angel; Dec 22, one of the six new angels, RL #4). An ORIGINAL design from a mood picture: a kind,
# tough old uncle who has ridden heaven's road a long time and looks after everyone on it.
#   - his head (road_captain_head.gd): thick swept-back steel-grey hair, a big rounded beard with a real moustache, black
#     shades;
#   - an open black leather riding vest over a black tee: ONE shell standing off his chest and falling straight from it,
#     with real thickness at the fronts, the hem and the armholes (_vest_mesh), a wide notched collar with snaps, zips
#     down both fronts and on three pockets, waist straps with buckles, stitched panels, edges worn brown;
#   - on its back a raised, stitched patch of our own: silver wings under a gold halo either side of a road running to
#     the horizon. No words, no club, no brand;
#   - bare strong arms (the shared body's, the muscles a little fuller: _bulk), tattooed in color (Dec 30): a full sleeve on
#     his right arm (an orange rose, a phoenix, roses and scrollwork), a half sleeve on his left (a golden wing and red
#     roses); fingerless black gloves with a wrist strap. The drawings (assets/textures/road_captain/) are our own, made
#     with SDXL and wrapped round the arm in the shader; they lie in whatever skin the arms have;
#   - (the lower's own, pelvis and all, so each piece mixes with any other) a dark belt with a silver buckle, worn indigo jeans (faded thighs and knees, whiskers, gold topstitching, raised back
#     pockets) falling straight and stacking on heavy black lace-up boots with thick lugged soles;
#   - rusty steel wings hung with motorcycle chain, with two burning tailpipes between them (road_captain_wings.gd,
#     road_captain_pipes.gd), and a ring of hot chain for a halo (road_captain_halo.gd). (White feathers and a chrome wheel
#     rim before Dec 30.)
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left, the T-pose), skinned by K's Bag with the
# figure's own rule (M.rule()) throughout, so every layer moves as the one under it. One shader paints everything but
# his face, wings and halo.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const GK = preload("res://scripts/tall/garment_kit.gd")
const H = preload("res://scripts/tall/road_captain_head.gd")
const HALO = preload("res://scripts/tall/road_captain_halo.gd")
const WINGS = preload("res://scripts/tall/road_captain_wings.gd")
const PIPES = preload("res://scripts/tall/road_captain_pipes.gd")

const NAME := "RoadCaptain"
const LABEL := "Heaven's Road Captain"
const ROLE := "angel"
const CROWN := "chrome_halo"
const CROWN_LABEL := "Chain Crown"

# Colours as seen (SHADER turns them linear).
const PALETTE := {
	"leather": "#2f2d2d", "leather_dark": "#171616", "leather_hi": "#6d6b6c", "worn": "#6f5d4e", "lining": "#4a2f2a",
	"thread": "#5e5a5c", "tee": "#26272b", "tee_hi": "#3d3f45",
	"steel": "#d4d8dd", "steel_dark": "#565b63",
	"denim": "#333b49", "denim_dark": "#1a1f29", "denim_light": "#7b838e", "gold_thread": "#c58d42",
	"belt": "#30241f", "belt_hi": "#6b5143",
	"sole": "#1e1d1f", "lace": "#5d5a59",
	"patch": "#23272f", "silver": "#d9dee4", "silver_dark": "#8a93a0", "gold": "#e2b04c", "road": "#5b616b",
}

const P_SKIN := 0.0       # the arms and hands (the tee's armhole edge painted on the shoulder)
const P_TORSO := 1.0      # skin above the tee's neckline, the tee (plain all the way down: the jeans are the lower's)
const P_LEATHER := 2.0    # COLOR.a: 1 the vest's body (UV: metres from the front edge, y), 0.8 the collar (UV: across,
                          # metres along), 0.6 the armhole panels (UV: metres in from the edge, round), 0.4 trim (plain),
                          # 0.2 the lining
const P_METAL := 3.0
const P_ZIP := 4.0        # (UV.x round, UV2.x metres along)
const P_PATCH := 5.0      # COLOR.a: 1 its face (UV), 0.5 its border
const P_BELT := 6.0       # (UV.y across, 0..1)
const P_DENIM := 7.0      # COLOR.a: 0.9 the pelvis (all by rest position), 1 the legs (UV.x round from the front, UV2 (y, side), COLOR.r how high the fold), 0.5 a
                          # back pocket (UV), 0.3 a belt loop
const P_BOOT := 8.0       # COLOR.a: 1 the shaft, 0.8 the foot, 0.5 the sole, 0.3 a lace
const P_GLOVE := 9.0      # COLOR.a: 1 the glove, 0.5 its trims
const P_RIB := 10.0       # the tee's neck band

# The tattoos: his right arm's sleeve (round the arm, down it), his left's half sleeve.
const SLEEVE_RIGHT := "res://assets/textures/road_captain/sleeve_right.webp"
const SLEEVE_LEFT := "res://assets/textures/road_captain/sleeve_left.webp"

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(H.PALETTE["skin"])
	var m := material(skin)
	match slot:
		"head":
			H.add(sk, role, {"skin": skin_hex} if skin_hex != "" else {})
		"upper":
			K.put(sk, "RC_Body", _body_mesh(), m)
			K.put(sk, "RC_Vest", _vest_mesh(), material(skin, true))
			K.put(sk, "RC_Trims", _trims_mesh(), m)
			PIPES.hang(sk)
		"lower":
			K.put(sk, "RC_Legs", _legs_mesh(), m)


static func hull() -> PackedVector3Array:
	return H.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return HALO.crown(hull_pts)


static func wings(skin := "") -> Node3D:
	return WINGS.wings(skin)


# ================================================================ small tools

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func _sq(v: float, e: float) -> float:
	return signf(v) * pow(absf(v), e)


# The torso angle (M.torso_point's a) of a point near the torso, and the torso's normal there.
static func _surf_a(p: Vector3) -> float:
	var y := clampf(p.y, M.CROTCH_Y, M.TOP_Y)
	return atan2((p.z - K.curve(M._col(M.TORSO, 3), y)) / K.curve(M._col(M.TORSO, 2), y), p.x / K.curve(M._col(M.TORSO, 1), y))


static func _surf_n(p: Vector3) -> Vector3:
	return M.torso_normal(clampf(p.y, 1.0, 1.94), _surf_a(p), 1.0)


# A sheet of rows with every quad wound the same way (so its turned-under edges face the right way by themselves): the
# quad at (oi, oj) faces `out`. cols[i][j] / uvs[i][j] per vertex. wrap joins each row's ends.
static func _sheet(b, rows: Array, uvs: Array, cols: Array, oi: int, oj: int, out: Vector3, wrap := false) -> void:
	var n: int = rows[0].size()
	var base: int = b.v.size()
	var part: float = b.cur_part
	for i in rows.size():
		for j in n:
			if not cols.is_empty():
				b.paint(cols[i][j], part)
			b.add(rows[i][j], uvs[i][j])
	var q0: Vector3 = rows[oi][oj]
	var flip: bool = ((rows[oi][oj + 1] as Vector3) - q0).cross((rows[oi + 1][oj + 1] as Vector3) - q0).dot(out) > 0.0
	for i in rows.size() - 1:
		for j in (n if wrap else n - 1):
			var j2 := (j + 1) % n
			var a := base + i * n + j
			var bb := base + i * n + j2
			var c := base + (i + 1) * n + j2
			var d := base + (i + 1) * n + j
			b.idx.append_array([a, c, bb, a, d, c] if flip else [a, bb, c, a, c, d])


# Drops the triangles from index `from` on whose three corners all satisfy `hidden` (never seen: not drawn).
static func _drop(b, from: int, hidden: Callable) -> void:
	var keep := PackedInt32Array()
	keep.append_array(b.idx.slice(0, from))
	for t in range(from, b.idx.size(), 3):
		if hidden.call(b.v[b.idx[t]]) and hidden.call(b.v[b.idx[t + 1]]) and hidden.call(b.v[b.idx[t + 2]]):
			continue
		keep.append_array([b.idx[t], b.idx[t + 1], b.idx[t + 2]])
	b.idx = keep


# A flattened, square-shouldered strip along a path lying on something: half width w, half height h; ups[i] the
# surface's normal there. UV.x round, UV2.x metres along.
static func _strip(b, path: Array, ups: Array, w: float, h: float, sides := 8, e := 0.6) -> void:
	var rings := []
	var uv2s := []
	var along := 0.0
	var n := path.size()
	for i in n:
		if i > 0:
			along += (path[i] as Vector3).distance_to(path[i - 1])
		var t := ((path[mini(i + 1, n - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		var up: Vector3 = ups[i]
		up = (up - t * up.dot(t)).normalized()
		var sd := t.cross(up).normalized()
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append((path[i] as Vector3) + sd * _sq(cos(a), e) * w + up * _sq(sin(a), e) * h)
		rings.append(ring)
		uv2s.append(Vector2(along, 0.0))
	b.tube(rings, true, uv2s, true)


# A snap: a low steel dome in a ring, facing n.
static func _snap(b, c: Vector3, n: Vector3, r: float) -> void:
	var nn := n.normalized()
	var xa := Vector3.UP.cross(nn).normalized()
	var ya := nn.cross(xa)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_METAL)
	var rows := []
	for e: Array in [[1.0, -0.1], [1.0, 0.28], [0.82, 0.38], [0.64, 0.26], [0.36, 0.5], [0.0, 0.6]]:
		var row := []
		for j in 9:
			var a := TAU * j / 9.0
			row.append(c + (xa * cos(a) + ya * sin(a)) * r * float(e[0]) + nn * r * float(e[1]))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return (p - c) + nn * 0.0008, true)


# A rectangular buckle frame at c: half sizes hx (along x_ax), hy (along y_ax), wire r.
static func _frame(b, c: Vector3, x_ax: Vector3, y_ax: Vector3, hx: float, hy: float, r: float, nseg := 20) -> void:
	var nn := x_ax.cross(y_ax).normalized()
	var rings := []
	for i in nseg + 1:
		var a := TAU * (i % nseg) / nseg
		var q := c + x_ax * _sq(cos(a), 0.42) * hx + y_ax * _sq(sin(a), 0.42) * hy
		var o := (x_ax * cos(a) * hy + y_ax * sin(a) * hx).normalized()
		var ring := []
		for j in 6:
			var an := TAU * j / 6.0
			ring.append(q + o * cos(an) * r + nn * sin(an) * r * 0.8)
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_METAL)
	b.tube(rings, false)


# ================================================================ the body: tee, bare arms, gloves

const JEAN_TOP := 1.302        # the jeans' top, behind the belt
const JEAN_D := 0.0076         # how far they stand off the body (other sets' coats start at 0.0107, their own trousers at 0.004)
const JEAN_DT := 0.0047        # ...and at the waistband, where the belt needs the room
const NECK_BOT := 1.792        # the tee's soft V: its lowest point
const NECK_TOP := 1.899        # ...and its height round the sides and back of his neck

# The tee's neckline: its height at the angle th round from his front.
static func neckline(th: float) -> float:
	var t := clampf(absf(th) / 1.05, 0.0, 1.0)
	return lerpf(NECK_BOT, NECK_TOP, pow(t, 0.8) * (1.0 - 0.18 * sin(t * PI)))


# How much fuller his arms are than the shared body's at x, phi (phi 0 the outside when they hang, PI / 2 the front): a
# rounder deltoid, biceps and triceps parted by a groove, a stronger forearm; nothing at the armhole, elbow or wrist.
static func _bulk(x: float, phi: float) -> float:
	var d := 0.0075 * smoothstep(0.25, 0.31, x) * smoothstep(0.43, 0.35, x) * smoothstep(-0.6, 0.5, cos(phi))
	d += 0.0145 * g(M._ang(phi, PI * 0.52), 0.8) * g(x - 0.485, 0.078)
	d += 0.0125 * g(M._ang(phi, -1.95), 0.85) * g(x - 0.45, 0.09)
	d += 0.004 * g(x - 0.47, 0.1)
	d -= 0.0028 * g(M._ang(phi, 0.18), 0.28) * g(x - 0.475, 0.055)
	d += 0.0125 * g(M._ang(phi, 0.5), 0.95) * smoothstep(0.63, 0.71, x) * smoothstep(0.93, 0.74, x)
	d += 0.0075 * g(M._ang(phi, -2.3), 0.95) * smoothstep(0.63, 0.7, x) * smoothstep(0.9, 0.72, x)
	return d


const GLOVE_X0 := 0.938
const FINGER_CUT := 1.112      # the gloves' fingers end here (their first knuckle)

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 1), P_TORSO)
	M.torso(b, 40, 1.0)
	_tailor(b, 0)
	# (his back and sides under the vest are never seen: not drawn)
	_drop(b, 0, func(p: Vector3) -> bool:
		return p.y > 1.35 and p.y < 1.84 and absf(atan2(p.x, p.z)) > 0.72)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SKIN)
		var rings := []
		for x: float in M.arm_xs(M.ARM_X0 + 0.02, 0.985):
			var ring := []
			for j in 22:
				var phi := TAU * j / 22.0
				ring.append(M.arm_point(side, x, phi, _bulk(x, phi)))
			rings.append(ring)
		b.tube(rings, false)
		# the hand: bare fingers...
		b.group()
		var from: int = b.idx.size()
		M.hand(b, side)
		_drop(b, from, func(p: Vector3) -> bool: return absf(p.x) < 1.085 and p.z < 0.05)
		# ...and the glove over the palm and the fingers' roots
		b.group()
		b.paint(Color(1, 1, 1, 1), P_GLOVE)
		from = b.idx.size()
		M.hand(b, side, 0.0026)
		_drop(b, from, func(p: Vector3) -> bool:
			return absf(p.x) > FINGER_CUT or (absf(p.x) > 1.046 and p.z > 0.056))
		_glove_trims(b, side)
	_cache["body"] = M.true_normals(b, b.commit())
	return _cache["body"]


# The gloves' rolled edges at the cut fingers and the wrist, a strap round the wrist with a snap, a padded knuckle ridge.
static func _glove_trims(b, side: float) -> void:
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.004
	b.paint(Color(1, 1, 1, 0.5), P_GLOVE)
	for f in 4:
		var len: float = [0.088, 0.098, 0.093, 0.074][f]
		var z := z0 + lerpf(0.029, -0.028, f / 3.0)
		var x := FINGER_CUT - 0.0025
		var c := Vector3(x * side, M.ARM_Y - 0.0035 - 0.003 * (x - 1.076) / len, z)
		_loop(b, c, Vector3(side, -0.12, 0), 0.0122 if f < 3 else 0.0111, 0.0018)
	_loop(b, Vector3(1.0445 * side, M.ARM_Y - 0.0165, z0 + 0.0605), Vector3(side, -0.25, 0.32), 0.0136, 0.0019)
	# the cuff: a flared band from the glove up over his wrist, its end turned in
	var rows := []
	for e: Array in [[0.995, 0.0036], [0.975, 0.0052], [0.955, 0.0058], [GLOVE_X0, 0.0072], [GLOVE_X0 - 0.002, 0.0058], [GLOVE_X0 + 0.001, 0.003], [0.952, 0.0018]]:
		var row := []
		for j in 20:
			row.append(M.arm_point(side, minf(float(e[0]), 0.985), TAU * j / 20.0, float(e[1])) + Vector3(maxf(float(e[0]) - 0.985, 0.0) * side, 0, 0))
		rows.append(row)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GLOVE)
	b.tube(rows, false)
	# the strap
	var sp := []
	var su := []
	for j in 25:
		var phi := TAU * j / 24.0 + 0.5
		sp.append(M.arm_point(side, 0.963, phi, 0.0078))
		su.append((sp[-1] as Vector3) - M.arm_center(side, 0.963))
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_GLOVE)
	_strip(b, sp, su, 0.0078, 0.0016, 6)
	var sn := M.arm_point(side, 0.963, 0.15, 0.0094)
	_snap(b, sn, sn - M.arm_center(side, 0.963), 0.0042)


static func _loop(b, c: Vector3, ax: Vector3, R: float, r: float) -> void:
	var nn := ax.normalized()
	var xa := nn.cross(Vector3.UP).normalized()
	var ya := nn.cross(xa)
	var rings := []
	for i in 11:
		var a := TAU * (i % 10) / 10.0
		var o := xa * cos(a) + ya * sin(a)
		var ring := []
		for j in 4:
			var an := TAU * j / 4.0
			ring.append(c + o * (R + cos(an) * r) + nn * sin(an) * r)
		rings.append(ring)
	b.group()
	b.tube(rings, false)


# The jeans' seat: cloth spans the cleft instead of following it in (sysop_seraph.gd's _tailor).
static func _tailor(b, base: int, d := 0.0) -> void:
	var back_z := {}
	for i in range(base, b.v.size()):
		var p: Vector3 = b.v[i]
		if p.z >= 0.0 or p.y > JEAN_TOP or p.y < M.CROTCH_Y:
			continue
		var w := (1.0 - smoothstep(0.02, 0.09, absf(p.x))) * smoothstep(0.96, 1.05, p.y) * smoothstep(1.3, 1.2, p.y)
		if w <= 0.0:
			continue
		var key := snappedf(p.y, 0.0005)
		if not back_z.has(key):
			var zmin := 0.0
			for j in 64:
				zmin = minf(zmin, M.torso_point(p.y, TAU * j / 64.0, 1.0).z)
			back_z[key] = zmin
		var zt: float = back_z[key] - d + 0.0015 * smoothstep(0.0, 0.09, absf(p.x))
		if zt < p.z:
			b.v[i] = Vector3(p.x, p.y, lerpf(p.z, zt, w))


# ================================================================ the vest

const HEM := 1.316
const VEST_TOP := 1.914
const ROLL_Y := 1.555          # the collar rolls open from here

# How far it stands off the tee: straight down from his chest and his shoulder blades, boxy at the waist.
const FRONT_FILL := [[1.31, 0.021], [1.38, 0.025], [1.45, 0.0245], [1.55, 0.02], [1.64, 0.014], [1.72, 0.011], [1.8, 0.007], [1.87, 0.002], [1.95, 0.0]]
const BACK_FILL := [[1.31, 0.013], [1.4, 0.018], [1.5, 0.013], [1.6, 0.006], [1.7, 0.004], [1.8, 0.003], [1.9, 0.0]]
static func vd(y: float, a: float) -> float:
	var s := sin(a)
	var front := smoothstep(0.1, 0.8, s)
	var back := smoothstep(0.15, 0.85, -s)
	var d := 0.0145 + K.curve(FRONT_FILL, y) * front + K.curve(BACK_FILL, y) * back
	d += 0.011 * smoothstep(1.62, 1.42, y) * (1.0 - front) * (1.0 - back)
	# heavy leather's few broad folds: slanting in from the sides at the waist, a slack one under each arm
	var side := absf(cos(a))
	var w := sin((y - 0.1 * s) / 0.088 * TAU + 1.4 * sin(a * 2.0 + 0.6))
	d += 0.0042 * side * smoothstep(1.7, 1.6, y) * smoothstep(HEM + 0.02, HEM + 0.09, y) * w
	d += 0.0022 * back * sin(y / 0.12 * TAU + 3.0 * cos(a)) * smoothstep(1.62, 1.5, y) * smoothstep(HEM + 0.02, HEM + 0.09, y)
	return d


# The fronts' half gap by height: hanging open over the tee.
const OX := [[1.31, 0.066], [1.4, 0.059], [1.5, 0.057], [1.58, 0.061], [1.66, 0.069], [1.74, 0.077], [1.81, 0.083], [1.87, 0.086], [1.93, 0.084]]


# The vest at height y, s round him from his right front edge (0) by his back to his left (1), `extra` further out.
static func _vest(s: float, y: float, extra := 0.0) -> Vector3:
	var ox := K.curve(OX, y)
	var a := lerpf(M.front_a(y, -ox), M.front_a(y, ox) + TAU, s)
	var dip := M._root_dip(y, a) * 2.5        # (under the armhole panels' roots: they grow out of it there)
	var e := minf(s, 1.0 - s)
	var lift := 0.006 * g(e, 0.035) * smoothstep(1.72, 1.5, y)     # (the open fronts swing out a little)
	return M.torso_out(y, a, vd(y, a) + extra + lift - dip, 1.0)


# A point on the vest by torso angle a, `off` over it (pockets, straps, the patch).
static func _on(y: float, a: float, off: float) -> Vector3:
	return M.torso_out(y, a, vd(y, a) + off, 1.0)


# The armholes: the panel grown out of the vest over the arm's root (as a jacket's sleeve head is) ends here, short of
# the shoulder's cap: x by phi.
static func _hole_x(phi: float) -> float:
	var c := cos(phi)
	return lerpf(0.216, 0.234, smoothstep(0.0, 1.0, c)) if c > 0.0 else lerpf(0.216, 0.19, smoothstep(0.0, 1.0, -c))


static func _hole_pt(side: float, phi: float, t: float, extra := 0.0) -> Vector3:
	var f: Array = M._foot(phi)
	var x := lerpf(M.ARM_X0, _hole_x(phi), t)
	var d := lerpf(vd(float(f[4].x), float(f[4].y)), 0.0105, smoothstep(0.0, 1.0, t))
	return M.arm_point(side, x, phi, d + extra)


static func _vest_mesh() -> ArrayMesh:
	if _cache.has("vest"):
		return _cache["vest"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(Color(1, 1, 1, 1), P_LEATHER)
	# ---- the body: outside, round the front edges and the hem, a little way up inside. [s from the edge, out]
	var ss := [[0.055, -0.0068], [0.012, -0.0068], [0.0012, -0.0058], [-0.0018, -0.003], [0.0, 0.0]]
	var cols := []
	for e: Array in ss:
		cols.append(e)
	var nc := 38
	for j in range(1, nc):
		var t := float(j) / nc
		cols.append([t - 0.02 * sin(TAU * t) / TAU * 2.0, 0.0])
	for i in range(ss.size() - 1, -1, -1):
		cols.append([1.0 - float(ss[i][0]), ss[i][1]])
	var yr := [[HEM + 0.05, -0.0068], [HEM + 0.012, -0.0068], [HEM + 0.0008, -0.0058], [HEM - 0.0022, -0.003], [HEM, 0.0]]
	var y := HEM
	while y < VEST_TOP - 0.004:
		var step := lerpf(0.024, 0.011, g(y - 1.9, 0.045))
		y = minf(y + step, VEST_TOP)
		yr.append([y, 0.0])
	var rows := []
	var uvs := []
	var cls := []
	for r: Array in yr:
		var row := []
		var ur := []
		var cr := []
		for c: Array in cols:
			var ins := minf(float(r[1]), float(c[1]))
			row.append(_vest(float(c[0]), float(r[0]), ins))
			ur.append(Vector2(minf(float(c[0]), 1.0 - float(c[0])) * 1.12, float(r[0])))
			cr.append(Color(1, 1, 1, 0.2 if ins < -0.006 else 1.0))
		rows.append(row)
		uvs.append(ur)
		cls.append(cr)
	_sheet(b, rows, uvs, cls, 12, 23, Vector3(0, 0, -1))
	# ---- the armhole panels, their edge as thick as the vest, turned in
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 0.6), P_LEATHER)
		var prow := []
		var puv := []
		var pcl := []
		for e: Array in [[0.0, 0.0], [0.12, 0.0], [0.28, 0.0], [0.5, 0.0], [0.72, 0.0], [0.94, 0.0016], [1.0, 0.0018], [1.03, -0.0012],
				[1.0, -0.0046], [0.9, -0.0062], [0.62, -0.0066]]:
			var row := []
			var ur := []
			var cr := []
			for j in 24:
				var phi := TAU * j / 24.0
				row.append(_hole_pt(side, phi, float(e[0]), float(e[1])))
				ur.append(Vector2((1.0 - float(e[0])) * (_hole_x(phi) - M.ARM_X0), float(j) / 24.0))
				cr.append(Color(1, 1, 1, 0.2 if float(e[1]) < -0.005 else 0.6))
			prow.append(row)
			puv.append(ur)
			pcl.append(cr)
		_sheet(b, prow, puv, pcl, 3, 0, Vector3(0, 1, 0), true)
	_collar(b)
	_cache["vest"] = b.commit()
	return _cache["vest"]


# ---- the collar: the fronts rolled open into wide lapels, notched into a collar round the back of his neck
const LAPEL_W := [[1.555, 0.003], [1.585, 0.022], [1.63, 0.043], [1.69, 0.064], [1.745, 0.079], [1.775, 0.082]]
const COLLAR_W := 0.047
const NOTCH_Y := 1.79

static func _roll() -> Array:
	if _cache.has("roll"):
		return _cache["roll"]
	var pts := []
	var ys := [ROLL_Y, 1.59, 1.64, 1.69, 1.74, 1.79, 1.84, 1.88]
	for y: float in ys:
		pts.append(_vest(1.0, y, 0.001))
	for s: float in [0.9, 0.78, 0.64, 0.5, 0.36, 0.22, 0.1]:
		pts.append(_vest(s, VEST_TOP - 0.004, 0.001))
	for k in ys.size():
		pts.append(_vest(0.0, float(ys[ys.size() - 1 - k]), 0.001))
	var path := K.spline(pts, 62)
	var n := path.size()
	var out := []
	for i in n:
		var p: Vector3 = path[i]
		var t := ((path[mini(i + 1, n - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		var nrm := _surf_n(p)
		var across := nrm.cross(t).normalized()
		if across.dot(Vector3(signf(p.x), -1.0, 0.0)) < 0.0:
			across = -across
		var f := float(i) / (n - 1)
		var e := minf(f, 1.0 - f)
		var wl := K.curve(LAPEL_W, minf(p.y, 1.775))
		# (the notch: the lapel's point, a short step in, the collar's own point)
		var notch := smoothstep(NOTCH_Y - 0.008, NOTCH_Y + 0.008, p.y) if e < 0.4 else 1.0
		var cw := COLLAR_W + 0.016 * g(p.y - NOTCH_Y - 0.026, 0.022) * (1.0 if e < 0.4 else 0.0)
		out.append([p, across, nrm, lerpf(wl, cw, notch) - 0.026 * g(p.y - NOTCH_Y - 0.003, 0.0075) * (1.0 if e < 0.4 else 0.0)])
	for _pass in 5:
		var acr := []
		for i in n:
			acr.append(((out[maxi(i - 1, 0)][1] as Vector3) * 0.25 + (out[i][1] as Vector3) * 0.5 + (out[mini(i + 1, n - 1)][1] as Vector3) * 0.25).normalized())
		for i in n:
			out[i][1] = acr[i]
	_cache["roll"] = out
	return out


# A point on the collar: index i along it, v 0 (the fold) .. 1 (its edge), lying over the vest and its armhole panels.
static func _collar_pt(L: Array, i: int, v: float, lift := 0.0) -> Vector3:
	var e: Array = L[i]
	var q := (e[0] as Vector3) + (e[1] as Vector3) * (v * float(e[3])) \
			+ (e[2] as Vector3) * (0.0045 + 0.008 * pow(1.0 - v, 2.0) + 0.0045 * v * v + lift)
	var a := _surf_a(q)
	var y := clampf(q.y, 1.0, VEST_TOP)
	var s := _on(y, a, 0.0)
	var sn := _surf_n(q)
	var need := 0.0045 + lift + 0.0035 * v
	var d := (q - s).dot(sn)
	if d < need:
		q += sn * (need - d)
	return q


static func _collar(b) -> void:
	var L := _roll()
	var vs := [[0.0, -0.004], [0.0, 0.0], [0.12, 0.0], [0.3, 0.0], [0.5, 0.0], [0.7, 0.0], [0.86, 0.0], [0.96, 0.0], [1.0, -0.0012], [0.985, -0.0032], [0.9, -0.0036]]
	var grid := []
	var uvs := []
	var along := 0.0
	for i in L.size():
		if i > 0:
			along += (L[i][0] as Vector3).distance_to(L[i - 1][0])
		var row := []
		var ur := []
		for v: Array in vs:
			row.append(_collar_pt(L, i, float(v[0]), float(v[1])))
			ur.append(Vector2(float(v[0]) * float(L[i][3]), float(L[i][3])))
		grid.append(row)
		uvs.append(ur)
	b.group()
	b.paint(Color(1, 1, 1, 0.8), P_LEATHER)
	_sheet(b, grid, uvs, [], L.size() / 2, 4, Vector3(0, 0.2, -1))
	# the soft roll along the fold, over the vest's edge
	var roll := []
	var ups := []
	for i in L.size():
		roll.append(_collar_pt(L, i, 0.0) - (L[i][1] as Vector3) * 0.0012 - (L[i][2] as Vector3) * 0.005)
		ups.append(L[i][2])
	b.group()
	b.paint(Color(1, 1, 1, 0.4), P_LEATHER)
	_strip(b, roll, ups, 0.0044, 0.0058, 6, 1.0)
	# snaps at the lapels' and the collar's points
	var best := {}
	for i in L.size():
		var f := float(i) / (L.size() - 1)
		var k := 0 if f < 0.5 else 1
		var p: Vector3 = L[i][0]
		for q: Array in [["l", 1.752], ["c", 1.822]]:
			var key := "%s%d" % [q[0], k]
			var dd := absf(p.y - float(q[1])) + (1.0 if minf(f, 1.0 - f) > 0.4 else 0.0)
			if not best.has(key) or dd < float(best[key][0]):
				best[key] = [dd, i]
	for key: String in best:
		var i: int = best[key][1]
		_snap(b, _collar_pt(L, i, 0.78 if key[0] == "l" else 0.72, 0.0004), _surf_n(_collar_pt(L, i, 0.75)), 0.0076)


# ================================================================ zips, pockets, straps, the patch, the belt

# A zip: a leather welt with the teeth down its middle, from q0 to q1 (points (x, y) on the vest's front), and its pull.
static func _pocket_zip(b, q0: Vector2, q1: Vector2) -> void:
	var welt := []
	var teeth := []
	var ups := []
	for i in 11:
		var q := q0.lerp(q1, i / 10.0)
		var a := M.front_a(q.y, q.x)
		welt.append(_on(q.y, a, 0.0012))
		teeth.append(_on(q.y, a, 0.0034))
		ups.append(M.torso_normal(q.y, a, 1.0))
	b.group()
	b.paint(Color(1, 1, 1, 0.4), P_LEATHER)
	_strip(b, welt, ups, 0.0105, 0.0026)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_ZIP)
	_strip(b, teeth.slice(1, 10), ups.slice(1, 10), 0.0052, 0.0016)
	_pull(b, teeth[1] if q0.y > q1.y else teeth[9], ups[1])


# A zip's slider with its tab hanging from it.
static func _pull(b, p: Vector3, n: Vector3) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 1), P_METAL)
	_strip(b, [p + n * 0.002 + Vector3(0, 0.006, 0), p + n * 0.003, p + n * 0.002 - Vector3(0, 0.006, 0)], [n, n, n], 0.0052, 0.0026, 6)
	b.group()
	_strip(b, [p + n * 0.0046 - Vector3(0, 0.003, 0), p + n * 0.0052 - Vector3(0, 0.014, 0), p + n * 0.0044 - Vector3(0, 0.026, 0)], [n, n, n], 0.0036, 0.0011, 6)


const PATCH_Y := 1.53          # the patch's middle on his back
const PATCH_W := 0.114
const PATCH_H := 0.094

static func _patch_pt(q: Vector2, off: float) -> Vector3:
	var y := PATCH_Y + PATCH_H * q.y
	return _on(y, M.back_a(y, PATCH_W * q.x), off)


# The patch's outline at angle th, in its own units: a rounded crest, its top bowed up.
static func _patch_edge(th: float, k := 1.0) -> Vector2:
	var c := cos(th)
	var s := sin(th)
	var r := 1.0 / pow(pow(absf(c), 3.6) + pow(absf(s), 3.6), 1.0 / 3.6)
	var q := Vector2(c, s) * r * k
	q.x *= 1.0 - 0.13 * smoothstep(0.2, -1.0, q.y)
	q.y += (0.14 * (1.0 - q.x * q.x)) * (q.y if q.y > 0.0 else 0.35 * q.y)
	return q


static func _trims_mesh() -> ArrayMesh:
	if _cache.has("trims"):
		return _cache["trims"]
	var b := K.Bag.new()
	b.use(M.rule())
	# ---- the zips down both fronts, from the hem to where the collar rolls
	for s: float in [0.0, 1.0]:
		var path := []
		var ups := []
		for i in 14:
			var y := lerpf(HEM + 0.004, ROLL_Y + 0.012, i / 13.0)
			var p := _vest(s, y, -0.001)
			path.append(p + Vector3((0.0072 if s < 0.5 else -0.0072), 0, 0.0014))
			ups.append(_surf_n(p))
		b.group()
		b.paint(Color(1, 1, 1, 1), P_ZIP)
		_strip(b, path, ups, 0.0062, 0.0024, 6)
	_pull(b, _vest(1.0, HEM + 0.03, 0.001) + Vector3(-0.0072, 0, 0.001), _surf_n(_vest(1.0, HEM + 0.03)))
	# ---- the pockets: a slanted one on his left breast, one each side below
	_pocket_zip(b, Vector2(0.092, 1.585), Vector2(0.168, 1.62))
	_pocket_zip(b, Vector2(0.105, 1.475), Vector2(0.137, 1.402))
	_pocket_zip(b, Vector2(-0.105, 1.475), Vector2(-0.137, 1.402))
	# ---- the waist straps
	for side: float in [-1.0, 1.0]:
		var sp := []
		var su := []
		for i in 14:
			var th := lerpf(0.98, 2.1, i / 13.0) * side
			var a := PI * 0.5 - th
			sp.append(_on(HEM + 0.034, a, 0.0022))
			su.append(M.torso_normal(HEM + 0.034, a, 1.0))
		b.group()
		b.paint(Color(1, 1, 1, 0.4), P_LEATHER)
		_strip(b, sp, su, 0.0105, 0.0022)
		var c: Vector3 = (sp[4] as Vector3) + (su[4] as Vector3).normalized() * 0.0022
		var xa := ((sp[5] as Vector3) - (sp[3] as Vector3)).normalized()
		_frame(b, c, xa, (su[4] as Vector3).normalized().cross(xa).normalized(), 0.0115, 0.0145, 0.002, 18)
		_snap(b, (sp[0] as Vector3) + (su[0] as Vector3).normalized() * 0.002, su[0], 0.005)
	_patch(b)
	_neck_band(b)
	_cache["trims"] = b.commit()
	return _cache["trims"]


static func _patch(b) -> void:
	var rows := []
	var uvs := []
	for k: float in [0.03, 0.3, 0.55, 0.78, 0.93, 1.0]:
		var row := []
		var ur := []
		for j in 40:
			var q := _patch_edge(TAU * j / 40.0, k)
			row.append(_patch_pt(q, 0.0034 if k < 0.99 else 0.0026))
			ur.append(q)
		rows.append(row)
		uvs.append(ur)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_PATCH)
	b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3(0, 0, -1), true, uvs)
	var path := []
	var ups := []
	for j in 41:
		var q := _patch_edge(TAU * (j % 40) / 40.0, 1.0)
		path.append(_patch_pt(q, 0.0022))
		ups.append(_surf_n(path[-1]))
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_PATCH)
	_strip(b, path, ups, 0.0036, 0.003, 6, 0.9)


# The tee's ribbed neck band: a soft flat roll along its neckline.
static func _neck_band(b) -> void:
	var path := []
	var ups := []
	for j in 41:
		var th := TAU * (j % 40) / 40.0 - PI
		var y := neckline(th)
		path.append(M.torso_out(y, PI * 0.5 - th, 0.0012, 1.0))
		ups.append(M.torso_normal(y, PI * 0.5 - th, 1.0))
	b.group()
	b.paint(Color(1, 1, 1, 1), P_RIB)
	_strip(b, path, ups, 0.0062, 0.0024, 7, 0.85)


# ================================================================ the lower: belt, jeans with their own pelvis, boots

# The jeans' top: the pelvis standing just off the body under it (so any other set's upper goes over it, and his own
# over any other's trousers), the seat spanning its cleft, the back pockets.
static func _jean_d(y: float) -> float:
	return lerpf(JEAN_D, JEAN_DT, smoothstep(1.2, 1.262, y))


static func _hips(b) -> void:
	b.group()
	b.paint(Color(0.6, 1, 1, 0.9), P_DENIM)
	var base: int = b.v.size()
	var first: int = b.idx.size()
	M.torso(b, 40, 1.0, JEAN_D, M.CROTCH_Y, JEAN_TOP + 0.006, false)
	_tailor(b, base, JEAN_D)
	# (melted into the thighs, so pelvis and legs are one cloth with no seam round the leg; between the legs it keeps its
	# own shape, a little lower at the fork than the body in it)
	for i in range(base, b.v.size()):
		b.v[i] -= _surf_n(b.v[i]) * (JEAN_D - _jean_d(b.v[i].y))
		var p: Vector3 = b.v[i]
		p.y -= 0.006 * smoothstep(M.CROTCH_Y + 0.04, M.CROTCH_Y, p.y)
		var side := 1.0 if p.x >= 0.0 else -1.0
		var c := M.leg_center(side, p.y)
		var off := Vector2((p.x - c.x) * side, p.z - c.z)
		var a := atan2(off.x, off.y)
		var w := smoothstep(0.45, 0.95, absf(a + PI * 0.5)) * smoothstep(1.18, 1.07, p.y)
		if w > 0.0:
			var o := _leg_opts(side)
			var q: Vector3 = GK.trouser_pt(M, side, p.y, a, o, _jean_fold(p.y, a, o["phase"]).x)
			var rl := Vector2(q.x - c.x, q.z - c.z).length() + 0.0026
			var r := off.length()
			var k := lerpf(0.003, 0.024, smoothstep(0.95, 1.05, p.y))
			var h := clampf(0.5 + 0.5 * (r - rl) / k, 0.0, 1.0)
			var want := lerpf(rl, r, h) + k * h * (1.0 - h)
			off *= lerpf(1.0, want / maxf(r, 1e-5), w)
			p = Vector3(c.x + off.x * side, p.y, c.z + off.y)
		# (the cloth bridges the crease between fly and thigh: another set's own breeches fill it)
		if p.z > 0.0:
			p.z += 0.019 * g(absf(p.x) - 0.066, 0.032) * g(p.y - 0.984, 0.032)
		b.v[i] = p
	# the fork, closed underneath (its own smoothing, so the thighs' edge isn't turned under with it)
	b.idx = b.idx.slice(0, first) + b.idx.slice(first + 240)
	# (every quad wound as the waist's are: near the fork the cloth lies elsewhere than the body it was wound by)
	var good := 0
	for pass_i in 2:
		for k in range(first, b.idx.size(), 3):
			var tri := [b.idx[k] - base, b.idx[k + 1] - base, b.idx[k + 2] - base]
			# its turn on the unrolled grid (column, row)
			var c0: int = tri[0] % 40
			var g0 := Vector2(0, tri[0] / 40)
			var g1 := Vector2(wrapi(tri[1] % 40 - c0, -20, 20), tri[1] / 40)
			var g2 := Vector2(wrapi(tri[2] % 40 - c0, -20, 20), tri[2] / 40)
			var sg := int(signf((g1 - g0).cross(g2 - g0)))
			if pass_i == 0:
				good += sg
			elif sg * good < 0:
				var t: int = b.idx[k + 1]
				b.idx[k + 1] = b.idx[k + 2]
				b.idx[k + 2] = t
	b.group()
	var mid: int = b.add(Vector3(0, M.CROTCH_Y - 0.006, 0.0))
	var rim := []
	for j in 40:
		rim.append(b.add(b.v[base + 40 + j]))
	# (all wound the same way: a steep one would turn its back by itself)
	var turn := Vector3.ZERO
	for j in 40:
		turn += (b.v[rim[j]] - b.v[mid]).cross(b.v[rim[(j + 1) % 40]] - b.v[mid])
	for j in 40:
		b.tri(mid, rim[j], rim[(j + 1) % 40], (b.v[rim[j]] - b.v[mid]).cross(b.v[rim[(j + 1) % 40]] - b.v[mid]) * -signf(turn.y))
	# ---- the jeans' back pockets, standing a little off the seat
	for side: float in [-1.0, 1.0]:
		var rows := []
		var uvs := []
		for i in 9:
			var v := float(i) / 8.0
			var row := []
			var ur := []
			for j in 9:
				var u := -1.0 + j * 0.25
				var x := (0.082 + u * lerpf(0.046, 0.041, v)) * side
				var y := lerpf(1.212, 1.098, v) - 0.013 * v * (1.0 - absf(u))
				var edge := i == 0 or i == 8 or j == 0 or j == 8
				row.append(M.torso_out(y, M.back_a(y, x), _jean_d(y) + (-0.001 if edge else 0.0018), 1.0))
				ur.append(Vector2(u, v))
			rows.append(row)
			uvs.append(ur)
		b.group()
		b.paint(Color(0.6, 1, 1, 0.5), P_DENIM)
		_sheet(b, rows, uvs, [], 4, 4, Vector3(0, 0, -1))


const BELT_Y := 1.283
const BELT_H := 0.0195
static func _belt(b) -> void:
	var rows := []
	for e: Array in [[-1.0, -0.001], [-1.0, 0.0026], [-0.84, 0.0039], [0.0, 0.0041], [0.84, 0.0039], [1.0, 0.0026], [1.0, -0.001]]:
		var row := []
		for j in 40:
			row.append(M.torso_out(BELT_Y + BELT_H * float(e[0]), TAU * j / 40.0, JEAN_DT + float(e[1]), 1.0))
		rows.append(row)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BELT)
	b.tube(rows, false)
	# the loops
	for th: float in [0.62, -0.62, 1.7, -1.7, 2.8, -2.8]:
		var a := PI * 0.5 - th
		var pts := []
		var ups := []
		for e: Array in [[-1.45, 0.0006], [-1.12, 0.0038], [0.0, 0.0043], [1.12, 0.0038], [1.3, 0.0006]]:
			pts.append(M.torso_out(BELT_Y + BELT_H * float(e[0]), a, JEAN_DT + float(e[1]), 1.0))
			ups.append(M.torso_normal(BELT_Y, a, 1.0))
		b.group()
		b.paint(Color(0.6, 1, 1, 0.3), P_DENIM)
		_strip(b, pts, ups, 0.0062, 0.0009, 6)
	# the buckle: a heavy rounded frame, its prong, a plain steel keeper and the belt's tip laid through it
	var c := M.torso_out(BELT_Y, PI * 0.5, JEAN_DT + 0.0086, 1.0)
	_frame(b, c, Vector3.RIGHT, Vector3.UP, 0.0285, 0.0232, 0.0038)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_METAL)
	b.round_tube([c + Vector3(-0.028, 0, 0.001), c + Vector3(-0.01, 0, 0.0024), c + Vector3(0.012, 0, 0.0026), c + Vector3(0.03, 0, 0.0024)], Vector3.UP, 6,
			func(t: float) -> float: return 0.0028 * (1.0 - 0.35 * t))
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BELT)
	var tip := []
	var tu := []
	for i in 9:
		var x := lerpf(-0.022, 0.082, i / 8.0)
		var a := M.front_a(BELT_Y, x)
		tip.append(M.torso_out(BELT_Y, a, JEAN_DT + (0.0052 if i < 8 else 0.0048), 1.0))
		tu.append(M.torso_normal(BELT_Y, a, 1.0))
	_strip(b, tip, tu, 0.0158, 0.0014)
	var ka := M.front_a(BELT_Y, 0.05)
	var kp := []
	var ku := []
	for i in 5:
		var t := i / 4.0 * 2.0 - 1.0
		kp.append(M.torso_out(BELT_Y + t * BELT_H * 1.08, ka, JEAN_DT + 0.0078 - 0.0045 * pow(absf(t), 5.0), 1.0))
		ku.append(M.torso_normal(BELT_Y, ka, 1.0))
	b.group()
	b.paint(Color(1, 1, 1, 1), P_METAL)
	_strip(b, kp, ku, 0.0044, 0.0016, 6)



const JEANS := {"hem": 0.262, "ease_top": 0.0065, "ease_knee": 0.0155, "hang": 0.0885, "taper": 1.0, "stack": 0.0135, "knee": 0.0075,
		"fold_h": 0.17, "drop": 0.026}


# The jeans' own folds on top of the kit's: creases across the front of the knee, drag lines slanting down from the
# crotch, all as [height, 0..1 how proud].
static func _jean_fold(y: float, a: float, ph: float) -> Vector2:
	var f := maxf(cos(a), 0.0)
	var w1 := 0.5 + 0.5 * sin((y - 0.6 + 0.012 * sin(a * 2.0 + ph)) / 0.039 * TAU + ph)
	var k1 := smoothstep(0.1, 0.8, f) * g(y - 0.565, 0.062)
	var w2 := 0.5 + 0.5 * sin((y + 0.055 * sin(a) + 0.03 * cos(a)) / 0.082 * TAU + ph * 1.7)
	var k2 := smoothstep(0.95, 0.87, y) * smoothstep(0.66, 0.78, y) * (0.35 + 0.65 * smoothstep(0.2, -0.9, sin(a)))
	# (and over the boots the stack slumps unevenly: broad soft dents, never even pleats)
	var k3 := smoothstep(0.47, 0.36, y) * smoothstep(0.268, 0.3, y)
	var w3 := K.noise2(y * 21.0 + ph * 5.0 + 11.0, 3.0 + 1.6 * sin(a + ph)) - 0.5
	return Vector2(0.0062 * k1 * w1 + 0.003 * k2 * w2 + 0.017 * k3 * w3, lerpf(lerpf(0.6, w1, k1), w2, 0.3 * k2))


static func _leg_opts(side: float) -> Dictionary:
	return JEANS.merged({"phase": 0.9 if side > 0.0 else 2.6})


const SINK := -0.0135          # the legs' tops run in under the pelvis: no ledge

# Pelvis and thighs lit as one cloth where they meet: both take the thigh's own outward normal there, so the join doesn't
# show; and under the fork the cloth is not turned so far down that it goes black.
static func _one_cloth(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var c0: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	for i in v.size():
		if absf(c0[i * 4 + 3] - P_DENIM) > 0.1 or col[i].a < 0.85 or v[i].y < 0.88 or v[i].y > 1.12:
			continue
		var p := v[i]
		var hip := col[i].a < 0.95
		var c := M.leg_center(1.0 if p.x >= 0.0 else -1.0, p.y)
		var out := Vector3(p.x - c.x, 0.0, p.z - c.z)
		var w := smoothstep(1.03, 0.97, p.y) if hip else smoothstep(0.885, 0.945, p.y)
		if hip:
			w *= smoothstep(0.5, 1.15, absf(atan2(out.x * signf(p.x), out.z) + PI * 0.5)) * smoothstep(0.03, 0.06, absf(p.x))
			var dn := maxf(-nrm[i].y, 0.0)
			nrm[i] = Vector3(nrm[i].x, nrm[i].y + 0.6 * dn, nrm[i].z + 0.45 * dn * clampf(p.z / 0.05, -1.0, 1.0)).normalized()
		else:
			col[i].r = lerpf(col[i].r, 0.6, w)
		if w > 0.0 and out.length() > 0.02:
			nrm[i] = nrm[i].lerp(out.normalized(), w).normalized()
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_COLOR] = col
	var o := ArrayMesh.new()
	o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, m.surface_get_format(0) & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
	return o


static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(M.rule())
	_hips(b)
	_belt(b)
	var n := 20
	for side: float in [-1.0, 1.0]:
		var o := _leg_opts(side)
		var hem: float = o["hem"]
		var drop: float = o["drop"]
		var ph: float = o["phase"]
		var rings := []
		var uv2s := []
		var shade := []
		var ys := [1.03, 1.004, 0.989, 0.974, 0.958, 0.94, 0.922]      # (close rows where the pelvis lies on them)
		for y: float in GK.trouser_ys(M, M.LEG_TOP, hem, float(o["fold_h"]), true):
			if y < 0.91:
				ys.append(y)
		for y: float in ys:
			var ring := []
			for j in n:
				var a := TAU * j / n
				var yy := y - drop * smoothstep(hem + 0.06, hem, y) * (0.5 - 0.5 * cos(a))
				var jf := _jean_fold(yy, a, ph)
				ring.append(GK.trouser_pt(M, side, yy, a, o, jf.x + SINK * smoothstep(0.973, 1.004, yy) * lerpf(0.25, 1.0, smoothstep(0.5, 1.0, absf(wrapf(a + PI * 0.5, -PI, PI))))))
				# (how proud the stacked fold is there: the kit's own wave)
				var top := hem + 0.015
				var zone := smoothstep(top + 0.17, top + 0.05, yy) * smoothstep(top - 0.02, top + 0.01, yy)
				var pg: float = ph + side * 0.7
				var wave := 0.5 + 0.5 * sin((yy - top) / 0.034 * TAU + 1.1 * sin(2.0 * a + pg) + 0.6 * sin(a * 3.0 - pg))
				shade.append(lerpf(jf.y, clampf(0.2 + 0.6 * wave + 12.0 * (jf.x - 0.002), 0.0, 1.0), zone))
			rings.append(ring)
			uv2s.append(Vector2(y, side))
		for e: Array in [[-0.0018, -0.0025], [0.0, -0.0055], [0.014, -0.0065]]:
			var ring := []
			for j in n:
				var a := TAU * j / n
				ring.append(GK.trouser_pt(M, side, hem + float(e[0]) - drop * (0.5 - 0.5 * cos(a)), a, o, float(e[1])))
				shade.append(0.5)
			rings.append(ring)
			uv2s.append(Vector2(hem, side))
		b.group()
		b.paint(Color(0.6, 1, 1, 1), P_DENIM)
		var base: int = b.v.size()
		b.tube(rings, false, uv2s, true)
		for i in shade.size():
			b.col[base + i] = Color(shade[i], 1, 1, 1)
		for i in rings.size():
			b.col[base + shade.size() + i] = Color(shade[i * n], 1, 1, 1)
		_boot(b, side)
	_cache["legs"] = _one_cloth(b.commit())
	return _cache["legs"]


# ---- a heavy laced boot (jess.gd's build on his foot): shaft, foot, a thick lugged sole, laces drawn through
const SHOE_Z0 := -0.135
const SHOE_Z1 := 0.226
const SHOE_W := [[0.0, 0.039], [0.2, 0.043], [0.45, 0.05], [0.62, 0.0545], [0.78, 0.053], [0.9, 0.046], [1.0, 0.031]]
const SHOE_TOP := [[0.0, 0.135], [0.1, 0.146], [0.28, 0.148], [0.42, 0.132], [0.58, 0.104], [0.74, 0.09], [0.88, 0.083], [1.0, 0.064]]
const SOLE_TOP := [[0.0, 0.049], [0.22, 0.049], [0.3, 0.041], [0.45, 0.036], [0.6, 0.034], [1.0, 0.034]]
const SHAFT_D := 0.0165


static func _shoe_end(t: float) -> float:
	return pow(maxf(1.0 - pow(absf(2.0 * t - 1.0), 7.0), 0.0), 0.5)


# The foot's top at z, dx off its middle (model y).
static func _shoe_y(z: float, dx: float) -> float:
	var t := (z - SHOE_Z0) / (SHOE_Z1 - SHOE_Z0)
	var top := K.curve(SHOE_TOP, t)
	var bot := K.curve(SOLE_TOP, t)
	var w := K.curve(SHOE_W, t) * _shoe_end(t)
	return (top + bot) * 0.5 + (top - bot) * 0.5 * pow(maxf(1.0 - pow(absf(dx) / w, 2.7), 0.0), 1.0 / 2.7)


static func _boot(b, side: float) -> void:
	var x0 := M.HIP_X * side
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BOOT)
	var shaft := []
	for y: float in [0.31, 0.27, 0.23, 0.19, 0.16, 0.135, 0.11, 0.085]:
		var ring := []
		for j in 20:
			ring.append(M.leg_point(side, y, TAU * j / 20.0, SHAFT_D - 0.003 * smoothstep(0.24, 0.3, y)))
		shaft.append(ring)
	b.tube(shaft, false)
	var nr := 20
	var ns := 16
	var rings := []
	var srings := []
	for i in nr + 1:
		var t := 0.5 - 0.5 * cos(float(i) / nr * PI)
		var z := lerpf(SHOE_Z0, SHOE_Z1, t)
		var re := _shoe_end(t)
		var w: float = K.curve(SHOE_W, t) * re + 0.0004
		var top: float = K.curve(SHOE_TOP, t)
		var bot: float = K.curve(SOLE_TOP, t) - 0.001
		var mid := (top + bot) * 0.5
		var hh := (top - bot) * 0.5 * lerpf(0.4, 1.0, re) + 0.0004
		var xin := 0.004 * smoothstep(0.5, 1.0, t)
		var ring := []
		for j in ns:
			var a := TAU * j / ns
			ring.append(Vector3(x0 + _sq(cos(a), 0.74) * w - xin * side, mid + _sq(sin(a), 0.74 if sin(a) > 0.0 else 0.45) * hh, z))
		rings.append(ring)
		var sw: float = K.curve(SHOE_W, t) * re + 0.0062 * lerpf(0.3, 1.0, re)
		var arch := smoothstep(0.24, 0.3, t) * smoothstep(0.5, 0.42, t)
		var s1: float = K.curve(SOLE_TOP, t) + 0.002
		var sring := []
		for q: Vector2 in [Vector2(0.96, -1), Vector2(1, -0.8), Vector2(1, 0.7), Vector2(0.95, 1), Vector2(0.5, 1),
				Vector2(-0.5, 1), Vector2(-0.95, 1), Vector2(-1, 0.7), Vector2(-1, -0.8), Vector2(-0.96, -1)]:
			sring.append(Vector3(x0 + q.x * sw - xin * side, lerpf(0.012 * arch, s1, q.y * 0.5 + 0.5), z))
		srings.append(sring)
	b.group()
	b.paint(Color(1, 1, 1, 0.8), P_BOOT)
	b.tube(rings, true)
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_BOOT)
	b.tube(srings, true)
	# the laces: crossed over the tongue from the instep up the shaft, a steel eyelet at each end
	var rowsn := [[0.1, 0.0], [0.074, 0.0], [0.048, 0.0], [0.022, 0.0], [0.0, 0.158], [0.0, 0.184], [0.0, 0.21], [0.0, 0.236], [0.0, 0.262]]
	var eye := []
	for k in rowsn.size():
		var e := []
		for s: float in [-1.0, 1.0]:
			var w := 0.0175 + 0.0012 * k
			var p: Vector3
			var nn: Vector3
			if float(rowsn[k][1]) == 0.0:
				var z: float = rowsn[k][0]
				p = Vector3(x0 + s * w, _shoe_y(z, w), z)
				nn = Vector3(s * 0.35, 1.0, 0.45).normalized()
			else:
				var y: float = rowsn[k][1]
				var a := s * side * w / (M.leg_r(y) + SHAFT_D)
				p = M.leg_point(side, y, a, SHAFT_D)
				nn = Vector3(s * 0.4, 0.1, 1.0).normalized()
			e.append([p, nn])
		eye.append(e)
	b.paint(Color(1, 1, 1, 0.3), P_BOOT)
	for k in eye.size() - 1:
		for s in 2:
			var p0: Vector3 = eye[k][s][0] + (eye[k][s][1] as Vector3) * 0.0018
			var p1: Vector3 = eye[k + 1][1 - s][0] + (eye[k + 1][1 - s][1] as Vector3) * 0.0018
			var nm := (((eye[k][0][1] as Vector3) + (eye[k][1][1] as Vector3) + (eye[k + 1][0][1] as Vector3) + (eye[k + 1][1][1] as Vector3)) * 0.25).normalized()
			b.group()
			b.round_tube([p0, p0.lerp(p1, 0.28) + nm * 0.0042, p0.lerp(p1, 0.5) + nm * (0.0052 + 0.0022 * s), p0.lerp(p1, 0.72) + nm * 0.0042, p1], nm, 4,
					func(_t: float) -> float: return 0.0026, false)
	b.paint(Color(1, 1, 1, 1), P_METAL)
	for k in eye.size():
		for s in 2:
			b.group()
			b.blob(eye[k][s][0] + (eye[k][s][1] as Vector3) * 0.0004, 2, 5, func(d: Vector3) -> Vector3: return d * 0.0036)


# ================================================================ the material

# (two_sided: the vest, whose open collar shows its inside round the back of his neck)
static func material(skin: String, two_sided := false) -> ShaderMaterial:
	var params := {"skin_col": Color(skin)}   # (as every skin sends it, so mixed pieces match)
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k]).linear_to_srgb()   # (they arrive linear)
	if not two_sided:
		params["ink_right"] = load(SLEEVE_RIGHT)
		params["ink_left"] = load(SLEEVE_LEFT)
	return K.material("road_captain" + ("_2" if two_sided else ""),
			"shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "") + _code(), params)


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var u := ""
	for k in PALETTE:
		u += "uniform vec3 %s_col;\n" % k
	_cache["code"] = SHADER.replace("$UNIFORMS", u).replace("$CLOTH", GK.CLOTH) \
			.replace("$NECK_BOT", "%.4f" % NECK_BOT).replace("$NECK_TOP", "%.4f" % NECK_TOP).replace("$LEG_X", "%.4f" % M.leg_center(1.0, 1.05).x).replace("$LEG_Z", "%.4f" % M.leg_center(1.0, 1.05).z) \
			.replace("$HEM", "%.4f" % HEM).replace("$JHEM", "%.4f" % float(JEANS["hem"])).replace("$ARM_Y", "%.6f" % M.ARM_Y) \
			.replace("$HIP_X", "%.6f" % M.HIP_X)
	return _cache["code"]


const SHADER := """
uniform vec3 skin_col;
$UNIFORMS
varying vec3 rp;
varying float part;
varying vec4 vcol;

vec3 unit(vec3 v, vec3 fb) { float l2 = dot(v, v); return l2 > 1e-20 ? v * inversesqrt(l2) : fb; }
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }

void vertex() {
	part = CUSTOM0.w;
	rp = CUSTOM0.xyz;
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
float ga(float x, float s) { return exp(-(x / s) * (x / s)); }
$CLOTH
// a height h (metres) pressed into the normal
vec3 bump(vec3 n, vec3 pos, float h) {
	vec3 dx = dFdx(pos);
	vec3 dy = dFdy(pos);
	vec3 r1 = cross(dy, n);
	vec3 r2 = cross(n, dx);
	float det = dot(dx, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return unit(abs(det) * n - g, n);
}

// Leather: a pebbled grain, a broad soft sheen where it faces the sky, brighter still at grazing angles; `wear` 0..1
// rubs it brown and matt. Never pure black: its forms must show across the map.
vec3 leather(vec3 p, inout vec3 n, vec3 pos, vec3 vv, vec3 up_v, float wear, inout float rough, inout float spec) {
	float px = length(fwidth(p));
	float near = 1.0 - smoothstep(0.0015, 0.004, px);
	float grain = n3(p * 420.0) * 0.6 + n3(p * 900.0) * 0.4;
	float broad = n3(p * 26.0) * 0.6 + n3(p * 60.0) * 0.4;
	n = bump(n, pos, (grain * 0.00045 + n3(p * 70.0) * 0.0012) * near);
	float up = dot(n, up_v);
	float f = pow(1.0 - clamp(dot(n, vv), 0.0, 1.0), 2.5);
	vec3 c = mix(leather_dark_col, leather_col, 0.45 + 0.55 * broad);
	c = mix(c, leather_hi_col, 0.34 * smoothstep(0.05, 0.95, up) + 0.34 * f);
	// (scuffs: pale, dry patches)
	float scuff = smoothstep(0.6, 0.85, n3(p * vec3(34.0, 20.0, 34.0) + 7.0)) * smoothstep(0.35, 0.7, grain);
	wear = clamp(wear * (0.55 + 0.9 * broad) + 0.12 * scuff, 0.0, 1.0);
	c = mix(c, worn_col, wear * 0.75);
	c *= 0.93 + 0.12 * mix(0.5, grain, near);
	rough = mix(0.46, 0.7, wear) + 0.08 * broad;
	spec = 0.5;
	return c;
}

vec3 steel(vec3 n, vec3 vv, mat4 iv) {
	vec3 r = (iv * vec4(reflect(-vv, n), 0.0)).xyz;
	vec3 c = mix(steel_dark_col, steel_dark_col * 0.5, smoothstep(-0.3, -0.02, r.y));
	c = mix(c, steel_col, smoothstep(0.0, 0.12, r.y));
	return mix(c, steel_col * 0.8, smoothstep(0.25, 0.6, r.y) * smoothstep(1.0, 0.7, r.y));
}

// Denim: a fine twill, indigo worn pale where it rubs. fade 0..1, fold 0..1 (how proud: worn on the ridges, dark in the
// valleys)
vec3 denim(vec3 p, float along, float fade, float fold, vec3 n, vec3 vv) {
	float tw = 0.5 + 0.5 * sin((p.y + along * 0.7) * 2400.0);
	tw = mix(tw, 0.5, smoothstep(0.3, 1.0, fwidth((p.y + along * 0.7) * 2400.0) / 3.0));
	float slub = n3(vec3(along * 260.0, p.y * 36.0, 2.0));
	float cloud = n3(p * 17.0) * 0.6 + n3(p * 44.0) * 0.4;
	vec3 c = mix(denim_dark_col, denim_col, clamp(0.42 + 0.4 * cloud + 0.28 * (tw - 0.5) + 0.25 * (slub - 0.5), 0.0, 1.0));
	fade = clamp(fade * (0.7 + 0.6 * cloud) + 0.3 * fade * (slub - 0.5), 0.0, 1.0);
	c = mix(c, denim_light_col, fade);
	c *= 0.68 + 0.42 * smoothstep(0.0, 0.85, fold);
	c = mix(c, denim_light_col, 0.2 * smoothstep(0.75, 1.0, fold));
	return gk_cloth(c, n, vv, 0.1);
}

uniform sampler2D ink_right : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ink_left : filter_linear_mipmap_anisotropic, repeat_disable;
// the tattoos: ink `t` in skin `c`. It darkens the skin under it, black heals to a soft blue-black, color keeps some of its own
vec3 inked(vec3 c, vec3 t, float k) {
	float sat = max(t.r, max(t.g, t.b)) - min(t.r, min(t.g, t.b));
	vec3 through = c * mix(vec3(0.115, 0.13, 0.16), vec3(1.0), t);
	float tl = dot(t, vec3(0.3, 0.59, 0.11));
	float cl = dot(through, vec3(0.3, 0.59, 0.11));
	through = mix(through, cl * vec3(0.97, 1.0, 1.04), 0.4 * (1.0 - tl) * (1.0 - smoothstep(0.15, 0.4, sat)));
	vec3 own = mix(through, t * mix(vec3(1.0), c, 0.35) * 0.92, 0.55 * smoothstep(0.12, 0.5, sat));
	return mix(c, own, k);
}

// ---- the patch: q -1..1. rgb its thread, a how high it is stitched
float cap2(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - mix(ra, rb, h);
}
vec4 patch_art(vec2 q) {
	vec4 o = vec4(patch_col * (0.86 + 0.2 * gk_weave(vec3(q, 0.0), 190.0)), 0.0);
	float ax = abs(q.x);
	vec2 p = vec2(ax, q.y);
	// the road: running up from the lower edge to the horizon between the wings, a pale dashed line down it
	float hy = 0.12;
	float rt = clamp((hy - q.y) / (hy + 0.86), 0.0, 1.0);
	float road = max(ax - mix(0.03, 0.30, rt), max(q.y - hy, -0.86 - q.y));
	float ri = inside(road);
	o = mix(o, vec4(road_col * (0.9 + 0.12 * sin(q.y * 150.0) * (1.0 - smoothstep(0.3, 1.0, fwidth(q.y * 150.0)))), 0.5), ri);
	float dash = step(0.45, fract(1.4 / (rt + 0.24)));
	o = mix(o, vec4(silver_col, 0.8), ri * inside(ax - mix(0.004, 0.03, rt)) * dash);
	// the wings: seven long feathers each side fanned from the shoulder, a row of short ones over them, a rolled top
	for (int k = 6; k >= 0; k--) {
		float t = float(k) / 6.0;
		float a = mix(0.42, -1.02, t);
		vec2 r0 = mix(vec2(0.44, 0.3), vec2(0.17, 0.08), t);
		vec2 dir = vec2(cos(a), sin(a));
		float len = mix(0.47, 0.46, t);
		float d = cap2(p, r0, r0 + dir * len, 0.075, 0.045);
		float across = dot(p - r0, vec2(-dir.y, dir.x));
		float st = 0.5 + 0.5 * sin((dot(p - r0, dir) + abs(across) * 0.8) * 130.0);
		st = mix(st, 0.5, smoothstep(0.3, 1.0, fwidth(dot(p, dir)) * 60.0));
		vec3 fc = mix(silver_dark_col, silver_col, 0.45 + 0.4 * st + 0.2 * (1.0 - t));
		fc *= 1.0 - 0.35 * band(across, 0.006);
		o = mix(o, vec4(patch_col * 0.7, 0.2), inside(d - 0.016));
		o = mix(o, vec4(fc, 0.75 + 0.2 * st), inside(d));
	}
	float cv = cap2(p, vec2(0.12, 0.15), vec2(0.56, 0.38), 0.07, 0.085);
	float cs = 0.5 + 0.5 * sin(p.x * 95.0 + p.y * 40.0);
	o = mix(o, vec4(patch_col * 0.7, 0.2), inside(cv - 0.016));
	o = mix(o, vec4(silver_col * (0.88 + 0.12 * mix(cs, 0.5, smoothstep(0.3, 1.0, fwidth(p.x) * 60.0))), 1.0), inside(cv));
	// the halo over them
	float hr = (length(vec2(q.x / 0.37, (q.y - 0.72) / 0.13)) - 1.0) * 0.15;
	float hs = 0.5 + 0.5 * sin(at2(q.y - 0.72, q.x * 0.4) * 40.0);
	o = mix(o, vec4(patch_col * 0.7, 0.2), inside(abs(hr) - 0.038));
	o = mix(o, vec4(gold_col * (0.86 + 0.16 * hs), 0.9), inside(abs(hr) - 0.024));
	return o;
}

float neckline(float th) {
	float t = clamp(abs(th) / 1.05, 0.0, 1.0);
	return mix($NECK_BOT, $NECK_TOP, pow(t, 0.8) * (1.0 - 0.18 * sin(t * 3.14159)));
}

void fragment() {
	// (where on the arm: round it and down it, and how fast that runs from pixel to pixel, worked out for every pixel)
	float iax = abs(rp.x);
	float izc = iax < 0.629 ? mix(0.0, -0.0215, smoothstep(0.254, 0.629, iax)) : mix(-0.0215, -0.0028, smoothstep(0.629, 0.979, iax));
	vec2 iuv = vec2(at2(rp.z - izc, rp.y - $ARM_Y) / 6.2832 + 0.5, iax);
	vec2 idx = dFdx(iuv);
	vec2 idy = dFdy(iuv);
	idx.x -= floor(idx.x + 0.5);
	idy.x -= floor(idy.x + 0.5);
	vec3 c = skin_col;
	float rough = 0.52;
	float spec = 0.42;
	float metal = 0.0;
	float rim = 0.2;
	vec3 back = skin_col * vec3(0.9, 0.42, 0.3) * 0.26;
	vec3 emit = vec3(0.0);
	vec3 nv = unit(NORMAL, vec3(0.0, 0.0, 1.0));
	vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
	vec3 up_v = unit((VIEW_MATRIX * vec4(0.15, 0.95, 0.1, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
	float a = vcol.a;
	float side = rp.x < 0.0 ? -1.0 : 1.0;
	bool skin = false;
	bool tee = false;
	if (part < 0.5) {
		skin = true;
		float ax = abs(rp.x);
		float phi = at2(rp.z, rp.y - $ARM_Y);
		float cc = cos(phi);
		// the tee's armhole: just past the vest's edge
		float hx = cc > 0.0 ? mix(0.216, 0.234, smoothstep(0.0, 1.0, cc)) : mix(0.216, 0.19, smoothstep(0.0, 1.0, -cc));
		if (ax < hx + 0.004 + 0.008 * max(-cc, 0.0)) { skin = false; tee = true; }
	} else if (part < 1.5) {
		float th = at2(rp.x, rp.z);
		if (rp.y < neckline(th)) {
			tee = true;
		} else {
			skin = true;
		}
	} else if (part < 2.5) {
		// ---- the vest
		if (a < 0.3 || !FRONT_FACING) {
			c = lining_col * (0.85 + 0.25 * n3(rp * 120.0));
			c = gk_cloth(c, nv, vv, 0.5);
			rough = 0.6;
			spec = 0.35;
		} else {
			float wear = 0.0;
			float seam = 0.0;
			float st = 0.0;
			float puff = 0.0;
			if (a > 0.9) {
				float e = UV.x;
				float y = UV.y;
				float th = at2(rp.x, rp.z);
				wear = max(ga(e, 0.0055), ga(y - $HEM, 0.006));
				st = max(gk_stitch(e - 0.011, y, 0.0009, 0.0085) * step($HEM + 0.01, y), gk_stitch(y - $HEM - 0.011, e, 0.0009, 0.0085) * step(0.01, e));
				float ath = abs(th);
				float s1;
				if (ath < 1.57) {
					// the fronts: a long panel seam curving from the armhole down past the pockets
					s1 = (ath - (0.98 + 0.12 * sin((y - 1.32) * 5.0))) * 0.17;
				} else {
					// the back: a yoke across the shoulders, two panel seams, a waist seam between them
					s1 = (ath - (2.36 + 0.16 * sin((y - 1.3) * 4.6))) * 0.17;
					float yk = y - (1.715 + 0.03 * cos(th));
					if (abs(yk) < abs(s1)) { s1 = yk; } else if (y > 1.72) { s1 = 1.0; }
				}
				if (y < 1.725 || ath > 1.57) {
					seam = ga(s1, 0.0016);
					wear = max(wear, 0.32 * ga(s1, 0.007));
					puff = 0.0012 * exp(-abs(s1) / 0.006);
					st = max(st, max(gk_stitch(s1 - 0.0058, y + rp.x, 0.0008, 0.0085), gk_stitch(s1 + 0.0058, y + rp.x, 0.0008, 0.0085)));
				}
				// creases where it bends at the waist
				float cr = n3(vec3(th * 5.0, y * 46.0, 1.0));
				puff += 0.0011 * cr * smoothstep(1.6, 1.42, y);
				wear = max(wear, 0.25 * smoothstep(0.66, 0.9, cr) * smoothstep(1.62, 1.44, y));
			} else if (a > 0.7) {
				// the collar (UV.x metres from the fold, UV.y its width)
				float e = UV.y - UV.x;
				wear = max(0.95 * ga(e, 0.0055), 0.3 * ga(UV.x, 0.009));
				st = gk_stitch(e - 0.0105, rp.y + rp.x * 0.7, 0.0009, 0.0085) * step(0.02, UV.y);
				puff = -0.0009 * exp(-abs(e - 0.0105) / 0.004);
			} else if (a > 0.5) {
				// the armhole panels (UV.x metres in from the edge)
				wear = ga(UV.x, 0.0062);
				st = max(gk_stitch(UV.x - 0.0115, UV.y * 0.55, 0.0009, 0.0085), gk_stitch(UV.x - 0.0165, UV.y * 0.55, 0.0009, 0.0085));
				puff = -0.0009 * exp(-abs(UV.x - 0.0115) / 0.004);
			} else {
				wear = 0.35;
			}
			nv = bump(nv, VERTEX, puff * (1.0 - smoothstep(0.002, 0.006, length(fwidth(rp)))));
			c = leather(rp, nv, VERTEX, vv, up_v, wear, rough, spec);
			c *= 1.0 - 0.6 * seam;
			c = mix(c, thread_col * 1.25, st * 0.8);
		}
		back = vec3(0.0);
		rim = 0.12;
	} else if (part < 3.5) {
		c = steel(nv, vv, INV_VIEW_MATRIX);
		metal = 0.3;
		rough = 0.24;
		spec = 0.6;
		emit = c * 0.12;
		back = vec3(0.0);
	} else if (part < 4.5) {
		// a zip: dark tape, two rows of steel teeth meshing down the middle
		float ac = cos(UV.x * 6.2832);
		float u = UV2.x / 0.0052;
		float tf = smoothstep(0.35, 0.9, fwidth(u));
		float tooth = smoothstep(0.12, 0.26, fract(u + (ac > 0.0 ? 0.5 : 0.0))) * smoothstep(0.88, 0.74, fract(u + (ac > 0.0 ? 0.5 : 0.0)));
		tooth = mix(tooth, 0.62, tf);
		float m = tooth * inside(abs(ac) - 0.62) * step(0.0, sin(UV.x * 6.2832));
		c = mix(leather_dark_col * 1.2, mix(steel(nv, vv, INV_VIEW_MATRIX), steel_col, 0.5) * 0.92, m);
		rough = mix(0.8, 0.28, m);
		spec = 0.5;
		metal = 0.25 * m;
		emit = c * 0.08 * m;
		back = vec3(0.0);
	} else if (part < 5.5) {
		// the patch
		if (a > 0.75) {
			vec4 o = patch_art(UV);
			c = o.rgb;
			nv = bump(nv, VERTEX, o.a * 0.0011 * (1.0 - smoothstep(0.0025, 0.007, length(fwidth(rp)))));
		} else {
			float u = UV2.x * 460.0;
			float s = mix(0.5 + 0.5 * sin(u * 2.0), 0.5, smoothstep(0.4, 1.4, fwidth(u)));
			c = mix(silver_dark_col, silver_col, 0.25 + 0.5 * s);
		}
		c = gk_cloth(c, nv, vv, 0.35);
		rough = 0.68;
		spec = 0.3;
		back = vec3(0.0);
	} else if (part < 6.5) {
		float br = n3(rp * 60.0);
		float e = min(UV.y, 1.0 - UV.y);
		c = mix(belt_col, belt_hi_col, 0.25 * br + 0.3 * pow(1.0 - clamp(dot(nv, vv), 0.0, 1.0), 2.0));
		c = mix(c, belt_hi_col, 0.35 * n3(vec3(rp.x * 30.0, rp.y * 300.0, rp.z * 30.0)) * 0.5);
		c = mix(c, belt_hi_col * 1.25, gk_stitch(abs(rp.y - 1.283) - 0.0135, rp.x + rp.z, 0.0008, 0.008) * 0.7);
		rough = 0.48;
		spec = 0.45;
		back = vec3(0.0);
	} else if (part < 7.5) {
		// ---- the jeans: the pelvis and the legs worn as one (ang round the leg from its front, 1.57 the outside)
		if (a > 0.75) {
			bool top = a < 0.95;
			float ax = abs(rp.x);
			float ang = top ? at2(ax - $LEG_X, rp.z - $LEG_Z) : UV.x * 6.2832;
			if (ang < 0.0) { ang += 6.2832; }
			float y = rp.y;
			float sd = side;
			float ca = cos(ang);
			// worn pale down the thighs' fronts and on the knees, a little on the seat, the calves; whiskers at the hips
			float fr = smoothstep(-0.15, 1.0, ca);
			float bk = smoothstep(0.1, 1.0, -ca);
			float fade = 0.56 * fr * ga(y - 0.84, 0.19) + 0.5 * fr * ga(y - 0.6, 0.08) + 0.16 * fr;
			fade += 0.22 * bk * ga(y - 1.0, 0.13) + 0.16 * bk * ga(y - 0.42, 0.1);
			float wh = smoothstep(0.5, 1.0, n3(vec3(ax * 24.0, (y + ax * 0.4) * 105.0, sd + 4.0)));
			float whk = ga(y - 1.05, 0.06) * smoothstep(-0.1, 0.6, ca) * smoothstep(0.03, 0.07, ax) + 0.7 * ga(y - 0.6, 0.05) * smoothstep(0.1, -0.7, ca);
			fade += 0.16 * wh * whk;
			float arc = ang * 0.085;
			c = denim(rp, arc, fade * 0.62, vcol.r - 0.12 * wh * whk, nv, vv);
			// the side seams, felled and topstitched, puckering
			float so = (ang - 1.5708) * 0.085;
			float si = top ? 1.0 : (ang - 4.7124) * 0.085;
			float puck = 0.6 + 0.4 * sin(y * 420.0) * (1.0 - smoothstep(0.3, 1.0, fwidth(y * 420.0)));
			c = mix(c, denim_light_col, 0.4 * puck * (ga(so, 0.005) + 0.6 * ga(si, 0.005)));
			c *= 1.0 - 0.45 * max(ga(so, 0.0017), ga(si, 0.0017));
			float st = max(gk_stitch(so - 0.0055, y, 0.001, 0.0074), max(gk_stitch(si - 0.005, y, 0.001, 0.0074), gk_stitch(si + 0.005, y, 0.001, 0.0074)));
			// the hem: a doubled band, frayed pale at its edge
			float hy = y - $JHEM;
			st = max(st, gk_stitch(hy - 0.019, arc, 0.001, 0.0074));
			c *= 1.0 - 0.3 * ga(hy - 0.0165, 0.002);
			c = mix(c, denim_light_col * 1.08, 0.75 * ga(hy, 0.0045) * (0.5 + 0.8 * n3(vec3(arc * 420.0, y * 90.0, 1.0))));
			c = mix(c, gold_thread_col, st * 0.85);
			if (top) {
				// the fly, the front pockets' curved mouths, the yoke behind, the seat's seam
				float st2 = 0.0;
				float dk = 0.0;
				if (rp.z > -0.012) {
					dk = ga(rp.x, 0.0022) * step(1.0, y);
					float jx = 0.034 * sqrt(clamp((y - 1.115) / 0.04, 0.0, 1.0));
					st2 = max(gk_stitch(rp.x - jx, y, 0.0011, 0.0072) * step(1.115, y), gk_stitch(rp.x + 0.005, y, 0.001, 0.0072) * step(1.0, y));
					float pk = length(vec2(ax - 0.205, y - 1.302) / vec2(0.105, 0.095)) - 1.0;
					dk = max(dk, ga(pk, 0.022) * step(0.08, ax));
					st2 = max(st2, max(gk_stitch((pk - 0.05) * 0.1, y, 0.001, 0.0072), gk_stitch((pk - 0.12) * 0.1, y, 0.001, 0.0072)) * step(0.08, ax));
				} else {
					float yk = y - (1.232 - 0.1 * (0.2 - ax) * 1.6);
					dk = max(ga(yk, 0.0022), ga(rp.x, 0.0022));
					st2 = max(gk_stitch(yk - 0.004, rp.x, 0.001, 0.0072), gk_stitch(yk - 0.0095, rp.x, 0.001, 0.0072));
					st2 = max(st2, gk_stitch(rp.x - 0.005, y, 0.001, 0.0072));
				}
				c *= 1.0 - 0.45 * dk;
				c = mix(c, gold_thread_col, st2 * 0.85);
			}
			// (dark up inside the hem)
			if (!top && !FRONT_FACING) { c *= 0.3; }
		} else if (a > 0.4) {
			float u = abs(UV.x);
			float v = UV.y;
			float eb = min(min((1.0 - u) * 0.044, v * 0.114), (1.0 - v) * 0.114);
			float fade = 0.45 * ga(u - 0.2, 0.5) * ga(v - 0.55, 0.4) + 0.35 * ga(eb - 0.004, 0.005);
			c = denim(rp, rp.x, fade, 0.7, nv, vv);
			float st = max(gk_stitch(eb - 0.0065, rp.x + rp.y, 0.001, 0.0074), gk_stitch(v * 0.114 - 0.013, rp.x, 0.001, 0.0074));
			// (our own back-pocket stitch: a shallow wing)
			float wv = (v - 0.44 + 0.2 * u - 0.16 * u * u * u) * 0.114;
			st = max(st, max(gk_stitch(wv, rp.x, 0.001, 0.0074), gk_stitch(wv - 0.006, rp.x, 0.001, 0.0074)) * step(u, 0.84));
			c = mix(c, gold_thread_col, st * 0.85);
			c *= 1.0 - 0.45 * smoothstep(0.003, 0.0, eb);
		} else {
			c = denim(rp, rp.x, 0.35, 0.7, nv, vv);
		}
		rough = 0.9;
		spec = 0.15;
		back = vec3(0.0);
	} else if (part < 8.5) {
		// ---- the boots
		if (a > 0.7) {
			float zc = mix(-0.064, 0.017, smoothstep(0.15, 0.61, rp.y));
			float lx = abs(abs(rp.x) - $HIP_X);
			bool shaft = a > 0.9;
			float wear = 0.0;
			float st = 0.0;
			float dk = 0.0;
			float puff = 0.0;
			bool front = shaft ? rp.z > zc + 0.01 : (rp.y > 0.07 && rp.z < 0.112);
			if (front) {
				// the tongue between the two rows of eyelets
				float tg = lx - 0.0125;
				dk = 0.5 * inside(tg);
				wear = 0.35 * ga(tg - 0.002, 0.003);
				st = gk_stitch(lx - 0.031, rp.y + rp.z, 0.0008, 0.007) * 0.8;
				puff = 0.0014 * smoothstep(-0.001, 0.0015, tg);
			}
			if (!shaft) {
				// the toe cap, and the heel's counter
				float cap = rp.z - (0.128 - 5.0 * lx * lx);
				dk = max(dk, 0.6 * ga(cap, 0.0018));
				st = max(st, max(gk_stitch(cap - 0.005, rp.x * 1.4, 0.0008, 0.007), gk_stitch(cap - 0.0095, rp.x * 1.4, 0.0008, 0.007)));
				puff += 0.0014 * smoothstep(-0.001, 0.002, cap);
				wear = max(wear, 0.6 * smoothstep(0.17, 0.225, rp.z) * n3(rp * 60.0) + 0.3 * smoothstep(-0.12, -0.137, rp.z));
				float hc = rp.z + 0.05 - (rp.y - 0.05) * 0.35;
				dk = max(dk, 0.55 * ga(hc, 0.0018));
				st = max(st, gk_stitch(hc + 0.005, rp.y, 0.0008, 0.007));
				// creases over the ball of the foot
				float cr = n3(vec3(rp.x * 22.0, rp.z * 130.0, 3.0));
				puff += 0.0016 * cr * ga(rp.z - 0.095, 0.022) * smoothstep(0.012, 0.03, lx);
				// road dust low down
				c = vec3(0.0);
			}
			nv = bump(nv, VERTEX, puff * (1.0 - smoothstep(0.002, 0.006, length(fwidth(rp)))));
			c = leather(rp, nv, VERTEX, vv, up_v, wear, rough, spec);
			c *= 1.0 - dk;
			c = mix(c, thread_col * 1.2, st * 0.8);
			c = mix(c, vec3(0.42, 0.38, 0.33), 0.22 * smoothstep(0.085, 0.045, rp.y) * n3(rp * 40.0));
			rough *= 0.92;
		} else if (a > 0.4) {
			// the sole: thick black rubber, a pale welt stitched round its top, deep lugs round its foot
			c = sole_col * (0.95 + 0.25 * n3(rp * 160.0));
			c = mix(c, leather_hi_col * 0.55, 0.25 * pow(1.0 - clamp(dot(nv, vv), 0.0, 1.0), 2.0));
			float u = (rp.z + rp.x * 0.25) / 0.017;
			float lug = smoothstep(0.12, 0.2, fract(u)) * smoothstep(0.5, 0.42, fract(u));
			lug = mix(lug, 0.3, smoothstep(0.3, 0.8, fwidth(u)));
			c *= 1.0 - 0.6 * lug * smoothstep(0.022, 0.018, rp.y);
			float top = mix(0.049, 0.034, smoothstep(-0.055, 0.03, rp.z));
			c *= 1.0 - 0.45 * ga(rp.y - top + 0.011, 0.0016);
			c = mix(c, worn_col * 1.15, gk_stitch(rp.y - top + 0.0035, rp.z + rp.x, 0.0012, 0.0085) * 0.8);
			c = mix(c, vec3(0.42, 0.38, 0.33), 0.2 * smoothstep(0.03, 0.0, rp.y) * n3(rp * 50.0));
			rough = 0.85;
			spec = 0.2;
		} else {
			c = lace_col * (0.8 + 0.35 * n3(rp * 500.0));
			rough = 0.85;
			spec = 0.2;
		}
		back = vec3(0.0);
	} else if (part < 9.5) {
		// ---- the gloves
		float ax = abs(rp.x);
		float wear = a > 0.75 ? 0.55 * ga(ax - 1.072, 0.012) * smoothstep(0.0, 0.01, rp.y - $ARM_Y) * n3(rp * 70.0) + 0.1 : 0.4;
		float st = 0.0;
		float dk = 0.0;
		if (a > 0.75 && rp.y > $ARM_Y) {
			// three tucks down the back of the hand, a seam across under the knuckles
			for (int k = 0; k < 3; k++) {
				float zk = rp.z - 0.001 - 0.019 * float(k - 1);
				dk = max(dk, 0.5 * ga(zk, 0.0014) * smoothstep(1.0, 1.008, ax) * smoothstep(1.05, 1.042, ax));
			}
			dk = max(dk, 0.45 * ga(ax - 1.056, 0.0014));
			st = gk_stitch(ax - 1.06, rp.z, 0.0007, 0.006);
		}
		c = leather(rp, nv, VERTEX, vv, up_v, wear, rough, spec);
		c *= 1.0 - dk;
		c = mix(c, thread_col * 1.2, st * 0.8);
		back = vec3(0.0);
	} else {
		// the tee's neck band: fine ribs across it
		float u = UV2.x * 900.0;
		float r = mix(0.5 + 0.5 * sin(u), 0.5, smoothstep(0.5, 1.6, fwidth(u)));
		c = mix(tee_col * 0.85, tee_hi_col, 0.35 + 0.35 * r);
		c = gk_cloth(c, nv, vv, 0.3);
		rough = 0.92;
		spec = 0.12;
		back = vec3(0.0);
	}
	if (tee) {
		// the tee: soft washed-black cotton, a few slack folds drawn into it
		float wv = gk_weave(rp, 1500.0);
		float fo = n3(vec3(rp.x * 13.0 + rp.y * 6.0, rp.y * 15.0 - rp.x * 5.0, 3.0));
		nv = bump(nv, VERTEX, 0.0055 * fo * smoothstep(1.32, 1.4, rp.y));
		c = mix(tee_col, tee_hi_col, 0.25 * wv + 0.45 * smoothstep(0.35, 0.9, fo));
		c = gk_cloth(c, nv, vv, 0.4);
		rough = 0.95;
		spec = 0.12;
		back = vec3(0.0);
	}
	if (skin) {
		c = skin_col * (0.975 + 0.04 * n3(rp * 140.0));
		float ax = abs(rp.x);
		if (part < 0.5) {
			float zc = ax < 0.629 ? mix(0.0, -0.0215, smoothstep(0.254, 0.629, ax)) : mix(-0.0215, -0.0028, smoothstep(0.629, 0.979, ax));
			float phi = at2(rp.z - zc, rp.y - $ARM_Y);
			// the muscles' edges: the deltoid's V, the groove between biceps and triceps, the forearm's long line
			float vy = 0.402 + 0.05 * max(cos(phi), 0.0);
			float gr = 0.5 * ga(ax - vy, 0.011) * smoothstep(-0.5, 0.2, cos(phi));
			gr = max(gr, 0.55 * ga(phi - 0.2, 0.13) * smoothstep(0.41, 0.45, ax) * smoothstep(0.58, 0.52, ax));
			gr = max(gr, 0.35 * ga(phi - 1.25, 0.12) * smoothstep(0.66, 0.7, ax) * smoothstep(0.86, 0.76, ax));
			gr = max(gr, 0.4 * ga(ax - 0.622, 0.009) * smoothstep(0.2, 0.9, sin(phi)));
			c = mix(c, c * vec3(0.8, 0.66, 0.6), gr * 0.5);
			c = mix(c, c * vec3(1.03, 0.9, 0.86), 0.35 * smoothstep(0.55, 0.65, ax) * smoothstep(0.98, 0.7, ax) * smoothstep(-0.4, 0.8, cos(phi)));
			// a few grey hairs on the forearms
			float hr = n3(vec3(ax * 260.0 + phi * 40.0, phi * 34.0 - ax * 60.0, 5.0));
			c = mix(c, c * 0.8, smoothstep(0.68, 0.85, hr) * 0.35 * smoothstep(0.66, 0.74, ax) * smoothstep(0.93, 0.88, ax) * smoothstep(-0.2, 0.6, cos(phi)) * (1.0 - smoothstep(0.0012, 0.003, length(fwidth(rp)))));
			// the tattoos
			if (side < 0.0) {
				// his right arm: the full sleeve, from the vest's edge down into the glove
				vec2 iq = vec2(iuv.x - 0.10, (iuv.y - 0.225) / 0.735);
				vec3 it = textureGrad(ink_right, iq, vec2(idx.x, idx.y / 0.735), vec2(idy.x, idy.y / 0.735)).rgb;
				c = inked(c, it, 0.93 * step(ax, 0.975));
			} else {
				// his left: a half sleeve round the outside and the front of the upper arm
				vec2 iq = vec2(0.5 - (iuv.x - 0.585) * 1.28, (iuv.y - 0.275) / 0.315);
				vec3 it = textureGrad(ink_left, clamp(iq, 0.0, 1.0), vec2(-idx.x * 1.28, idx.y / 0.315), vec2(-idy.x * 1.28, idy.y / 0.315)).rgb;
				float inb = smoothstep(0.0, 0.03, iq.x) * smoothstep(1.0, 0.97, iq.x) * smoothstep(0.0, 0.03, iq.y) * smoothstep(1.0, 0.97, iq.y);
				c = inked(c, it, 0.93 * inb);
			}
		} else {
			// a little chest hair in the tee's V, the collarbones' warmth
			float th = at2(rp.x, rp.z);
			c = mix(c, c * vec3(0.93, 0.82, 0.78), 0.4 * ga(rp.x, 0.05) * smoothstep(1.89, 1.82, rp.y));
			c *= 1.0 - 0.22 * ga(rp.y - neckline(th), 0.008);
		}
		rim = 0.2;
	}
	NORMAL = nv;
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	METALLIC = metal;
	EMISSION = pow(clamp(emit, 0.0, 1.0), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
