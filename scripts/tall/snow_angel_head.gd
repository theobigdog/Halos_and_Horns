# The Snow Angel's head (her character is snow_angel.gd: a bundled-up angel of fresh snow; Dec 22, one of six new angels).
# On the women's shared skull and face (woman_face.gd; her neck, normals and the shader's face are the Glass Saint's way,
# glass_saint_head.gd), with:
#   - her own look: round soft cheeks, big wide blue eyes, cheeks and nose tip pink with the cold, a small happy smile;
#   - an ice-blue bob: one smooth sheet (_bob_mesh) from under her hat, parted like a curtain over her forehead, framing
#     her cheeks to the jaw and tucking in at its ends (strands, clumps and sheen in the shader). It stops above every
#     collar, so it sits over any upper;
#   - a white knitted beanie, part of the head: a thick folded cuff with real ribs, a knitted dome gathered at its top.
#     Halos fit to the hat (hull()).
#
#   add(sk, role, palette)  face, neck, hair, beanie (palette overrides PALETTE keys)
#   hull()                  hat, hair and head points above y 1.97 in head-bone space (crowns fit to it)
#   KNIT                    (GLSL) knitted stitches and ribs, shared with snow_angel.gd's scarf, cuffs and mittens
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const WF = preload("res://scripts/tall/woman_face.gd")
const TH = preload("res://scripts/tall/trim_hidden.gd")

# As the other tall heads: BUILT in a design space (head centre DC) and grown GROW times about PIVOT (above the crown).
const DC := Vector3(0.0, 2.1015, 0.014)
const DR := Vector3(0.114, 0.164, 0.147)
const GROW := 1.05
const PIVOT := Vector3(0.0, 2.4, 0.014)


static func grow(p: Vector3) -> Vector3:
	return PIVOT + (p - PIVOT) * GROW


# Colours as seen. (AS_SEEN: sent to the shader as they are; the rest go as the other heads' do, a Color, which arrives
# deeper: the skin must match every other upper's.)
const PALETTE := {
	"skin": "#f8dfd3",
	"hair": "#86cdf0", "hair_dark": "#3b87bd", "hair_light": "#dff4ff",
	"eyes": "#3f8fe0", "eyes_ring": "#143a78", "eyes_light": "#a8e4ff",
	"brows": "#4c6a8c", "lashes": "#1a1c30", "lids": "#c89a98",
	"lips": "#d65466", "lips_dark": "#8f3143", "blush": "#f07f8a",
	"wool": "#dae0e9", "wool_shade": "#aebdd2",
}
const AS_SEEN := ["hair", "hair_dark", "hair_light", "eyes", "eyes_ring", "eyes_light", "brows", "lips", "lips_dark", "blush", "wool", "wool_shade"]

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_HAIR := 1.0      # the scalp under the hat (COLOR.a 0) and the bob (COLOR.a 1; UV: round in clumps, down 0..1)
const P_DOME := 3.0      # the beanie's dome (UV: ribs round, rows up)
const P_CUFF := 4.0      # its folded cuff (the same)

const EYE := Vector2(0.0424, 0.0012)     # (lower and wider apart than the shared face's: younger)
const EYE_W := 0.0298                    # an eye's half width (very large)
const NOSE_Y := WF.NOSE_Y
const MOUTH_Y := WF.MOUTH_Y
const MOUTH_W := 0.0188
const SMILE := 0.0088
const CHIN_Y := WF.CHIN_Y

# The hairline (glass_saint_head.gd's form, even on both sides): only its temples are ever seen, under the hat.
const HAIRLINE := [[-4.08, -0.085], [-3.1416, -0.092], [-2.2, -0.085], [-1.75, -0.07], [-1.45, -0.052], [-1.25, -0.03],
		[-1.05, 0.0], [-0.85, 0.036], [-0.65, 0.066], [-0.4, 0.086], [-0.2, 0.095], [0.0, 0.098], [0.2, 0.095], [0.4, 0.086],
		[0.65, 0.066], [0.85, 0.036], [1.05, 0.0], [1.25, -0.03], [1.45, -0.052], [1.75, -0.07], [2.2, -0.085], [3.1416, -0.092],
		[4.08, -0.085]]

# The beanie: its cuff's lower edge from DC (front, back), the cuff's height, how many ribs go round.
const HAT_FRONT := 0.067
const HAT_BACK := -0.03
const CUFF_H := 0.062
const RIBS := 34

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, role: String, palette := {}) -> void:
	var _r := role
	var one := material(false, palette)
	# (the lower face casts no shadow on the neck and the chest under it: woman_face.gd put_skin)
	WF.put_skin(sk, "SnowHead_Skin", _skin_mesh(), one)
	K.put(sk, "SnowHead_Neck", _neck_mesh(), material(false, palette, true))
	K.put(sk, "SnowHead_Bob", _bob_mesh(), material(true, palette))
	K.put(sk, "SnowHead_Hat", _hat_mesh(), one)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	_skin_mesh()
	for m in [_cache["skin_full"], _neck_mesh(), _bob_mesh(), _hat_mesh()]:
		for p: Vector3 in (m as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if p.y > 1.97:
				out.append(to_bone * p)
	_cache["hull"] = out
	return out


# ---------------- normals (as the other heads: no normal may blend to zero across a triangle) ----------------

static func _renormal(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var own := PackedVector3Array()
	own.resize(v.size())
	for t in idx.size() / 3:
		var a := idx[t * 3]
		var b := idx[t * 3 + 1]
		var c := idx[t * 3 + 2]
		var fn := (v[c] - v[a]).cross(v[b] - v[a])
		own[a] += fn
		own[b] += fn
		own[c] += fn
	for i in v.size():
		var o := own[i]
		if o.length_squared() > 1e-24:
			o = o.normalized()
			if n[i].dot(o) < 0.3:
				n[i] = o
	for pass_i in 6:
		var fixed := 0
		for t in idx.size() / 3:
			var a := idx[t * 3]
			var b := idx[t * 3 + 1]
			var c := idx[t * 3 + 2]
			if _hull_min(n[a], n[b], n[c]) > 0.3:
				continue
			var fn := (v[c] - v[a]).cross(v[b] - v[a])
			if fn.length_squared() < 1e-24:
				continue
			fn = fn.normalized()
			for i in [a, b, c]:
				n[i] = (n[i] + fn * 2.0).normalized()
			fixed += 1
		if fixed == 0:
			break
	arr[Mesh.ARRAY_NORMAL] = n
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


static func _hull_min(a: Vector3, b: Vector3, c: Vector3) -> float:
	var best := 1e9
	for i in 9:
		for j in 9 - i:
			var u := i / 8.0
			var w := j / 8.0
			best = minf(best, (a * (1.0 - u - w) + b * u + c * w).length())
	return best


# ---------------- shapes ----------------

# (the shared face, then reshaped by _young: its lower part shortened, the cheeks rounder, the chin small)
const FACE := {"mouth_w": MOUTH_W, "smile": SMILE, "eye_w": EYE_W, "eye": EYE, "cheeks": 1.35, "nose": 0.55, "chin": -0.004}


# A point of the shared face (from DC) moved to its place on hers: everything from under the eyes down drawn up toward
# them, the cheeks filled out at their sides, the chin narrowed. The skin carries where each point was in its UV, so the
# painted features go with it.
static func _young(q: Vector3) -> Vector3:
	var u := maxf(-0.016 - q.y, 0.0)
	var y := q.y + (0.2 * (u - 0.012 * (1.0 - exp(-u / 0.012))) if u < 0.1 else 0.2 * 0.088)
	var ax := absf(q.x)
	var fore := smoothstep(-0.04, 0.03, q.z)
	var x := ax * (1.0 - 0.13 * smoothstep(-0.074, -0.1, q.y) * fore)
	x += 0.0065 * smoothstep(0.022, -0.02, q.y) * smoothstep(-0.092, -0.058, q.y) * smoothstep(0.04, 0.068, ax) * fore
	return Vector3(x * signf(q.x), y, q.z)


static func _head_r(d: Vector3) -> Vector3:
	return WF.surface(d, FACE)


# The same from woman_face.gd's cached table: what the hair and the hat are built on.
static func _head_fast(d: Vector3) -> Vector3:
	return _young(WF.surface_fast(d, FACE))


static func _hairline(p: Vector3) -> float:
	return K.curve(HAIRLINE, atan2(p.x, p.z))


# The hair pressed under the hat: a smooth even layer over the skull (the hat and the bob stand off this).
static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_fast(d)
	return p + d * (0.007 + 0.006 * smoothstep(0.35, 0.95, absf(d.x)) + 0.004 * smoothstep(0.2, -0.6, d.z))


# The point of that layer at height y (from DC), `a` round from her front toward her left, as [radius from the axis].
# A table (heights every 1 cm, 64 round), smooth between.
const T_Y0 := -0.1
const T_DY := 0.012
const T_NY := 20
const T_NA := 64


static func _table() -> PackedFloat32Array:
	if _cache.has("table"):
		return _cache["table"]
	var t := PackedFloat32Array()
	t.resize(T_NY * T_NA)
	var ts := t.duplicate()
	for j in T_NA:
		var a := TAU * j / T_NA
		var dir := Vector3(sin(a), 0.0, cos(a))
		# (the layer's points up this side, then each height found between two of them)
		for layer in 2:
			var pts := []
			for k in 34:
				var e := lerpf(-1.15, 1.3, k / 33.0)
				var d := dir * cos(e) + Vector3.UP * sin(e)
				var p := _cap_r(d) if layer == 0 else _head_fast(d)
				pts.append(Vector2(Vector2(p.x, p.z).length(), p.y))
			var at := 0
			for i in T_NY:
				var y := T_Y0 + T_DY * i
				while at < 32 and (pts[at + 1] as Vector2).y < y:
					at += 1
				var p0: Vector2 = pts[at]
				var p1: Vector2 = pts[at + 1]
				var r := lerpf(p0.x, p1.x, clampf((y - p0.y) / maxf(p1.y - p0.y, 1e-6), 0.0, 1.0))
				if layer == 0:
					t[i * T_NA + j] = r
				else:
					ts[i * T_NA + j] = r
	_cache["skin_table"] = ts
	_cache["table"] = t
	return t


static func _rad(y: float, a: float) -> float:
	return _look(_table(), y, a)


# Her skin's radius at (y, a), from the same kind of table.
static func _skin_rad(y: float, a: float) -> float:
	_table()
	return _look(_cache["skin_table"], y, a)


static func _look(t: PackedFloat32Array, y: float, a: float) -> float:
	var fy := clampf((y - T_Y0) / T_DY, 0.0, T_NY - 1.001)
	var fa := fposmod(a, TAU) / TAU * T_NA
	var i := int(fy)
	var j := int(fa) % T_NA
	var j2 := (j + 1) % T_NA
	var ty := fy - i
	var ta := fa - floorf(fa)
	return lerpf(lerpf(t[i * T_NA + j], t[i * T_NA + j2], ta), lerpf(t[(i + 1) * T_NA + j], t[(i + 1) * T_NA + j2], ta), ty)


static func _pt(r: float, y: float, a: float) -> Vector3:
	return DC + Vector3(sin(a) * r, y, cos(a) * r)


# ---------------- the head: skin and neck ----------------

static func _skin_mesh() -> ArrayMesh:
	if _cache.has("skin"):
		return _cache["skin"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), P_SKIN)
	WF.shell(b, 50, 54, FACE, DC)
	for i in b.v.size():
		var q: Vector3 = b.v[i] - DC
		b.uv[i] = Vector2(q.x, q.y)
		b.v[i] = DC + _young(q)
	_grow(b, 0)
	_cache["skin_full"] = _renormal(_soft_cheeks(b.commit()))
	# (the skull under the hat and the bob is never seen: not drawn (trim_hidden.gd); the hull comes from the whole skin)
	_cache["skin"] = TH.cull(_cache["skin_full"], func(_c: Vector3, _part: float, cs: Array) -> bool:
		return cs.all(func(p: Vector3) -> bool: return _under_cap(p)))
	# (and the flat triangles round its poles: trim_hidden.gd drop_flat)
	_cache["skin"] = TH.drop_flat(_cache["skin"])
	return _cache["skin"]


# How much of a skin point (from DC, ungrown) is her cheek: from under the eye to the jaw, clear of the nose and lips.
static func _cheek(q: Vector3) -> float:
	return smoothstep(0.021, 0.034, absf(q.x)) * smoothstep(-0.002, -0.018, q.y) * smoothstep(0.0, 0.03, q.z)


# The shared face's fold from the nose to the mouth's corner and the rows of the drawn-up lower face shaded as faint grey
# creases across her cheeks: there the surface is evened out and lit as one round form.
static func _soft_cheeks(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	# (points that sit together move together)
	var at := {}
	var of := PackedInt32Array()
	var p := PackedVector3Array()
	for x in v:
		var key := Vector3i((x * 50000.0).round())
		if not at.has(key):
			at[key] = p.size()
			p.append(x)
		of.append(at[key])
	var near := []
	for i in p.size():
		near.append({})
	for t in idx.size() / 3:
		for k in 3:
			var a := of[idx[t * 3 + k]]
			var b := of[idx[t * 3 + (k + 1) % 3]]
			if a != b:
				near[a][b] = true
				near[b][a] = true
	var w := PackedFloat32Array()
	for x in p:
		w.append(_cheek(PIVOT + (x - PIVOT) / GROW - DC))
	var even := func(f: PackedVector3Array, share: float) -> PackedVector3Array:
		var out := f.duplicate()
		for i in f.size():
			if w[i] > 0.0:
				var s := Vector3.ZERO
				for j: int in near[i]:
					s += f[j]
				out[i] = f[i].lerp(s / near[i].size(), share * w[i])
		return out
	for pass_i in 6:
		p = even.call(p, 0.5)
	var fresh := PackedVector3Array()
	fresh.resize(p.size())
	for t in idx.size() / 3:
		var a := of[idx[t * 3]]
		var b := of[idx[t * 3 + 1]]
		var c := of[idx[t * 3 + 2]]
		var fn := (p[c] - p[a]).cross(p[b] - p[a])
		fresh[a] += fn
		fresh[b] += fn
		fresh[c] += fn
	for i in p.size():
		fresh[i] = fresh[i].normalized() if fresh[i].length_squared() > 1e-24 else Vector3.UP
	for pass_i in 10:
		fresh = even.call(fresh, 0.7)
	for i in v.size():
		var k := of[i]
		if w[k] > 0.0:
			v[i] = p[k]
			n[i] = n[i].lerp(fresh[k].normalized(), smoothstep(0.0, 0.5, w[k])).normalized()
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


# The neck: its own mesh, drawn with the head's shader but taking no shadows (its shade under the jaw painted in the
# shader instead): the jaw's shadow falling across it filtered into a grey dither, a mesh pattern on the skin.
static func _neck_mesh() -> ArrayMesh:
	if _cache.has("neck"):
		return _cache["neck"]
	# (low down it is shaded with the very normals the body gives its skin where the two meet (tall_figure.gd's
	# _neck_normal, the neck as NECK draws it), easing to its own by 1.975: its steep dive under the body, lit as built,
	# drew a ridge like a choker's edge, and any other normals there a step in tone round her neck)
	var m := _neck_build()
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in v.size():
		var w := 1.0 - smoothstep(1.95, 1.975, v[i].y)
		if w > 0.0:
			var an := atan2((v[i].z - F.neck_zc(v[i].y)) / 1.05, v[i].x)
			n[i] = n[i].lerp(F._neck_normal(v[i].y, an), w).normalized()
	arr[Mesh.ARRAY_NORMAL] = n
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	# (Dec 14: its foot, deep under the body's skin, is never seen in any pose: not drawn below NECK_TUCK. trim_hidden.gd)
	_cache["neck"] = TH.cull(out, func(_c: Vector3, _part: float, cs: Array) -> bool:
		return cs.all(func(p: Vector3) -> bool: return p.y < NECK_TUCK))
	return _cache["neck"]


static func _neck_build() -> ArrayMesh:
	var b := K.Bag.new()
	b.use(["chest", "head"])
	# (the neck: not grown, COLOR.a 0.5 so the shader knows)
	b.paint(Color(1, 1, 1, 0.5), P_SKIN)
	var rings := []
	# (rings 2.5 mm apart from 1.9 to 1.96, round where it comes out from under the torso's sheath, 10 mm elsewhere)
	var ys := []
	for i in 6:
		ys.append(1.84 + 0.01 * i)
	for i in 24:
		ys.append(1.9 + 0.0025 * i)
	for i in 9:
		ys.append(1.96 + 0.01 * i)
	for y: float in ys:
		var t := (y - 1.84) / 0.2
		var r := K.curve(F.NECK, y)
		# (where the body's skin is outside it, it goes in under it steeply, so the two cross in one clean line where the
		# body turns its normals to the neck's (~1.93); everywhere above it stands a clear 1.6 mm outside the body's
		# skin: nearly level, the two flickered through each other as a grey mesh, and crossing at a shallow angle the
		# line showed in scallops)
		var round := _torso_round(y) if y < 1.975 else PackedFloat32Array()
		var ring := []
		for j in 36:
			var a := TAU * j / 36.0
			var rj := r
			if not round.is_empty():
				var tr := _round_at(round, a)
				rj = maxf(r - 0.004, tr + 0.0016 - 3.0 * maxf(tr - r, 0.0))
			ring.append(Vector3(cos(a) * rj, y, sin(a) * rj * 1.05 - 0.006 + 0.012 * t))
		rings.append(ring)
	b.tube(rings, false)
	return _renormal(b.commit())


# The body's torso surface round the neck at height y (tall_figure.gd's torso_point, sheath and fillet included): its
# radius in the neck's ellipse (x, and z / 1.05 about neck_zc) by direction, one value a degree.
static func _torso_round(y: float) -> PackedFloat32Array:
	var zc := F.neck_zc(y)
	var out := PackedFloat32Array()
	out.resize(360)
	out.fill(-1.0)
	var best := PackedFloat32Array()
	best.resize(360)
	best.fill(9.0)
	for k in 1440:
		var p := F.torso_point(y, TAU * k / 1440.0)
		var v := Vector2(p.x, (p.z - zc) / 1.05)
		var deg := fposmod(atan2(v.y, v.x), TAU) * 360.0 / TAU
		var bin := int(roundf(deg)) % 360
		var off := absf(deg - roundf(deg))
		if off < best[bin]:
			best[bin] = off
			out[bin] = v.length()
	for pass_i in 8:
		for d in 360:
			if out[d] < 0.0:
				var l := out[(d + 359) % 360]
				var n := out[(d + 1) % 360]
				out[d] = maxf(l, n) if l < 0.0 or n < 0.0 else 0.5 * (l + n)
	return out


static func _round_at(round: PackedFloat32Array, a: float) -> float:
	var deg := fposmod(a, TAU) * 360.0 / TAU
	var i := int(floorf(deg)) % 360
	return lerpf(round[i], round[(i + 1) % 360], deg - floorf(deg))


static func _grow(b, from: int) -> void:
	for i in range(from, b.v.size()):
		b.v[i] = grow(b.v[i])


# ---------------- the bob (design space, grown) ----------------

# The hair under the locks: how low it hangs (from DC) by the angle round her (the same both sides): just out from under
# the hat over her brow, falling beside her eyes to lie on her cheeks, ending at her jaw, a touch shorter at the nape.
const BOB_HEM := [[0.0, 0.0475], [0.46, 0.047], [0.64, 0.03], [0.75, -0.002], [0.815, -0.035], [0.85, -0.07], [0.92, -0.096],
		[1.1, -0.102], [1.6, -0.1], [2.4, -0.099], [3.1416, -0.098]]
const BOB_COLS := 22.0          # strands' bunches round it
const CHEEK_Y := -0.066         # below her cheeks the hair no longer follows her skin


static func _hem(a: float) -> float:
	return K.curve(BOB_HEM, absf(a))


# The angle where the hair's front edge is at height y.
static func _edge_a(y: float) -> float:
	for i in 7:
		var p: Array = BOB_HEM[i]
		var q: Array = BOB_HEM[i + 1]
		if y <= float(p[1]) and y >= float(q[1]):
			return lerpf(p[0], q[0], (float(p[1]) - y) / maxf(float(p[1]) - float(q[1]), 1e-5))
	return 0.0 if y > 0.0 else 1.1


# How far out the hair lies at (y, a): on her head to her ears; beside her face it lies on the cheek; at the back it swells
# out a little and then turns under, in to the nape.
static func _fall(y: float, a: float) -> float:
	var ab := absf(a)
	var near := smoothstep(1.4, 0.95, ab)
	var back := smoothstep(1.5, 2.2, ab)
	var hang := _rad(_floor_at(y, 0.012), a) + 0.004
	var cheek := maxf(_skin_rad(_floor_at(y, CHEEK_Y), a), 0.05) + 0.009
	var r := lerpf(hang, cheek, near * smoothstep(0.03, -0.01, y))
	r += lerpf(0.006 * exp(-pow((y + 0.065) / 0.035, 2.0)) * (1.0 - 0.5 * near), 0.009 * exp(-pow((y + 0.05) / 0.03, 2.0)), back)
	return r - lerpf(0.02 * pow(smoothstep(-0.066, -0.124, y), 1.4), 0.058 * pow(smoothstep(-0.05, -0.128, y), 1.5), back)


# y, but never below `least` (rounded where it stops: no kink down the hair).
static func _floor_at(y: float, least: float) -> float:
	var d := y - least
	return least + 0.5 * (d + sqrt(d * d + 0.00012))


static func _bob_pt(a: float, v: float, inner := 0.0) -> Vector3:
	var hem := _hem(a)
	# (from just inside the hat down)
	var y := lerpf(hat_edge(a) + 0.02, hem, v)
	var r := _fall(y, a)
	var cl := a * BOB_COLS / TAU
	r += (sqrt(absf(sin(PI * cl))) - 0.7) * lerpf(0.0008, 0.002, smoothstep(0.35, 1.0, v))
	# its front edge comes down into her skin (no gap and no inside to be seen anywhere along her face)
	if absf(a) < 1.2 and y > CHEEK_Y - 0.025:
		var d := minf(y - hem, maxf(absf(a) - _edge_a(y), 0.0) * 0.1)
		if y > 0.045:
			d = y - hem
		var on := _skin_rad(maxf(y, CHEEK_Y), a) - 0.0035
		r = lerpf(r, minf(on, r), (1.0 - smoothstep(0.0, 0.013 if y < 0.04 else 0.006, d)) * smoothstep(CHEEK_Y - 0.025, CHEEK_Y - 0.005, y))
	return _pt(r - inner, y + inner * 0.35, a)


# A lock: a soft tapered leaf of hair lying on the rest. From (a0, y0) under the hat to its tip at (a1, y1), `bend` its bow
# sideways (radians), w its half width and th its thickness (metres), `lie` its height over what it lies on, `shingle` how
# much its one edge rides over the lock beside it, `closed` with an underside (where its tip hangs free), `fringe` lying
# on her forehead, cut nearly level.
static func _lock(b, id: float, l: Array, side := 1.0, closed := false, fringe := false) -> void:
	b.group()
	var a0: float = side * float(l[0])
	var a1: float = side * float(l[2])
	var bend: float = side * float(l[4])
	var y0: float = l[1]
	var y1: float = l[3]
	var w: float = l[5]
	var th: float = l[6]
	var lie: float = l[7]
	var shingle: float = side * float(l[8])
	var rows := []
	var uvs := []
	var mids := []
	var n := 6
	var round_at := 0.5 if fringe else 0.4
	var lean := 0.35 if fringe else 1.0
	for t: float in ([0.0, 0.18, 0.36, 0.52, 0.66, 0.78, 0.88, 0.95, 0.988, 1.0] if not closed else
			[0.0, 0.13, 0.25, 0.36, 0.46, 0.56, 0.66, 0.76, 0.86, 0.94, 0.985, 1.0]):
		var a := lerpf(a0, a1, t) + bend * sin(PI * t)
		var y := lerpf(y0, y1, t)
		# (even in width to `round_at` of its length, then a round taper)
		var u := clampf((t - round_at) / (1.0 - round_at), 0.0, 1.0)
		var taper := sqrt(maxf(1.0 - pow(u, 2.6), 0.0))
		var wide := w * maxf(taper, 0.03)
		var thick := th * maxf(sqrt(taper), 0.05)
		var row := []
		var uvr := []
		# (its place across: square to its own path, or as far toward level as `lean` says)
		var dy := (y1 - y0)
		var dx := (a1 - a0 + bend * PI * cos(PI * t)) * 0.12 * lean
		var ln := sqrt(dx * dx + dy * dy)
		for j in (n * 2 + 1 if closed else n + 1):
			var ph := PI * j / n
			var x := cos(ph) * wide
			var yy := y - x * dx / ln
			var aa := a - x * dy / ln / 0.12
			var up := sin(ph)
			var under := _fall(yy, aa)
			if fringe:   # (its end lies on her forehead)
				under = lerpf(under, _skin_rad(yy, aa) + 0.0015, smoothstep(0.35, 0.95, t))
			var r := under + lie + shingle * cos(ph)
			r += pow(up, 0.8) * thick if up > 0.0 else up * thick * 0.5
			# (its edges pressed down on to what is under them, all of it at the root and the tip)
			r -= 0.004 * pow(absf(cos(ph)), 3.0) + 0.0015 * smoothstep(0.8, 1.0, t)
			row.append(_pt(r, yy, aa))
			uvr.append(Vector2(id + 0.5 + 0.46 * cos(ph), t))
		rows.append(row)
		uvs.append(uvr)
		mids.append(_pt(_skin_rad(y, a) - 0.012 if fringe else _fall(y, a) - 0.004, y, a))
	b.grid(rows, func(p: Vector3) -> Vector3:
		var best := 1e9
		var c := Vector3.ZERO
		for m: Vector3 in mids:
			var dd := m.distance_squared_to(p)
			if dd < best:
				best = dd
				c = m
		return p - c, false, uvs)


# [root angle and height, tip angle and height, bow, half width, thickness, how high it lies, its shingle]
# The fringe: five broad locks from one line under the brim, all swept to her right, each lapping over the next, their
# round ends just above her brows.
const FRINGE := [[0.66, 0.072, 0.5, 0.0390, 0.02, 0.0235, 0.0055, 0.0030, 0.0024], [0.35, 0.076, 0.19, 0.0415, 0.025, 0.0245, 0.0055, 0.0030, 0.0024],
		[0.08, 0.077, -0.08, 0.0355, 0.025, 0.0245, 0.0055, 0.0030, 0.0024], [-0.2, 0.076, -0.37, 0.0415, 0.025, 0.0245, 0.0055, 0.0030, 0.0024],
		[-0.46, 0.072, -0.65, 0.029, 0.025, 0.0225, 0.0055, 0.0030, 0.0024]]
# Beside her face and round to her ears (each side)
const SIDES := [[0.8, 0.06, 0.9, -0.112, -0.02, 0.0185, 0.006, 0.0, 0.0055], [1.12, 0.05, 1.17, -0.104, 0.03, 0.023, 0.008, 0.003, 0.0],
		[1.5, 0.03, 1.5, -0.113, 0.03, 0.026, 0.0085, 0.003, 0.0]]
# Six round the back, no two the same length, tucked under to the nape
const BACK := [[1.92, 0.01, 1.96, -0.104, 0.03, 0.032, 0.0105, 0.002, 0.001], [2.36, 0.0, 2.4, -0.114, 0.03, 0.034, 0.011, 0.0028, 0.001],
		[2.84, 0.0, 2.83, -0.105, 0.03, 0.035, 0.011, 0.002, 0.001], [3.32, 0.0, 3.33, -0.116, 0.03, 0.035, 0.011, 0.0028, 0.001],
		[3.8, 0.0, 3.79, -0.107, 0.03, 0.034, 0.011, 0.002, 0.001], [4.27, 0.01, 4.24, -0.113, 0.03, 0.033, 0.0105, 0.0028, 0.001]]


static func _bob_mesh() -> ArrayMesh:
	if _cache.has("bob"):
		return _cache["bob"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(0.3, 0, 0, 1), P_HAIR)
	var cols := 72
	var rows := []
	var uvs := []
	for e: Array in [[0.0, 0.0], [0.3, 0.0], [0.55, 0.0], [0.75, 0.0], [0.88, 0.0], [1.0, 0.0025], [0.95, 0.009]]:
		var row := []
		var uvr := []
		for j in cols + 1:
			# (closer columns round her face)
			var s := lerpf(-1.0, 1.0, float(j) / cols)
			var a := PI * signf(s) * lerpf(absf(s), s * s, 0.25)
			row.append(_bob_pt(a, e[0], e[1]))
			uvr.append(Vector2(a * BOB_COLS / TAU, e[0]))
		rows.append(row)
		uvs.append(uvr)
	# (out from the head; the last rows are the turned-in ends' inner side)
	b.grid(rows.slice(0, 6), func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - DC.z), false, uvs.slice(0, 6))
	b.grid(rows.slice(5, 7), func(p: Vector3) -> Vector3: return Vector3(-p.x, 0.0, DC.z - p.z), false, uvs.slice(5, 7))
	var id := 40.0
	b.paint(Color(0.7, 0, 0, 1), P_HAIR)
	for l: Array in FRINGE:
		_lock(b, id, l, 1.0, false, true)
		id += 1.0
	for side: float in [1.0, -1.0]:
		for k in SIDES.size():
			# (the two sides never quite alike)
			var l: Array = SIDES[k].duplicate()
			var o := K.hash1(id * 3.7) - 0.5
			l[2] = float(l[2]) + (0.05 * o if k > 0 else 0.0)
			l[3] = float(l[3]) + 0.012 * o
			_lock(b, id, l, side, k < 2)
			id += 1.0
	for l: Array in BACK:
		_lock(b, id, l)
		id += 1.0
	_grow(b, 0)
	_cache["bob"] = _renormal(b.commit())
	return _cache["bob"]


# ---------------- the beanie ----------------

# The cuff's lower edge at `a` (from DC).
static func hat_edge(a: float) -> float:
	return lerpf(HAT_BACK, HAT_FRONT, 0.5 + 0.5 * cos(a))


static func _rib(a: float) -> float:
	return 0.5 + 0.5 * cos(a * RIBS)


# The dome at (a, t): t 0 its foot (inside the cuff) .. 1 the gathered top. It stands off the hair, fuller and a little
# slouched at the top and back, drawn in to a small gather.
static func _dome_pt(a: float, t: float) -> Vector3:
	var y0 := hat_edge(a) + CUFF_H - 0.02
	var foot := _pt(_rad(y0, a) + 0.026, y0, a) - DC
	var e0 := atan2(foot.y, Vector2(foot.x, foot.z).length())
	var e := lerpf(e0, PI * 0.5, t)
	var d := Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e))
	var p := _cap_r(d)
	# (thick wool standing well off her hair, fullest over the cuff, its crown leaning back in a soft slouch)
	var lift := lerpf(0.026, 0.037, smoothstep(0.0, 0.22, t)) + 0.012 * smoothstep(0.25, 0.85, t) + 0.016 * smoothstep(0.3, -0.7, d.z) * smoothstep(0.0, 0.5, t)
	# (soft slumps in the wool, and the ribs pulled together at the top)
	lift += 0.005 * sin(a * 3.0 + 0.7) * sin(PI * t) + 0.003 * sin(a * 5.0 + 2.0) * smoothstep(0.35, 0.8, t)
	lift -= 0.012 * smoothstep(0.9, 1.0, t) + 0.006 * exp(-pow((t - 0.62) / 0.09, 2.0)) * smoothstep(0.2, -0.8, cos(a - 0.3))
	lift += 0.0035 * (_rib(a) - 0.5) * smoothstep(0.05, 0.3, t) * smoothstep(1.0, 0.93, t)
	return DC + p + d * lift + Vector3(0.006, 0.0, -0.022) * smoothstep(0.3, 1.0, t)


static func _hat_mesh() -> ArrayMesh:
	if _cache.has("hat"):
		return _cache["hat"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var n := 68
	b.paint(Color(1, 1, 1, 1), P_DOME)
	var rows := []
	var uvs := []
	for t: float in [0.0, 0.1, 0.22, 0.34, 0.46, 0.58, 0.69, 0.79, 0.88, 0.94, 0.975, 0.99, 1.0]:
		var row := []
		var uvr := []
		for j in n + 1:
			var a := TAU * j / n
			row.append(_dome_pt(TAU * (j % n) / n, t))
			uvr.append(Vector2(float(j) / n * RIBS, t * 19.0))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, false, uvs)
	# the cuff: folded wool, thick and rolled at both edges, its ribs standing out (three columns a rib)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_CUFF)
	rows = []
	uvs = []
	n = RIBS * 3
	for e: Array in [[0.014, 0.003, 0.0], [-0.001, 0.007, 0.0], [-0.0065, 0.0165, 0.3], [-0.003, 0.029, 0.7], [0.01, 0.0385, 1.0], [0.028, 0.042, 1.0],
			[0.046, 0.0405, 1.0], [0.059, 0.034, 0.7], [CUFF_H + 0.0015, 0.0265, 0.3], [CUFF_H - 0.008, 0.021, 0.0]]:
		var row := []
		var uvr := []
		for j in n + 1:
			var a := TAU * (j % n) / n
			var y := hat_edge(a) + float(e[0]) + 0.0015 * sin(a * 4.0 + 1.0)
			row.append(_pt(_rad(maxf(y, hat_edge(a)), a) + float(e[1]) + (_rib(a) - 0.6) * 0.0058 * float(e[2]), y, a))
			uvr.append(Vector2(float(j) / n * RIBS, (float(e[0]) + 0.004) / 0.0092))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3:
		var a := atan2(p.x, p.z - DC.z)
		var y := hat_edge(a) + CUFF_H * 0.5
		return p - _pt(_rad(y, a) + 0.022, y, a), false, uvs)
	_grow(b, 0)
	_cache["hat"] = TH.drop_flat(_renormal(b.commit()))
	return _cache["hat"]


# ---------------- the material ----------------

static func material(two_sided: bool, palette := {}, no_shadows := false) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		var c := Color(str(palette.get(k, PALETTE[k])))
		if k in AS_SEEN:
			params[k + "_col"] = Vector3(c.r, c.g, c.b)
		else:
			params[k + "_col"] = c
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "",
			", shadows_disabled" if no_shadows else ""]
	return K.material("snow_angel_head" + ("2" if two_sided else "") + ("n" if no_shadows else ""), head + _code(), params)


static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var code := SHADER.replace("$KNIT", KNIT).replace("$DC", _v3(DC)).replace("$EYE", "vec2(%.5f, %.5f)" % [EYE.x, EYE.y]).replace("$WEYE", "%.5f" % EYE_W) \
			.replace("$NOSE_Y", "%.4f" % NOSE_Y).replace("$MOUTH_Y", "%.4f" % MOUTH_Y).replace("$MOUTH_W", "%.4f" % MOUTH_W) \
			.replace("$SMILE", "%.4f" % SMILE).replace("$CHIN_Y", "%.4f" % CHIN_Y) \
			.replace("$PIVOT", _v3(PIVOT)).replace("$GROW", "%.5f" % GROW)
	_cache["code"] = code
	return code


# Knitting (GLSL). s in stitches (x round, y along; one stitch 1 x 1): sa_stitch the height (0..1) of plain stitches (a V
# each, its two legs rising outward), sa_ribs of a rib (one raised rib of two stitches' width per unit x, a valley
# between). sa_far: 1 close, 0 where the stitches would shimmer. sa_bump: the normal turned by a height's change across
# the pixel (hx, hy in metres).
const KNIT := """
float sa_stitch(vec2 s) {
	float ax = abs(fract(s.x) - 0.5);
	float fy = fract(s.y - ax * 0.95) - 0.5;
	float leg = max(1.0 - pow(abs(ax - 0.25) / 0.27, 2.0), 0.0);
	float st = max(1.0 - pow(abs(fy) / 0.54, 2.0), 0.0);
	return sqrt(leg) * (0.45 + 0.55 * st);
}
float sa_ribs(vec2 s) {
	float r = 0.5 + 0.5 * cos(s.x * 6.2832);
	float ax = abs(fract(s.x + 0.5) - 0.5);
	float fy = fract(s.y - ax * 1.3) - 0.5;
	float st = max(1.0 - pow(abs(fy) / 0.54, 2.0), 0.0);
	return smoothstep(0.0, 0.75, r) * (0.66 + 0.34 * st);
}
float sa_far(vec2 s) { vec2 w = fwidth(s); return 1.0 - smoothstep(0.3, 0.75, max(w.x, w.y)); }
vec3 sa_bump(vec3 n, vec3 pos, float hx, float hy) {
	vec3 px = dFdx(pos);
	vec3 py = dFdy(pos);
	vec3 r1 = cross(py, n);
	vec3 r2 = cross(n, px);
	float det = dot(px, r1);
	if (abs(det) < 1e-14) { return n; }
	vec3 g = sign(det) * (hx * r1 + hy * r2);
	return normalize(abs(det) * n - g);
}
"""


const SHADER := """
uniform vec3 skin_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 eyes_light_col; uniform vec3 brows_col; uniform vec3 lashes_col;
uniform vec3 lids_col; uniform vec3 lips_col; uniform vec3 lips_dark_col; uniform vec3 blush_col;
uniform vec3 wool_col; uniform vec3 wool_shade_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

const vec3 DC = $DC;
const vec2 EYE = $EYE;
const float EYE_W = $WEYE;
const float NOSE_Y = $NOSE_Y;
const float MOUTH_Y = $MOUTH_Y;
const float MOUTH_W = $MOUTH_W;
const float SMILE = $SMILE;
const float CHIN_Y = $CHIN_Y;
const vec3 PIVOT = $PIVOT;
const float GROW = $GROW;

vec3 unit(vec3 v, vec3 fb) { float l2 = dot(v, v); return l2 > 1e-20 ? v * inversesqrt(l2) : fb; }
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }

void vertex() {
	part = CUSTOM0.w;
	// (the long hair and the neck: built where they are, not grown)
	bool model_space = part < 0.5 && COLOR.a < 0.75;
	rp = model_space ? CUSTOM0.xyz : PIVOT + (CUSTOM0.xyz - PIVOT) / GROW;
	vcol = COLOR;
}

float pw(float x, float y) { return pow(abs(x), y); }
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
// (a soft-edged inside: fades over `s` as well as the pixel)
float soft_in(float d, float s) { float fw = max(fwidth(d), 1e-5) + s; return 1.0 - smoothstep(-fw, fw, d); }
float seg_d(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }
$KNIT
float gs(vec2 p, vec2 s) { vec2 q = p / s; return exp(-dot(q, q)); }

vec3 strand_dir(vec3 pos, vec3 n, float v) {
	vec3 dp1 = dFdx(pos);
	vec3 dp2 = dFdy(pos);
	vec3 t = cross(dp2, n) * dFdx(v) + cross(n, dp1) * dFdy(v);
	float l = length(t);
	return l > 1e-14 ? t / l : unit(cross(n, vec3(1.0, 0.0, 0.0)), vec3(0.0, 1.0, 0.0));
}

float kk(vec3 t, vec3 n, vec3 v, vec3 l, float shift, float ex) {
	vec3 ts = unit(t + n * shift, t);
	vec3 h = unit(l + v, n);
	float th = dot(ts, h);
	return pw(sqrt(max(1.0 - th * th, 0.0)), ex) * smoothstep(-0.1, 0.35, dot(n, l));
}

float smile_y(float x) { float m = clamp(x / MOUTH_W, -1.3, 1.3); return MOUTH_Y + SMILE * m * m; }
float bow(float x) { float ax = abs(x); return 0.0012 * exp(-pw((ax - 0.0048) / 0.0036, 2.0)) - 0.0005 * exp(-pw(x / 0.0018, 2.0)); }

// The eye's axis rises toward the outer corner (a gentle lift); t -1 at the inner corner .. 1 at the outer.
float tilt(float t) { return 0.0019 * t + 0.0002; }
// An almond: the upper lid's highest a little inside the middle, both corners tapering to a point.
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) + 0.0166 * pw(k, 0.56) * (1.0 - 0.12 * t); }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) - 0.0118 * pw(k, 0.6) * (1.0 + 0.08 * t); }
// The lid's crease above it (a clear fold), closest to the lash line at the corners.
float crease_y(float t) { float k = max(1.0 - t * t, 0.0); return lid_up(t) + 0.0030 + 0.0024 * pw(k, 0.7) + 0.0006 * t; }

// One eye: q from its middle, x toward the outer corner; side 1 her left (both catch the light alike).
vec4 eye(vec2 q, float side, out float wet, inout vec3 emit) {
	wet = 0.0;
	float W = EYE_W;
	float t = clamp(q.x / W, -1.0, 1.0);
	float up = lid_up(t);
	float lo = lid_lo(t);
	float din = max(max(q.y - up, lo - q.y), abs(q.x) - W);
	vec3 col = vec3(0.0);
	float cov = 0.0;
	if (din < 0.004) {
		// the white: warm, shaded toward the corners and under the upper lid; a deep rosy inner corner
		vec3 white = vec3(0.9, 0.87, 0.83) * (1.0 - 0.22 * smoothstep(0.3, 1.0, abs(t)));
		white = mix(white, vec3(0.88, 0.6, 0.58), (1.0 - smoothstep(0.0, 0.0035, abs(q.x + W * 0.93) + abs(q.y - tilt(-1.0)) * 0.6)) * 0.8);
		vec2 ic = vec2(-0.0008, 0.0020);   // (a touch inward: she looks at you)
		vec2 iq = (q - ic) / vec2(0.0207, 0.0203);
		float r = length(iq);
		float ang = at2(iq.y, iq.x);
		// soft green-hazel: deeper under the lid, a gold ring round the pupil fading out through fine streaks to a dark
		// limbal ring
		vec3 iris = mix(eyes_col * 1.08, eyes_ring_col * 1.3, smoothstep(-0.1, 1.0, iq.y) * 0.6);
		float streak = 0.5 + 0.5 * sin(ang * 33.0 + sin(ang * 5.0) * 2.0);
		float streak2 = n3(vec3(ang * 9.0, r * 6.0, 2.0));
		iris *= 0.8 + 0.26 * streak * smoothstep(0.32, 0.8, r) + 0.12 * streak2;
		float ring = (1.0 - smoothstep(0.42, 0.72, r)) * smoothstep(0.35, 0.45, r);
		iris = mix(iris, eyes_light_col, ring * 0.45 + 0.6 * smoothstep(0.1, -0.75, iq.y) * smoothstep(0.98, 0.7, r));
		iris = mix(iris, eyes_ring_col * 0.6, smoothstep(0.8, 0.98, r));
		iris = mix(iris, vec3(0.015, 0.01, 0.008), 1.0 - smoothstep(0.35, 0.41, r));
		float in_iris = inside(r - 1.0);
		col = mix(white, iris, in_iris);
		// the upper lid's soft, warm shadow over the eye
		col *= mix(vec3(1.0), vec3(0.72, 0.6, 0.56), smoothstep(-0.0038, 0.0, q.y - up));
		// catchlights: a round one up toward the light, a small soft one low
		vec2 g1 = ic + vec2(-0.0056 * side, 0.0058);
		vec2 g2 = ic + vec2(0.0062 * side, -0.0068);
		float glint = inside(length(q - g1) - 0.0043);
		glint = max(glint, inside(length(q - g2) - 0.0021) * 0.8);
		col = mix(col, vec3(1.0), glint * in_iris);
		cov = inside(din);
		// (wet and glossy: the eye itself, not the lashes or the shade under the lid, which mirrored the sky)
		wet = cov * (1.0 - 0.85 * smoothstep(-0.0045, 0.0, q.y - up));
	}
	// the upper lash line: fuller toward the outer corner, sweeping on a little past it and up (no hard liner)
	float lw = mix(0.0021, 0.0043, smoothstep(-0.6, 1.0, t));
	float lash = band(q.y - up - lw * 0.42, lw * 0.58) * (1.0 - smoothstep(W * 0.98, W * 1.03, abs(q.x)));
	{
		vec2 a = vec2(W * 0.82, lid_up(0.82) + 0.0012);
		vec2 b = vec2(W + 0.0042, tilt(1.0) + 0.0030);
		float hk = clamp(dot(q - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		lash = max(lash, soft_in(seg_d(q, a, b) - mix(0.0013, 0.0002, hk), 0.0002));
	}
	// lashes: fine strokes curling up and out, longest at the outer corner
	for (int k = 0; k < 7; k++) {
		float tk = -0.1 + 0.17 * float(k);
		vec2 a = vec2(tk * W, lid_up(tk) + 0.0014);
		vec2 dir = normalize(vec2(0.35 + 0.75 * max(tk, 0.0), 1.0));
		float len = 0.0022 + 0.0018 * smoothstep(-0.1, 0.95, tk);
		vec2 b = a + dir * len;
		vec2 m = (a + b) * 0.5 + vec2(dir.y, -dir.x) * -0.0004;
		float hk = clamp(dot(q - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		float d = min(seg_d(q, a, m), seg_d(q, m, b));
		lash = max(lash, inside(d - mix(0.00055, 0.0001, hk)) * 0.95);
	}
	// the lower lash line: soft, on the outer two thirds, a few short lashes at the corner
	float low_line = band(q.y - lo + 0.0004, 0.00045) * smoothstep(-0.5, 0.4, t) * (1.0 - smoothstep(W * 0.95, W * 1.02, abs(q.x))) * 0.6;
	for (int k = 0; k < 3; k++) {
		float tk = 0.5 + 0.18 * float(k);
		vec2 a = vec2(tk * W, lid_lo(tk) - 0.0004);
		vec2 b = a + vec2(0.0008, -0.0012);
		low_line = max(low_line, inside(seg_d(q, a, b) - 0.00028) * 0.6);
	}
	col = mix(col, lashes_col, lash);
	cov = max(cov, lash);
	wet *= 1.0 - lash;
	col = mix(col, lashes_col * 1.5 + 0.06, low_line * (1.0 - cov));
	cov = max(cov, low_line);
	return vec4(col, cov);
}

vec3 face(vec3 base, vec3 p, inout float rough, inout float spec, inout vec3 emit) {
	vec2 f = p.xy - DC.xy;
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec3 c = base;
	// soft contour: the sides of the face, under the cheekbones, the temples, along the jaw
	c *= 1.0 - 0.02 * smoothstep(0.068, 0.104, ax) * smoothstep(0.02, -0.08, f.y) * smoothstep(0.02, 0.06, p.z - DC.z);
	c *= 1.0 - 0.05 * smoothstep(0.075, 0.1, ax) * smoothstep(0.02, 0.06, f.y);
	c *= 1.0 - 0.0 * gs(vec2(ax - 0.072, f.y + 0.03), vec2(0.02, 0.014));
	// light: the forehead, the bridge of the nose, high on the cheekbones, the bow of the lip, the chin
	c = mix(c, c * 1.07 + vec3(0.03, 0.022, 0.015), gs(vec2(f.x, f.y - 0.058), vec2(0.03, 0.022)) * 0.4);
	c = mix(c, c * 1.08 + vec3(0.03, 0.025, 0.02), gs(vec2(f.x, f.y + 0.006), vec2(0.0034, 0.022)) * 0.45);
	c = mix(c, c * 1.07 + vec3(0.03, 0.022, 0.016), gs(vec2(f.x, f.y - NOSE_Y), vec2(0.0035, 0.003)) * 0.4);
	c = mix(c, c * 1.08 + vec3(0.035, 0.026, 0.018), gs(vec2(ax - 0.064, f.y + 0.004), vec2(0.014, 0.005)) * 0.35);
	c = mix(c, c * 1.05 + vec3(0.025), gs(vec2(f.x, f.y - CHIN_Y + 0.003), vec2(0.012, 0.008)) * 0.35);
	// pink with the cold: round, soft-edged patches on her cheeks, the nose's tip, a breath of it on the chin
	float bl = gs(vec2(ax - 0.0555, f.y + 0.0265), vec2(0.0142, 0.0118));
	c = mix(c, blush_col, clamp(bl * 0.72, 0.0, 1.0));
	c = mix(c, blush_col, gs(vec2(f.x, f.y - NOSE_Y - 0.001), vec2(0.0078, 0.0066)) * 0.5);
	c = mix(c, c * 1.05 + vec3(0.04, 0.035, 0.035), gs(vec2(f.x + 0.0015, f.y - NOSE_Y - 0.002), vec2(0.0028, 0.0024)) * 0.6);
	// the nose: the sides of the bridge softly shaded, a shade under the tip, the nostrils barely there
	c *= 1.0 - 0.06 * gs(vec2(ax - 0.0078, f.y + 0.004), vec2(0.0035, 0.02)) * smoothstep(NOSE_Y - 0.002, NOSE_Y + 0.01, f.y);
	c *= 1.0 - 0.1 * gs(vec2(f.x, f.y - NOSE_Y + 0.0092), vec2(0.0075, 0.0022));
	c = mix(c, c * vec3(0.66, 0.52, 0.48), soft_in(length((vec2(ax, f.y) - vec2(0.0058, NOSE_Y - 0.0064)) / vec2(0.0022, 0.0010)) - 1.0, 0.25) * 0.32);
	c *= 1.0 - 0.07 * gs(vec2(ax - 0.0118, f.y - NOSE_Y + 0.0026), vec2(0.0018, 0.0036));
	// the eyes' surroundings: a warm bronze wash on the lids, deepest at the outer corner and in the crease; light
	// under the brow; a soft shade under the eye
	vec2 q = vec2(ax - EYE.x, f.y - EYE.y);
	float lt = clamp(q.x / EYE_W, -1.0, 1.0);
	float cy = crease_y(lt);
	float on_lid = smoothstep(0.0, 0.0006, q.y - lid_up(lt)) * (1.0 - smoothstep(cy - 0.0004, cy + 0.0018, q.y)) * (1.0 - smoothstep(1.02, 1.25, abs(q.x / EYE_W - 0.05)));
	c = mix(c, lids_col * 1.08, on_lid * mix(0.18, 0.38, smoothstep(-0.6, 1.0, lt)));
	float crease = band(q.y - cy, 0.0006) * (1.0 - smoothstep(0.55, 1.05, abs(lt - 0.05))) * (1.0 - smoothstep(0.95, 1.05, abs(q.x / EYE_W)));
	c = mix(c, lids_col * 0.72, crease * 0.3);
	float smoke = gs(vec2(q.x - EYE_W * 0.95, q.y - 0.003), vec2(0.008, 0.0055));
	c = mix(c, lids_col * 0.85, smoke * 0.15);
	c = mix(c, c * 1.07 + vec3(0.03, 0.025, 0.02), gs(vec2(q.x - 0.004, q.y - 0.0185), vec2(0.016, 0.0045)) * 0.45);
	c *= 1.0 - 0.07 * gs(vec2(q.x + 0.002, q.y - lid_lo(lt) + 0.005), vec2(0.016, 0.003));
	// brows: thin, a soft blue-grey between her hair and her lashes, gently arched (the highest a little past the middle), a soft feathered start, thinning
	// to a fine tail; drawn as fine hairs, no hard outline
	vec2 bq = vec2(ax - EYE.x + 0.0004, f.y - EYE.y - 0.0303);
	float bt = bq.x / 0.0222;
	float arch = 0.0072 * exp(-pw((bt - 0.12) / 0.78, 2.0)) - 0.0024 * smoothstep(0.55, 1.1, bt) - 0.0010 * bt;   // (the inner ends lifted: a sweet, open look)
	float by = bq.y - arch;
	float bw = mix(0.0027, 0.0012, smoothstep(-0.2, 1.05, bt)) * (0.72 + 0.28 * smoothstep(-1.08, -0.6, bt));
	float ang = mix(1.25, -0.15, smoothstep(-0.95, -0.25, bt));
	vec2 hd2 = vec2(cos(ang), sin(ang));
	float across = dot(vec2(bq.x, by), vec2(-hd2.y, hd2.x));
	float alongb = dot(vec2(bq.x, by), hd2);
	float hs = across * 5600.0 + 2.2 * n3(vec3(alongb * 900.0, across * 300.0, 4.0));
	float hairs = smoothstep(0.15, 0.85, 0.5 + 0.5 * sin(hs)) * (0.55 + 0.45 * n3(vec3(alongb * 1500.0, floor(hs / 6.2832), 7.0)));
	float far_b = smoothstep(0.35, 1.2, fwidth(hs));
	hairs = mix(hairs, 0.5, far_b);
	float edge = abs(by) / bw + 0.32 * (hairs - 0.5) * (1.0 - far_b);
	float brow = (1.0 - smoothstep(0.62, 1.08, edge)) * smoothstep(-1.1, -0.72, bt + 0.15 * (hairs - 0.5)) * (1.0 - smoothstep(0.84, 1.06, bt));
	brow *= 0.86 + 0.14 * hairs;
	brow *= mix(0.75, 1.0, smoothstep(-0.95, -0.5, bt)) * mix(1.0, 0.85, smoothstep(0.7, 1.0, bt));
	c = mix(c, brows_col * mix(1.08, 0.95, hairs), clamp(brow, 0.0, 1.0) * 0.92);
	float wet;
	vec4 e = eye(q, side, wet, emit);
	c = mix(c, e.rgb, e.a);
	rough = mix(rough, 0.16, wet);
	spec = mix(spec, 0.5, wet);
	// the lips: full, closed in a gentle smile; a defined bow over a fuller lower lip; rosy, the upper a shade
	// deeper, a soft sheen on the lower; a fine light edge along the bow
	float mx = f.x / MOUTH_W;
	float my = smile_y(f.x);
	float k = max(1.0 - mx * mx, 0.0);
	float top = my + 0.0008 + 0.0038 * pw(k, 0.42) + bow(f.x);
	float bot = my - 0.0084 * pw(k, 0.55);
	float upper = soft_in(f.y - top, 0.00025) * step(my, f.y) * smoothstep(1.06, 0.9, abs(mx));
	float lower = soft_in(bot - f.y, 0.0003) * step(f.y, my) * smoothstep(1.0, 0.82, abs(mx));
	c = mix(c, c * 1.06 + vec3(0.035, 0.03, 0.025), band(f.y - top - 0.0005, 0.00045) * smoothstep(0.85, 0.2, abs(mx)) * 0.5);
	vec3 lu = mix(lips_col * 0.88, lips_dark_col, smoothstep(my + 0.0018, my, f.y) * 0.45);
	vec3 ll = mix(lips_col * 1.02, lips_dark_col, smoothstep(my - 0.0018, my, f.y) * 0.4);
	ll = mix(ll, lips_col * 0.82, smoothstep(bot + 0.0016, bot, f.y) * 0.4);
	c = mix(c, lu, upper * 0.85);
	c = mix(c, ll, lower * 0.82);
	// (the sheen on the lower lip)
	c = mix(c, vec3(1.0, 0.9, 0.88), gs(vec2(f.x + 0.003, f.y - my + 0.0036), vec2(0.0055, 0.0013)) * 0.32 * lower);
	c = mix(c, lips_dark_col * 0.85, band(f.y - my, 0.00038 + 0.0002 * smoothstep(0.6, 1.0, abs(mx))) * step(abs(mx), 1.04) * 0.85);
	vec2 cq = vec2(ax - MOUTH_W, f.y - smile_y(MOUTH_W));
	c = mix(c, lips_dark_col, inside(length(cq / vec2(1.0, 1.5)) - 0.0010) * 0.55);
	c *= 1.0 - 0.06 * gs(vec2(ax - MOUTH_W - 0.0028, f.y - smile_y(MOUTH_W) - 0.0012), vec2(0.0022, 0.003));
	// (the soft fold under the lower lip, shaded)
	c *= 1.0 - 0.06 * gs(vec2(f.x, f.y - my + 0.0128), vec2(0.011, 0.0022));
	if (lower > 0.4) { rough = 0.3; spec = 0.55; }
	if (upper > 0.4) { rough = 0.38; spec = 0.48; }
	return c;
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.48;
	float spec = 0.4;
	vec3 back = vec3(0.0);
	vec3 emit = vec3(0.0);
	float rim = 0.2;
	vec3 nv = unit(NORMAL, vec3(0.0, 0.0, 1.0));
	NORMAL = nv;
	vec3 q = rp - DC;
	float ndv = clamp(dot(nv, unit(VIEW, vec3(0.0, 0.0, 1.0))), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.0);
	if (part < 0.5) {
		// her skin: warm pale, as her body draws it (glass_saint.gd), a soft warm fill on the side away from the sun
		// (the face's fill all the way down the neck: her body's skin eases to this same fill up her chest and neck, so
		// face, neck and chest share one shade tone; Dec 9)
		float nk = 1.0 - smoothstep(1.952, 1.995, rp.y);
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		back = vec3(0.63, 0.55, 0.5);
		if (vcol.a > 0.4 && vcol.a < 0.6) {
			// (the neck takes no shadows. Its skin is the face's own tone all the way down to the chest (Ted, Dec 9: the
			// jaw's shade painted here before, (0.86, 0.74, 0.7) deep, read as a darker, more orange band than both the face
			// and the chest, ending in a line where the body's skin takes over): only a soft, light, neutral shade just
			// under the jaw, from model y ~1.96 up (the body's skin takes over at ~1.93 .. 1.95))
			float my = PIVOT.y + (rp.y - PIVOT.y) * GROW;
			float sh = smoothstep(1.962, 1.992, my) * (0.45 + 0.55 * smoothstep(-0.03, 0.03, q.z));
			c *= mix(vec3(1.0), vec3(0.93, 0.9, 0.89), sh);
		}
		if (vcol.a > 0.75 && q.y > -0.175 && q.z > 0.02 && abs(q.x) < 0.135) {
			c = face(c, vec3(DC.xy + UV, rp.z), rough, spec, emit);
		}
		if (q.y < -0.1 && vcol.a > 0.75) {
			c *= 1.0 - 0.14 * smoothstep(-0.215, -0.165, q.y) * smoothstep(-0.115, -0.15, q.y) * smoothstep(-0.02, 0.04, q.z) * (1.0 - nk) * smoothstep(1.95, 1.97, rp.y);
		}
		// (the hat's and the hair's soft shade on her forehead and temples)
		if (vcol.a > 0.75) {
			float hat = mix(-0.03, 0.067, 0.5 + 0.5 * cos(at2(q.x, q.z)));
			c *= 1.0 - 0.2 * smoothstep(hat - 0.022, hat + 0.002, q.y) * smoothstep(0.0, 0.05, q.z);
			c = mix(c, c * vec3(0.8, 0.84, 0.93), smoothstep(0.075, 0.098, abs(q.x)) * 0.6);
		}
		// (a faint cool light at her face's silhouette, off the snow; the neck drawn
		// exactly as her body draws the skin it overlaps)
		c = mix(c, c * vec3(0.98, 1.0, 1.04) + vec3(0.01, 0.015, 0.03), fres * 0.35 * (1.0 - nk));
		rough = mix(rough, 0.55, nk);
		spec = mix(spec, 0.4, nk);
		rim = 0.15 * (1.0 - nk);
	} else if (part < 1.5) {
		// ice-blue hair: fine strands down each clump, deeper blue in the furrows and under the hat, pale frost in the sheen
		float v = UV.y;
		float cl = UV.x + 0.16 * sin(UV.x * 1.05 + v * 2.0);
		float id = floor(UV.x);
		float ridge = sqrt(abs(sin(3.14159 * cl)));
		vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
		vec3 lv = unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
		float s = UV.x * 11.0 + 0.5 * sin(v * 5.0 + id * 2.0);
		float g1 = h3(vec3(floor(s), 2.0, 5.0)) * (0.8 + 0.2 * sin(fract(s) * 3.1416));
		float g2 = h3(vec3(floor(s * 2.3), 7.0, 1.0));
		float strand = mix(mix(g1, g2, 0.35), 0.5, smoothstep(0.3, 0.9, fwidth(s)));
		float tone = 0.92 + 0.14 * h3(vec3(id, 3.0, 1.0));
		vec3 hc = mix(hair_dark_col, hair_col, 0.42 + 0.58 * smoothstep(0.15, 0.9, ridge)) * tone;
		hc *= 0.84 + 0.3 * strand;
		if (vcol.r > 0.5) { hc = mix(hc, hair_light_col, 0.05 + 0.13 * smoothstep(0.45, 1.0, v)); }
		// under the hat's edge, and toward the ends a paler frost
		float hat = mix(-0.03, 0.067, 0.5 + 0.5 * cos(at2(q.x, q.z)));
		hc = mix(hc, hair_dark_col, smoothstep(hat - 0.012, hat + 0.004, q.y) * 0.22);
		hc = mix(hc, hair_light_col, smoothstep(-0.07, -0.13, q.y) * 0.28 * (0.6 + 0.8 * strand));
		vec3 tn = strand_dir(VERTEX, nv, v);
		float shine = (kk(tn, nv, vv, lv, -0.05, 60.0) * 0.7 + kk(tn, nv, vv, lv, 0.09, 18.0) * 0.3) * (0.6 + 0.6 * strand) * ridge;
		if (!FRONT_FACING) { hc = mix(hair_dark_col, hair_col, 0.55); shine = 0.0; }
		hc += (hair_light_col - hc * 0.5) * shine * 0.42;
		c = hc;
		rough = 0.46;
		spec = 0.22;
		back = hair_col * 0.3;
		rim = 0.25;
	} else {
		// the beanie: thick white wool, blue-grey in every valley between the ribs and stitches
		vec2 s = UV;
		float amp;
		float far = sa_far(s);
		float h;
		vec2 sx = s + dFdx(s);
		vec2 sy = s + dFdy(s);
		if (part < 3.5) {
			// (the dome: ribs too, finer; they close up toward the gather)
			h = sa_ribs(s);
			amp = 0.0034;
		} else {
			h = sa_ribs(s);
			amp = 0.0026;
		}
		nv = sa_bump(nv, VERTEX, (sa_ribs(sx) - h) * amp * far, (sa_ribs(sy) - h) * amp * far);
		NORMAL = nv;
		h = mix(0.62, h, far);
		c = mix(wool_shade_col, wool_col, smoothstep(-0.25, 0.7, h));
		c *= 0.96 + 0.07 * n3(rp * 900.0);
		if (part < 3.5) {
			// (tucked into the cuff: its shade; the gather's dark heart)
			c = mix(c, wool_shade_col * 0.92, (1.0 - smoothstep(1.0, 3.2, UV.y)) * 0.75);
			c = mix(c, wool_shade_col * 0.9, smoothstep(17.6, 18.9, UV.y) * 0.6);
		} else {
			c = mix(c, wool_shade_col * 0.95, (1.0 - smoothstep(0.0, 1.1, UV.y)) * 0.6);
		}
		float facing = clamp(dot(nv, unit(VIEW, vec3(0.0, 0.0, 1.0))), 0.0, 1.0);
		c = mix(wool_shade_col, c, 0.55 + 0.45 * pow(facing, 0.6));
		rough = 0.95;
		spec = 0.12;
		back = wool_shade_col * 0.2;
		emit = c * 0.05;
		rim = 0.3;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2)) ;
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""


# ---------------- the triangle trim (Dec 14) ----------------

const NECK_TUCK := 1.925       # (the neck crosses under the body's skin at ~1.93)


# A point of her skin (grown, model space) under the hat or well under the hair at her sides and back.
static func _under_cap(p: Vector3) -> bool:
	var q := PIVOT + (p - PIVOT) / GROW - DC
	var a := atan2(q.x, q.z)
	return q.y > hat_edge(a) + 0.02 or (absf(a) > 1.5 and q.y > -0.05)
