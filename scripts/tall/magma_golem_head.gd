# The Magma Golem's head and horns (magma_golem.gd is the body, the wings and the one shader that paints them all).
# A big craggy boulder of a head sat low between the shoulders: two heavy brow boulders overhanging deep sockets with
# big round eyes glowing yellow-orange in them (the left brow cocked a little higher), a broad blunt nose, cheek
# boulders, and a wide, lopsided grin-crack, one corner curling up higher than the other. The lower jaw is a rock of
# its own, hung on the head bone and hinged under the ears (scripts/mouth_rig.gd drops it now and then standing
# about), with boulders at its corners, a round chin, two stubby tusks and a gap-toothed row of square stone teeth;
# the face steps back behind the crack into a glowing maw (painted from rest position: the shader's MOUTH_*).
# Everything is shaped at unit size round HEAD_C and drawn HS times bigger (the shader divides by HS too).
# The crown: two curved obsidian horns sweeping out and up and forward, lava glowing in their cracks and at the tips. He has
# eaten too fast (GULP, a round of 8 s from TIME, the horns by turns): a lump of lava works its way up inside a horn, gulp by gulp,
# the glass over it bulging and cracking; at the tip it swells into a bubble, pops up into the air, and the horn catches it again.
# Model space at rest as tall_kit.gd. Part ids are magma_golem.gd's (the same numbers).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

const P_CORE := 0.0
const P_ROCK := 1.0
const P_EYE := 4.0
const P_HORN := 6.0
const P_HEAD := 7.0
const P_TOOTH := 8.0

const ROCK := "#2e2724"
const LAVA := "#ff6a10"
const EYE := "#ffb020"
const OBSIDIAN := "#141017"
const TOOTH := "#7a6d63"

const HS := 1.17                # the head is drawn this much bigger than the numbers below (round HEAD_C)
const HEAD_C := Vector3(0.0, 2.095, 0.05)
const HEAD_R := Vector3(0.135, 0.115, 0.13)
const EYE_X := 0.051            # the eyes' middles (from HEAD_C)
const EYE_Y := 0.006
const MOUTH_Y := -0.056         # the grin-crack's middle line (from HEAD_C, unit size): grin(x)
const MOUTH_K := 1.9            # its curve up toward the corners
const MOUTH_T := 0.12           # its tilt (his left corner higher)
const MOUTH_C := 0.013          # and that corner curling up a bit more: a cheeky smirk
const MOUTH_W := 0.1            # half its width
const GAP := 0.013              # the crack: the jaw's top this far under the lip
const JAW_C := Vector3(0.0, -0.083, 0.028)          # the jaw rock's middle (from HEAD_C, unit size)
const JAW_HINGE := HEAD_C + Vector3(0.0, -0.05, -0.05) * HS   # under the ears (model space)
const JAW_OPEN := 0.3           # radians, its widest

static var _cache := {}


# The grin-crack's middle line at x (unit size, from HEAD_C).
static func grin(x: float) -> float:
	return MOUTH_Y + MOUTH_K * x * x + MOUTH_T * x + MOUTH_C * smoothstep(0.055, 0.1, x)


static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


static func _ih(x: int, y: int, z: int) -> float:
	var h: int = x * 374761393 + y * 668265263 + z * 1274126177
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFF) / 16777215.0


# Smooth value noise from the integer hash, 0..1.
static func _vn(p: Vector3) -> float:
	var ix := floori(p.x)
	var iy := floori(p.y)
	var iz := floori(p.z)
	var f := p - Vector3(ix, iy, iz)
	f = f * f * (Vector3(3, 3, 3) - 2.0 * f)
	var x0 := lerpf(lerpf(_ih(ix, iy, iz), _ih(ix + 1, iy, iz), f.x), lerpf(_ih(ix, iy + 1, iz), _ih(ix + 1, iy + 1, iz), f.x), f.y)
	var x1 := lerpf(lerpf(_ih(ix, iy, iz + 1), _ih(ix + 1, iy, iz + 1), f.x), lerpf(_ih(ix, iy + 1, iz + 1), _ih(ix + 1, iy + 1, iz + 1), f.x), f.y)
	return lerpf(x0, x1, f.z)


static func _smin(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25


# Cut planes for the crags: [normal, offset] from a fixed seed, facing up, out and back (never the face).
static func _planes(seed: int, n: int, r: Vector3, keep: float, back := true) -> Array:
	if _cache.has("pl%d" % seed):
		return _cache["pl%d" % seed]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out := []
	while out.size() < n:
		var nv := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.6, 1.0), rng.randf_range(-1.0, 1.0))
		if nv.length() < 0.3:
			continue
		nv = nv.normalized()
		if back and nv.z > 0.35:
			continue
		var sup := Vector3(r.x * nv.x, r.y * nv.y, r.z * nv.z).length()
		out.append([nv, sup * rng.randf_range(keep, 0.985)])
	_cache["pl%d" % seed] = out
	return out


# A closed surface round `c`, rows and columns closest together at the front (the face).
static func _shell(b, c: Vector3, lat: int, lon: int, surf: Callable) -> void:
	var rows := []
	for i in lat + 1:
		var w := -1.0 + 2.0 * i / lat
		var th := PI * 0.5 + PI * 0.5 * signf(w) * pow(absf(w), 1.25)
		var row := []
		for j in lon:
			var u := -1.0 + 2.0 * j / lon
			var ph := PI * signf(u) * pow(absf(u), 1.5)
			row.append(c + surf.call(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, true)


# ---------------- the head ----------------

# The head the way `d` points (from HEAD_C): a squarish block with crags cut off its crown and back, and the face's
# features pushed out of its front.
static func _head_r(d: Vector3) -> Vector3:
	var n := 2.5
	var ry := HEAD_R.y * (1.0 if d.y > 0.0 else 1.05)
	var r := 1.0 / pow(pow(absf(d.x) / HEAD_R.x, n) + pow(absf(d.y) / ry, n) + pow(absf(d.z) / HEAD_R.z, n), 1.0 / n)
	for pl in _planes(5127, 17, HEAD_R, 0.86):
		var dn: float = d.dot(pl[0])
		if dn > 0.05:
			r = _smin(r, pl[1] / dn, 0.007)
	# knobbly, like a boulder (away from the face)
	r += (0.007 * (_vn(d * 3.5 + Vector3(5.0, 1.0, 2.0)) - 0.5) + 0.004 * (_vn(d * 9.0) - 0.5)) * (1.0 - smoothstep(0.2, 0.7, d.z))
	var p := d * r
	var f := smoothstep(0.05, 0.6, d.z)
	if f > 0.0:
		var x := p.x
		var y := p.y
		var ax := absf(x)
		var z := 0.0
		var by := y - 0.036 + 0.06 * (ax - 0.04)
		z += 0.042 * exp(-pow(by / 0.016, 2.0)) * smoothstep(0.128, 0.075, ax)   # the brow shelf
		z -= 0.01 * exp(-pow((by + 0.016) / 0.008, 2.0)) * smoothstep(0.12, 0.07, ax)                         # undercut beneath it
		z += 0.008 * g2(x, y - 0.048, 0.022, 0.02)                                                            # its middle knot
		z -= 0.03 * g2(ax - EYE_X, y - EYE_Y, 0.025, 0.018)                                                  # deep sockets
		z += 0.03 * g2(x, y + 0.016, 0.018, 0.024) + 0.016 * g2(x, y + 0.034, 0.03, 0.012)                   # a broad, blunt nose
		z += 0.01 * g2(ax - 0.08, y + 0.026, 0.03, 0.02)                                                     # under the cheek boulders
		var ym := grin(x)
		var inside := smoothstep(MOUTH_W + 0.022, MOUTH_W - 0.008, ax)
		z -= 0.05 * smoothstep(ym + 0.002, ym - 0.012, y) * inside                                             # the maw behind the crack
		z += 0.008 * exp(-pow((y - ym - 0.009) / 0.008, 2.0)) * inside                                         # a rocky upper lip
		p.z += z * f
	# (under the jaw's sides, the head draws in: the jaw rock is the face's lower half)
	p.x *= 1.0 - 0.12 * smoothstep(-0.05, -0.1, p.y) * smoothstep(-0.05, 0.05, p.z)
	return p


# A point on the face (unit size x, y from HEAD_C), in model space.
static func surface(x: float, y: float) -> Vector3:
	var d := Vector3(x / HEAD_R.x, y / HEAD_R.y, 0.0)
	d.z = sqrt(maxf(0.05, 1.0 - d.x * d.x - d.y * d.y))
	return HEAD_C + _head_r(d.normalized()) * HS


# A craggy boulder round c (model space), radii r (unit size), turned `roll` about z.
static func _boulder(b, c: Vector3, r: Vector3, roll: float, seed: float, lat := 12, lon := 18) -> void:
	b.group()
	var cuts := _planes(7000 + int(seed * 13.0), 6, r, 0.78, false)
	b.blob(c, lat, lon, func(d: Vector3) -> Vector3:
		var lump := 1.0 + 0.2 * (_vn(d * 2.2 + Vector3(seed, seed * 0.7, 1.0)) - 0.5) + 0.08 * (_vn(d * 5.0 + Vector3(seed, 2.0, 0.0)) - 0.5)
		var e := 1.0 / Vector3(d.x / r.x, d.y / r.y, d.z / r.z).length()
		for pl in cuts:
			var dn: float = d.dot(pl[0])
			if dn > 0.05:
				e = _smin(e, pl[1] / dn, 0.004)
		var q := d * e * lump * HS
		return Vector3(q.x * cos(roll) - q.y * sin(roll), q.x * sin(roll) + q.y * cos(roll), q.z))


static func head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(ROCK), P_HEAD)
	_shell(b, HEAD_C, 44, 68, func(d: Vector3) -> Vector3: return _head_r(d) * HS)
	# the brow: two heavy boulders overhanging the eyes (his left one cocked up a little), a knot between them
	b.paint(Color(ROCK).darkened(0.08), P_ROCK)
	for side: float in [-1.0, 1.0]:
		var lift := 0.006 if side > 0.0 else 0.0
		var c := surface(0.05 * side, 0.044 + lift) + Vector3(0.0, 0.004, -0.012) * HS
		_boulder(b, c, Vector3(0.05, 0.021, 0.032), (-0.2 + 0.12 * (1.0 if side > 0.0 else 0.0)) * side, 3.0 + side, 14, 20)
	_boulder(b, surface(0.0, 0.05) + Vector3(0.0, 0.0, -0.014) * HS, Vector3(0.024, 0.02, 0.022), 0.0, 9.0, 8, 12)
	# the cheeks: boulders pushed up under the eyes by the grin
	for side: float in [-1.0, 1.0]:
		var cy := -0.018 + (0.006 if side > 0.0 else 0.0)
		var c := surface(0.088 * side, cy) + Vector3(0.0, 0.0, -0.016) * HS
		_boulder(b, c, Vector3(0.03, 0.024, 0.026), 0.35 * side, 11.0 + side)
	# the eyes: big round coals in the sockets, under the brow
	b.paint(Color(EYE), P_EYE)
	for side: float in [-1.0, 1.0]:
		var c := surface(EYE_X * side, EYE_Y) + Vector3(0.0, 0.0, -0.005)
		b.group()
		b.blob(c, 10, 14, func(d: Vector3) -> Vector3: return d * Vector3(0.0205, 0.0175, 0.012) * HS)
	# the neck: molten, mostly hidden between the shoulders' plates and under the head
	b.group()
	b.use(["chest", "head"])
	b.paint(Color(LAVA), P_CORE)
	var rings := []
	for i in 7:
		var t := float(i) / 6.0
		var y := lerpf(1.9, HEAD_C.y - 0.05, t)
		var r := lerpf(0.088, 0.078, t)
		var ring := []
		for j in 18:
			var a := TAU * j / 18.0
			ring.append(Vector3(sin(a) * r, y, cos(a) * r + lerpf(0.012, 0.035, t)))
		rings.append(ring)
	b.tube(rings, false)
	_cache["head"] = b.commit()
	return _cache["head"]


# His head's points in head-bone space (horns and halos sit on it): the crown of the rock.
static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for p: Vector3 in head_mesh().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if p.y > HEAD_C.y + 0.018 and p.y < HEAD_C.y + 0.23 and absf(p.x) < 0.23:
			out.append(to_bone * p)
	_cache["hull"] = out
	return out


# ---------------- the jaw ----------------

# The jaw rock (from HEAD_C + JAW_C): a heavy rounded slab, a soft U at the chin, its top flat under the grin-crack.
static func _jaw_r(d: Vector3) -> Vector3:
	var rr := Vector3(0.1, 0.042, 0.1)
	var n := 2.4
	var r := 1.0 / pow(pow(absf(d.x) / rr.x, n) + pow(absf(d.y) / rr.y, n) + pow(absf(d.z) / rr.z, n), 1.0 / n)
	for pl in _planes(5131, 7, rr, 0.92):
		var dn: float = d.dot(pl[0])
		if dn > 0.05 and (pl[0] as Vector3).y < 0.4:
			r = _smin(r, pl[1] / dn, 0.008)
	var p := d * r
	# its back corners round in under the ears; the chin a little forward and full (a friendly underbite)
	p.z += 0.01 * smoothstep(0.0, 0.08, p.z) * smoothstep(0.06, 0.0, absf(p.x))
	var top := grin(p.x) - GAP - JAW_C.y
	if p.y > top:
		p.y = top + (p.y - top) * 0.12
	return p


# The jaw's top (model space) under the grin at model x.
static func _jaw_top(x: float) -> float:
	return HEAD_C.y + (grin(x / HS) - GAP) * HS


static func jaw_mesh() -> ArrayMesh:
	if _cache.has("jaw"):
		return _cache["jaw"]
	var b := K.Bag.new()
	b.use(["head"])
	var c := HEAD_C + JAW_C * HS
	# the slab, its top edge glowing where the crack is (UV2.x: the shader's edge glow)
	var rows := []
	var glow := []
	var lat := 18
	var lon := 32
	for i in lat + 1:
		var th := PI * float(i) / lat
		var row := []
		var grow := []
		for j in lon:
			var ph := TAU * float(j) / lon
			var p := c + _jaw_r(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))) * HS
			row.append(p)
			grow.append(Vector2(1.0 - smoothstep(0.0, 0.018, _jaw_top(p.x) - p.y), 0.37))
		rows.append(row)
		glow.append(grow)
	b.paint(Color(ROCK).darkened(0.05), P_ROCK)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, true, [], glow)
	# boulders at its corners and a round chin knob
	b.paint(Color(ROCK).darkened(0.1), P_ROCK)
	for side: float in [-1.0, 1.0]:
		_boulder(b, c + Vector3(0.082 * side, 0.002, 0.012) * HS, Vector3(0.03, 0.03, 0.04), 0.25 * side, 21.0 + side)
	_boulder(b, c + Vector3(0.006, -0.026, 0.082) * HS, Vector3(0.044, 0.028, 0.026), 0.06, 27.0, 10, 14)
	# two stubby tusks (his left one bigger and crooked) and a gap-toothed row of square stone teeth
	b.paint(Color(TOOTH), P_TOOTH)
	for side: float in [-1.0, 1.0]:
		var big := 1.18 if side > 0.0 else 1.0
		var x := 0.064 * side * HS
		var zf := c.z + (0.078 - 0.012 * absf(x / HS) / 0.064) * HS
		var base := Vector3(x, _jaw_top(x) - 0.004, zf)
		var path := K.spline([base, base + Vector3(0.003 * side, 0.016, 0.004) * HS * big,
				base + Vector3((0.009 if side > 0.0 else 0.006) * side, 0.031, 0.003) * HS * big], 8)
		b.group()
		b.round_tube(path, Vector3.BACK, 8, func(t: float) -> float: return lerpf(0.0118, 0.0035, pow(t, 1.2)) * HS * big)
	for tx: Vector2 in [Vector2(-0.035, 0.9), Vector2(-0.013, 1.05), Vector2(0.022, 1.0), Vector2(0.042, 0.85)]:
		var x := tx.x * HS
		var y := _jaw_top(x)
		b.group()
		b.blob(Vector3(x, y + 0.001, c.z + (0.087 - 0.25 * tx.x * tx.x * 10.0) * HS), 5, 8, func(d: Vector3) -> Vector3:
			return d * Vector3(0.0095, 0.0078, 0.0075) * HS * tx.y)
	_cache["jaw"] = b.commit_rigid()
	return _cache["jaw"]


# ---------------- the crown: obsidian horns ----------------

# Two curved horns of black glass from the upper sides of the head, out, up and forward, ringed as they grow, lava
# glowing in their cracks and at their tips. Fitted to whatever head the hull describes (scaled to its width, set on
# its top), as Krampus's are.
static func crown(hull: PackedVector3Array, mat: Material) -> Node3D:
	var n := Node3D.new()
	n.name = "ObsidianHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = _horn_mesh()
	mi.material_override = mat
	var own := hull()
	var top0 := -INF
	var hs0 := 0.0
	for p in own:
		top0 = maxf(top0, p.y)
		hs0 = maxf(hs0, absf(p.x))
	var top := -INF
	var hs := 0.0
	for p in hull:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	var k := hs / hs0 if hs0 > 0.0 and hs > 0.0 else 1.0
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(0, top - top0 * k, 0) if top > -INF else Vector3.ZERO
	mi.extra_cull_margin = 0.02
	n.set_meta("card_time", 5.35)
	n.add_child(mi)
	var drop := MeshInstance3D.new()
	drop.name = "LavaDrops"
	drop.mesh = _drop_mesh()
	drop.material_override = drop_material()
	drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drop.extra_cull_margin = 0.2 * k
	drop.scale = mi.scale
	drop.position = mi.position
	n.add_child(drop)
	return n


static func drop_material() -> ShaderMaterial:
	return K.material("golem_drops", DROP_SHADER.replace("$GULP", GULP), {"tip": _horn_tip()})


static func _horn_tip() -> Vector3:
	return K.space("head") * (HEAD_C + (HORN_LINE[-1] as Vector3) * HS)


# What comes out of the horns: a big drop to each and three small ones that fly off it. COLOR.r which horn (0 his right), g which drop.
static func _drop_mesh() -> ArrayMesh:
	if _cache.has("drops"):
		return _cache["drops"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var tip := _horn_tip()
	for side in 2:
		for i in 4:
			b.group()
			b.paint(Color(side, i / 4.0, 0.0), 0.0)
			b.blob(tip * Vector3(side * 2.0 - 1.0, 1, 1), 12 if i == 0 else 4, 18 if i == 0 else 6, func(d: Vector3) -> Vector3: return d * 0.002)      # (tiny: the crouch measures a crown by its meshes' boxes)
	_cache["drops"] = b.commit_rigid()
	return _cache["drops"]


const GULP := """
// c: how far this horn's round has gone, s (x: which side a point is on; the left horn comes four seconds after the right)
float round_of(float x) { return mod(TIME + (x > 0.0 ? 4.0 : 0.0), 8.0); }
float gulp(float along, float x) {
	float c = round_of(x);
	float step_ = c / 0.42;                                             // five gulps up
	float at = min(floor(step_) + smoothstep(0.25, 0.95, fract(step_)), 5.0) * 0.21 - 0.05;
	float up = exp(-pow(abs((along - at) / mix(0.1, 0.06, clamp(at, 0.0, 1.0))), 2.0)) * smoothstep(0.0, 0.3, c) * (1.0 - smoothstep(2.1, 2.5, c));
	float back = max(c - 3.62, 0.0);                                    // swallowed again: a smaller one runs down and is gone
	float down = 0.6 * exp(-pow(abs((along - (1.0 - back * 1.1)) / 0.08), 2.0)) * step(0.0001, back) * (1.0 - smoothstep(0.3, 0.8, back));
	return up * mix(1.0, 0.75, along) + down;
}
"""

const DROP_SHADER := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 tip;
varying float hot;
varying vec3 skin_;
$GULP
void vertex() {
	float sd = COLOR.r * 2.0 - 1.0;
	float c = round_of(sd);
	int i = int(COLOR.g * 4.0 + 0.5);
	vec3 home = vec3(tip.x * sd, tip.yz);
	vec3 q = (VERTEX - home) / 0.002;
	float swell = smoothstep(1.95, 2.55, c);
	float f = clamp((c - 2.6) / 1.0, 0.0, 1.0);        // in the air
	float r;
	vec3 at = home;
	if (i == 0) {
		r = 0.031 * swell * (1.0 - smoothstep(3.55, 3.68, c)) * (1.0 + 0.1 * sin(c * 22.0) * swell * (1.0 - f));
		at += vec3(0.0, 0.62 * f * (1.0 - f) + 0.014 * swell * (1.0 - f), 0.02 * sin(PI * f));
		float fast = (1.0 - 2.0 * f) * step(0.001, f) * step(f, 0.999);
		q *= vec3(1.0 - 0.18 * abs(fast), 1.0 + 0.35 * abs(fast), 1.0 - 0.18 * abs(fast));
		q += 0.09 * sin(q.yzx * 4.0 + TIME * 7.0);
	} else {
		float g = clamp((c - 2.6) / (0.55 + 0.12 * float(i)), 0.0, 1.0);
		float a = float(i) * 2.2 + sd;
		at += vec3(cos(a) * 0.07 * g, 0.5 * g * (1.0 - 0.95 * g), sin(a) * 0.07 * g);
		r = 0.009 * step(0.001, g) * (1.0 - g);
	}
	VERTEX = at + q * r;
	hot = 1.0 - 0.35 * f;
	skin_ = (VERTEX - at) / max(r, 0.0001);
}
void fragment() {
	float f = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	vec3 c = mix(vec3(0.72, 0.1, 0.01), vec3(1.0, 0.3, 0.02), smoothstep(0.1, 0.5, f));
	c = mix(c, vec3(1.0, 0.56, 0.1), smoothstep(0.62, 1.0, f));
	// (a skin forms on it in the air, swimming about)
	vec3 s = skin_ * 3.1 + vec3(0.0, TIME * 0.9, 0.4 * TIME);
	float crust = smoothstep(0.25, 0.75, sin(s.x + sin(s.y * 1.7)) * sin(s.y + sin(s.z * 1.3)) + sin(s.z * 1.9 + s.x) * 0.5);
	c = mix(c, vec3(0.42, 0.045, 0.01), crust * (1.0 - 0.75 * hot * hot) * 0.9);
	ALBEDO = c * (0.85 + 0.35 * hot * smoothstep(0.5, 1.0, f));
}
"""

# The horns' line, his left (unit size, from HEAD_C).
const HORN_LINE := [Vector3(0.06, 0.045, 0.0), Vector3(0.11, 0.07, -0.01), Vector3(0.158, 0.088, -0.012), Vector3(0.196, 0.118, 0.0),
		Vector3(0.214, 0.162, 0.02), Vector3(0.208, 0.207, 0.046), Vector3(0.188, 0.24, 0.072), Vector3(0.165, 0.255, 0.09)]


static func _horn_mesh() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(OBSIDIAN), P_HORN)
	var to_bone := K.space("head")
	for side: float in [-1.0, 1.0]:
		var pts := []
		for q: Vector3 in HORN_LINE:
			pts.append(to_bone * (HEAD_C + Vector3(q.x * side, q.y, q.z) * HS))
		var path := K.spline(pts, 64)
		var cnt := path.size()
		b.group()
		b.sweep(path, to_bone.basis * Vector3.BACK, 14, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var a := TAU * j / 14.0
			var r := lerpf(0.046, 0.004, pow(t, 0.8)) * HS * (1.0 + 0.07 * pow(absf(sin(t * 38.0)), 0.6) * (1.0 - t))
			var flat := 1.0 - 0.15 * maxf(0.0, cos(a))
			return Vector2(cos(a) * r * flat, sin(a) * r), true)
	_cache["horns"] = b.commit_rigid()
	return _cache["horns"]
