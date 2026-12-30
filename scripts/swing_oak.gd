# The swing oak (a map builder's note, Dec 13: "Add a big oak type tree with at least one branch that would be ideal
# to tie a rope swing from."). A broad, old, spreading oak, shaped (Dec 15) after a real one in Ted's wife's photos: a short, very
# thick trunk on buttress roots, great limbs leaving it at about 4 m and spreading out long and wide (one sweeping out
# low and drooping) under one broad dome wider than it is tall, and one long, thick, nearly level limb reaching out
# along +x, its middle at SWING_Y (3.5 m) at SWING_X (2.8 m) from the trunk, clear of leaves underneath: a rope
# swing's branch. The bare winter look is a fine brush of twigs at every bough's end.
#   swing_oak        the tree (Playground's "Rope swing", look "Branch at 3.5 m", fits under it at SWING_X)
#   swing_oak_rope   the same tree with a rope swing already tied on: two ropes round the limb, a plank seat
#                    swaying gently from the clock (Playground.Sway), looks only (nothing to sit on: Ted's rule that
#                    nothing looks usable unless it works is met by it being a plain swinging seat, not a ride)
# Looks are the leafy trees' eight seasons (Trees.LOOKS: summer ... winter bare), leaves from the same kit as the
# other trees (ClassicProps: dark clumps, leafy shoots rooted inside them), so it sits with them on a map.
# Bark is its own shader: deep oak fissures between long corky plates, lichen, moss on the tops of limbs and up the
# north... well, the +z side of the foot (BARK_SHADER). Collision: the trunk, the swing limb (capsules all along it,
# so you can stand on it), the first stretch of each great limb, and the leafy crown (ClassicProps.crown_collider:
# only where there are leaves, and those over the swing begin well over a swinger's head).
# 12,000 (bare) to about 38,000 triangles (in blossom, with the rope swing; STRUCTURE_TRIANGLES is 40,000). Origin: the foot of the trunk, the swing limb toward +x.
extends RefCounted

const MossGL = preload("res://scripts/moss_glsl.gd")   # (Dec 14: fuzzy moss)
const Flora = preload("res://scripts/flora.gd")
const ClassicProps = preload("res://scripts/classic_props.gd")

const KINDS := {"swing_oak": "Big oak (a branch for a rope swing)", "swing_oak_rope": "Big oak with a rope swing"}
const SIZE := Vector3(13.6, 10.2, 12.4)   # (Dec 15: about what the leafy tree spans; was 11.6 x 9.2 x 10.4)
const SWING_X := 2.8
const SWING_Y := 3.5
const SEAT_Y := 0.55

const BARK_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 bark = vec3(0.4, 0.35, 0.3);       // as seen: the plates
uniform vec3 crack = vec3(0.11, 0.09, 0.08);     // deep in the fissures
uniform vec3 lichen = vec3(0.6, 0.64, 0.5);
uniform vec3 moss = vec3(0.3, 0.42, 0.12);
varying vec3 wn;
varying vec3 wp;
uint hsh(uint x) { x ^= x >> 16u; x *= 0x7feb352du; x ^= x >> 15u; x *= 0x846ca68bu; x ^= x >> 16u; return x; }
float hi(vec2 p) { ivec2 q = ivec2(floor(p)); return float(hsh(uint(q.x + 4096) * 7919u + hsh(uint(q.y + 4096)))) / 4294967295.0; }
// value noise, repeating every `per` in x (round a branch: no seam)
float vn(vec2 p, float per) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, per);
	float x1 = mod(i.x + 1.0, per);
	return mix(mix(hi(vec2(x0, i.y)), hi(vec2(x1, i.y)), f.x), mix(hi(vec2(x0, i.y + 1.0)), hi(vec2(x1, i.y + 1.0)), f.x), f.y);
}
// the bark's height at (round, along): 1 on a plate, 0 deep in a fissure
float bh(vec2 uv, float per) {
	float w = vn(vec2(uv.x * 1.0, uv.y * 1.7), per) * 0.9 + vn(vec2(uv.x * 2.0, uv.y * 4.1) + 7.0, per * 2.0) * 0.3;
	float r = uv.x + w;
	float d = abs(fract(r) - 0.5) * 2.0;             // 0 in a fissure, 1 down a plate's middle
	float plate = smoothstep(0.05, 0.42, d);
	float cell = floor(r);
	float b = fract(uv.y * 2.6 + hi(vec2(mod(cell, per), 3.0)) * 7.0 + vn(vec2(r * 3.0, uv.y * 2.0), per * 3.0) * 0.5);
	float brk = smoothstep(0.0, 0.07, b) * smoothstep(1.0, 0.93, b);
	return plate * mix(0.55, 1.0, brk) * (0.86 + 0.14 * vn(uv * vec2(6.0, 9.0), per * 6.0));
}
""" + MossGL.LIB + """
void vertex() {
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float per = max(UV2.x, 1.0);
	vec2 uv = vec2(UV.x, UV.y * 1.0 / max(UV2.y * 6.28 / per, 0.02));   // (along, in plate widths)
	float h = bh(uv, per);
	float e = 0.02;
	float hx = bh(uv + vec2(e, 0.0), per);
	float hy = bh(uv + vec2(0.0, e), per);
	vec3 col = mix(crack, bark * (0.85 + 0.3 * vn(uv * vec2(0.7, 0.4) + 40.0, per)), smoothstep(0.0, 0.6, h));
	col *= 0.9 + 0.2 * vn(uv * vec2(3.0, 5.0) + 11.0, per * 3.0);
	// lichen in pale blotches on the plates; moss on whatever faces up, and thick round the foot
	float li = smoothstep(0.62, 0.8, vn(uv * vec2(0.9, 0.6) + 23.0, per)) * smoothstep(0.4, 0.8, h);
	col = mix(col, lichen * (0.85 + 0.3 * vn(uv * 9.0, per * 9.0)), li * 0.7);
	float up = smoothstep(0.35, 0.85, wn.y) * smoothstep(0.35, 0.65, vn(uv * vec2(1.3, 0.9) + 51.0, per));
	float foot = 0.7 * smoothstep(0.6, 0.0, wp.y - (MODEL_MATRIX[3].y)) * smoothstep(0.3, 0.7, vn(uv * vec2(1.1, 0.8) + 77.0, per) + 0.2 * h);
	float mo = clamp(max(up, foot) * smoothstep(0.1, 0.5, h + 0.2), 0.0, 1.0);
	vec2 mq = moss_q(wp, wn);   // (Dec 14: fuzzy, moss_glsl.gd; by world place: uv wraps round the limb)
	float mzh;
	vec4 mzf = moss_fuzz(mq, mo, max(fwidth(mq.x), fwidth(mq.y)), moss * 0.62, moss * 1.08, mzh);
	col = mix(col, mzf.rgb, mzf.a);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	NORMAL_MAP = normalize(vec3((h - hx) * 6.0, (h - hy) * 6.0, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0 - mo * 0.6;
	AO = 0.45 + 0.55 * smoothstep(0.0, 0.5, h);
	AO_LIGHT_AFFECT = 0.4;
}
"""

static var _cache := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size(_kind: String) -> Vector3:
	return SIZE


# The tree as a "building" kind (HollowBuildings / Trees route here); look = Trees.LOOKS (0 summer .. 7 winter).
static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, 7)
	var T: GDScript = load("res://scripts/trees.gd")
	var g := _grow()
	var root := Node3D.new()
	root.name = "Tree"
	var bark := MeshInstance3D.new()
	bark.name = "Bark"
	bark.mesh = g["bark"]
	bark.material_override = _bark_mat()
	root.add_child(bark)
	var main: Array = g["crown"]      # leafy clumps over the trunk side
	var reach: Array = g["reach"]     # the swing limb's own, out past the swing
	var thin := look == 3 or look == 7
	if not thin:
		var cl := MeshInstance3D.new()
		cl.name = "Clumps"
		cl.mesh = _clumps(look, main + reach)
		cl.material_override = ClassicProps.clump_mat()
		root.add_child(cl)
	var leaves: Array = T.LEAVES[look]
	if look != 7:
		var spots_main := main
		var spots_reach := reach
		var per := 72
		if look == 3:   # (late autumn: what is left hangs in bunches at the branch ends)
			spots_main = (g["tips"] as Array).map(func(s: Array) -> Array: return [s[0], float(s[1]) * 0.4])
			spots_reach = []
			per = 14
		ClassicProps._foliage(root, "swing_oak_%d" % look, spots_main, spots_main.size() * per, 0.5, leaves, 611 + look * 7, "spray")
		if not spots_reach.is_empty():
			var outer := Node3D.new()
			outer.name = "ReachLeaves"
			root.add_child(outer)
			ClassicProps._foliage(outer, "swing_oak_reach_%d" % look, spots_reach, spots_reach.size() * per, 0.5, leaves, 733 + look * 7, "spray")
		var crown := ClassicProps.crown_collider(root, root)   # (all its leaves: those over the swing begin well over a swinger's head)
		if crown != null:
			root.set_meta("crown_shape", crown)
	if look == 1:
		ClassicProps._foliage(root, "swing_oak_bloom", main + reach, (main.size() + reach.size()) * 24, 0.24, [Color(1.0, 0.86, 0.9), Color(1.0, 0.97, 0.97)], 919, "petal")
	if look in T.AUTUMN:
		T._fallen(root, "swing_oak_%d" % look, 5.0, int(25.0 * (22.0 if look == 3 else 14.0)), 0.17, leaves, "leaf")
	if kind == "swing_oak_rope":
		_rope_swing(root)
	_collide(root, g)
	return root


# ---------------------------------------------------------------- growing

# (Dec 15, Ted's wife's two photos of a real old oak, bare and in leaf: the first tree was a vase of steep limbs.)
# The shape now: a short, very thick trunk leaning a little away from the swing limb; the swing limb low and long on
# one side (as the photo's own low limb); the rest of the great limbs leaving the trunk at about 4 m and spreading
# out wide, long and sinuous, levelling off (one sweeps out low and droops), a leader up the middle; boughs off them
# end on one broad, lumpy dome (CROWN_C, _env: wider than it is tall), each end a leafy clump and a spray of twigs
# (the bare winter look shows the fine twiggy outline of the photo).
const CROWN_C := Vector3(-0.5, 5.5, 0.0)
# The great limbs: control points (a smooth path through them), girth at the foot, how many boughs come off it.
const SCAFFOLD := [
	# up and out over the swing side (high: nothing comes down near the rope)
	[[Vector3(-0.15, 3.9, 0.1), Vector3(0.45, 5.2, 0.3), Vector3(1.15, 6.6, 0.55), Vector3(2.0, 7.7, 0.8), Vector3(3.0, 8.4, 1.0)], 0.36, 4],
	# the leader, up the middle
	[[Vector3(-0.35, 4.1, 0.0), Vector3(-0.5, 5.6, -0.2), Vector3(-0.4, 7.0, -0.3), Vector3(-0.7, 8.4, -0.2), Vector3(-0.9, 9.3, 0.0)], 0.38, 4],
	# the long one the other way: rising, then running out level
	[[Vector3(-0.5, 4.2, 0.1), Vector3(-1.6, 5.0, 0.25), Vector3(-3.0, 5.75, 0.5), Vector3(-4.4, 6.2, 0.6), Vector3(-5.8, 6.3, 0.9)], 0.35, 4],
	# the low sweeping one: out and down, its end turning up again
	[[Vector3(-0.55, 3.7, 0.25), Vector3(-1.8, 4.05, 0.95), Vector3(-3.2, 3.95, 1.75), Vector3(-4.5, 3.6, 2.45), Vector3(-5.5, 3.45, 3.0), Vector3(-6.1, 3.75, 3.3)], 0.31, 4],
	# toward +z and -z, levelling off and drooping a little at the ends
	[[Vector3(-0.2, 4.0, 0.4), Vector3(-0.1, 5.0, 1.6), Vector3(0.25, 5.85, 3.0), Vector3(0.55, 6.25, 4.3), Vector3(0.8, 6.2, 5.2)], 0.3, 4],
	[[Vector3(-0.3, 3.9, -0.4), Vector3(-0.6, 4.75, -1.6), Vector3(-0.9, 5.3, -3.0), Vector3(-1.2, 5.5, -4.25), Vector3(-1.0, 5.3, -5.2)], 0.3, 4],
	# two climbing ones filling the crown's back corners
	[[Vector3(-0.5, 4.3, -0.2), Vector3(-1.3, 5.6, -1.0), Vector3(-2.4, 6.9, -1.9), Vector3(-3.5, 7.7, -2.6)], 0.26, 3],
	[[Vector3(-0.5, 4.3, 0.35), Vector3(-1.4, 5.7, 1.2), Vector3(-2.6, 6.9, 2.0), Vector3(-3.6, 7.5, 2.9)], 0.25, 3],
	[[Vector3(0.0, 4.2, -0.3), Vector3(0.8, 5.4, -1.3), Vector3(1.55, 6.4, -2.6), Vector3(2.1, 6.9, -3.7)], 0.24, 3],
]


# The bark (one mesh) and the leafy clumps: {bark, crown: [[centre, radius]...], reach: [...], tips: [...], bones}.
static func _grow() -> Dictionary:
	if _cache.has("grow"):
		return _cache["grow"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 19369
	var st := {"v": PackedVector3Array(), "n": PackedVector3Array(), "t": PackedFloat32Array(), "uv": PackedVector2Array(), "uv2": PackedVector2Array(), "ix": PackedInt32Array()}
	var crown := []
	var reach := []
	var tips := []
	var bones := []   # [from, to, radius]: what you bump into
	# the trunk: short and massive (about 1.4 m across at chest height), flaring at the foot, leaning a touch away
	# from the swing limb, up to where the great limbs leave it
	var tp := []
	var tr := []
	for k in 15:
		var t := float(k) / 14.0
		tp.append(Vector3(-0.32 * pow(t, 1.6) + 0.04 * sin(t * 4.0), t * 4.5 - 0.2, 0.06 * sin(t * 3.0)))
		tr.append(lerpf(0.72, 0.5, t) + 0.38 * pow(1.0 - t, 6.0))
	_tube(st, tp, tr, 26)
	bones.append([Vector3(0, 0, 0), Vector3(-0.08, 2.2, 0.05), 0.66])
	bones.append([Vector3(-0.08, 2.2, 0.05), Vector3(-0.3, 4.1, 0.03), 0.52])
	# root flares: fat, running out and down into the ground
	for k in 8:
		var a := TAU * k / 8.0 + rng.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var l := rng.randf_range(0.55, 1.0)
		_tube(st, [d * 0.3 + Vector3.UP * 0.85, d * 0.72 + Vector3.UP * 0.32, d * (0.75 + l * 0.6) + Vector3.UP * 0.05, d * (0.8 + l) + Vector3.DOWN * 0.12],
				[0.34, 0.27, 0.15, 0.08], 10)
	# THE swing limb: out along +x, nearly level, its middle at SWING_Y over SWING_X, rising gently to its end
	var sp := []
	var sr := []
	for k in 11:
		var x := -0.1 + 6.2 * float(k) / 10.0
		var y := _limb_y(x)
		sp.append(Vector3(x, y, 0.06 * sin(x * 0.9) + 0.012 * x * x))
		sr.append(_limb_r(x))
	_tube(st, sp, sr, 16)
	for k in 10:
		if (sp[k] as Vector3).x > 0.35:
			bones.append([sp[k], sp[k + 1], maxf(float(sr[k + 1]), 0.09)])
	# off the swing limb, past the swing: boughs climbing up and out into the crown, and its own end turning up
	for e: Array in [[3.7, 1.0], [4.6, -1.0], [5.4, 1.0]]:
		var at: float = e[0]
		var base := Vector3(at, _limb_y(at), 0.06 * sin(at * 0.9) + 0.012 * at * at)
		var d0 := Vector3(0.35, 0.85, float(e[1]) * 0.55).normalized()
		_bough(st, rng, base, d0, _surface(base + d0 * 2.5, rng), _limb_r(at) * 0.62, 1, crown, tips)
	var end: Vector3 = sp[10]
	var up0 := Vector3(0.55, 0.8, 0.15).normalized()
	_bough(st, rng, end - Vector3(0.1, 0, 0), up0, _surface(end + up0 * 2.0, rng), float(sr[10]), 1, crown, tips)
	# the great limbs, each with its boughs reaching out to the crown's surface
	for e: Array in SCAFFOLD:
		var lp := _path(e[0], 12)
		var r0: float = e[1]
		var lr := []
		for i in lp.size():
			lr.append(r0 * lerpf(1.0, 0.2, pow(float(i) / (lp.size() - 1), 0.8)))
		_tube(st, lp, lr, clampi(int(r0 * 48.0), 10, 18))
		bones.append([lp[1], lp[5], r0 * 0.8])   # (the first stretch of a great limb is solid)
		var tip_dir: Vector3 = ((lp[11] as Vector3) - (lp[9] as Vector3)).normalized()
		_end(st, rng, lp[11], tip_dir, crown, tips, 1.25)
		var n: int = e[2]
		for j in n:
			var f := clampf(0.32 + 0.6 * (j + 0.5) / n + rng.randf_range(-0.05, 0.05), 0.25, 0.92)
			var i := int(f * (lp.size() - 1))
			var at: Vector3 = lp[i]
			var t := ((lp[mini(i + 1, lp.size() - 1)] as Vector3) - (lp[maxi(i - 1, 0)] as Vector3)).normalized()
			var side := t.cross(Vector3.UP)
			side = (side.normalized() if side.length() > 0.1 else Vector3.BACK) * (1.0 if j % 2 == 0 else -1.0)
			var d0 := (t * 0.55 + side + Vector3.UP * rng.randf_range(0.2, 0.55)).normalized()
			_bough(st, rng, at, d0, _surface(at + d0 * 3.0, rng), float(lr[i]) * 0.5, 1 if j % 2 == 0 else 0, crown, tips)
	# fill the gaps between the boughs' clumps a little inside the surface, so it reads as one crown, not a bunch of balls
	for k in 90:
		var y := 1.0 - 1.45 * (k + 0.5) / 90.0
		var ring := sqrt(maxf(0.0, 1.0 - y * y))
		var a := k * 2.39996
		var d := Vector3(cos(a) * ring, y, sin(a) * ring)
		var c := _surface(CROWN_C + d, rng) * 1.0
		c = CROWN_C + (c - CROWN_C) * 0.84
		var near := 99.0
		for cs: Array in crown:
			near = minf(near, (cs[0] as Vector3).distance_to(c))
		if near > 1.75:
			crown.append([c, rng.randf_range(1.15, 1.35)])
	# (a clump far out on the +x side belongs to the swing limb's reach)
	var keep := []
	for s: Array in crown:
		if (s[0] as Vector3).x > 1.6:
			reach.append(s)
		else:
			keep.append(s)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = st["v"]
	arr[Mesh.ARRAY_NORMAL] = st["n"]
	arr[Mesh.ARRAY_TANGENT] = st["t"]
	arr[Mesh.ARRAY_TEX_UV] = st["uv"]
	arr[Mesh.ARRAY_TEX_UV2] = st["uv2"]
	arr[Mesh.ARRAY_INDEX] = st["ix"]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var out := {"bark": m, "crown": keep, "reach": reach, "tips": tips, "bones": bones}
	_cache["grow"] = out
	return out


# The swing limb's height and girth along x (m).
static func _limb_y(x: float) -> float:
	return 2.77 + 0.45 * (1.0 - exp(-x * 1.25)) + 0.06 * x + 0.016 * x * x
static func _limb_r(x: float) -> float:
	return lerpf(0.33, 0.085, clampf(x / 6.1, 0.0, 1.0)) + 0.08 * exp(-x * 2.5)


# A smooth path through the points `cps` (Catmull-Rom), `n` points along it.
static func _path(cps: Array, n: int) -> Array:
	var out := []
	var m := cps.size() - 1
	for i in n:
		var u := float(i) / (n - 1) * m
		var s := mini(int(u), m - 1)
		var f := u - s
		var p0: Vector3 = cps[maxi(s - 1, 0)]
		var p1: Vector3 = cps[s]
		var p2: Vector3 = cps[s + 1]
		var p3: Vector3 = cps[mini(s + 2, m)]
		out.append(0.5 * ((2.0 * p1) + (p2 - p0) * f + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * f * f + (3.0 * p1 - p0 - 3.0 * p2 + p3) * f * f * f))
	return out


# How far the crown's leafy surface is from CROWN_C in direction d: a broad dome, wider than tall, in soft lobes.
static func _env(d: Vector3) -> float:
	d = d.normalized()
	var ay := 4.1 if d.y > 0.0 else 2.7
	var e := sqrt(pow(d.x / 6.3, 2.0) + pow(d.y / ay, 2.0) + pow(d.z / 5.8, 2.0))
	var ph := atan2(d.z, d.x)
	return (1.0 + 0.07 * sin(ph * 3.0 + 0.7) + 0.05 * sin(ph * 5.0 + 2.1) + 0.06 * d.y * sin(ph * 2.0 - 0.4)) / e


# The point on the crown's surface toward `q` (seen from CROWN_C), a little inside it; kept high over the swing.
static func _surface(q: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var d := (q - CROWN_C).normalized()
	var p := CROWN_C + d * _env(d) * rng.randf_range(0.86, 0.97)
	if p.x > 0.9 and p.x < 4.8 and absf(p.z) < 2.6 and p.y < 5.6:   # (clear under the canopy by the rope)
		p.y = 5.6 + (5.6 - p.y) * 0.25
	return p


# A bough from `p`, leaving along `d0` and bending round to `to` (on the crown's surface), `r` thick at its foot;
# `kids` boughs of its own off it; every end gets a leafy clump and a spray of twigs.
static func _bough(st: Dictionary, rng: RandomNumberGenerator, p: Vector3, d0: Vector3, to: Vector3, r: float, kids: int, into: Array, tips: Array) -> void:
	var L := p.distance_to(to)
	if L < 0.8:
		_end(st, rng, to, (to - CROWN_C).normalized(), into, tips, 1.0)
		return
	# (wandering: real boughs kink where an old shoot took over)
	var j1 := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 1), rng.randf_range(-1, 1)) * L * 0.08
	var j2 := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.8, 0.6), rng.randf_range(-1, 1)) * L * 0.06
	var cps := [p, p + d0 * L * 0.28, p.lerp(to, 0.45) + d0 * L * 0.12 + j1, p.lerp(to, 0.75) + j2, to]
	var pts := _path(cps, clampi(int(L / 0.45) + 3, 5, 10))
	var rad := []
	for i in pts.size():
		rad.append(maxf(r * lerpf(1.0, 0.22, float(i) / (pts.size() - 1)), 0.02))
	_tube(st, pts, rad, clampi(int(r * 55.0), 5, 12))
	# thin shoots off its sides (the bare tree's fine tracery)
	for k in 2:
		var i := clampi(int(rng.randf_range(0.35, 0.85) * (pts.size() - 1)), 1, pts.size() - 2)
		var t := ((pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)).normalized()
		var sd := t.cross(Vector3.UP)
		sd = (sd.normalized() if sd.length() > 0.1 else Vector3.RIGHT) * (1.0 if k == 0 else -1.0)
		var d := (t + sd * rng.randf_range(0.5, 0.9) + Vector3.UP * rng.randf_range(-0.1, 0.35)).normalized()
		var l := rng.randf_range(0.7, 1.4)
		var b: Vector3 = pts[i]
		_tube(st, [b, b + d * l * 0.5 + sd * l * 0.06, b + d * l + Vector3.DOWN * l * l * 0.1], [maxf(float(rad[i]) * 0.5, 0.02), 0.012, 0.005], 3)
	var tip_dir := ((pts[pts.size() - 1] as Vector3) - (pts[pts.size() - 2] as Vector3)).normalized()
	_end(st, rng, to, tip_dir, into, tips, 1.0)
	for k in kids:
		var f := rng.randf_range(0.4, 0.7) if kids == 1 else lerpf(0.35, 0.7, float(k) / (kids - 1))
		var i := clampi(int(f * (pts.size() - 1)), 1, pts.size() - 2)
		var at: Vector3 = pts[i]
		var t := ((pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)).normalized()
		var side := t.cross(Vector3.UP)
		side = (side.normalized() if side.length() > 0.1 else Vector3.RIGHT) * (1.0 if (k + i) % 2 == 0 else -1.0)
		var d1 := (t * 0.5 + side + Vector3.UP * rng.randf_range(0.1, 0.5)).normalized()
		_bough(st, rng, at, d1, _surface(at + d1 * 2.2, rng), float(rad[i]) * 0.7, 0, into, tips)


# A branch end: a leafy clump round it (into `into`) and a spray of fine twigs (what the bare tree shows).
static func _end(st: Dictionary, rng: RandomNumberGenerator, at: Vector3, out: Vector3, into: Array, tips: Array, k: float) -> void:
	into.append([at - out * 0.25 + Vector3.UP * 0.15, rng.randf_range(1.0, 1.25) * k])
	tips.append([at, 1.0])
	# twigs: a brush of thin, wandering shoots carrying on from the end, the longer ones bending down at the tips
	var side := out.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.1 else Vector3.RIGHT
	var up := out.cross(side).normalized()
	for j in 5:
		var a := TAU * j / 5.0 + rng.randf_range(-0.6, 0.6)
		var d := (out + (side * cos(a) + up * sin(a)) * rng.randf_range(0.3, 0.75) + Vector3.UP * rng.randf_range(-0.1, 0.25)).normalized()
		var l := rng.randf_range(0.5, 1.15)
		var b := at - out * rng.randf_range(0.1, 0.7)
		var kink := (side * rng.randf_range(-1, 1) + up * rng.randf_range(-1, 1)) * l * 0.12
		_tube(st, [b, b + d * l * 0.45 + kink, b + d * l + Vector3.DOWN * l * l * 0.12], [0.026, 0.014, 0.005], 3)


# A tube of bark round `pts` (ring radii `radii`), `sides` round: UV.x = round in plate widths, UV.y = metres along,
# UV2 = (plates round it, its radius at the foot), a tangent round it (the shader's fissures run along it).
static func _tube(st: Dictionary, pts: Array, radii: Array, sides: int) -> void:
	var n := pts.size()
	var plates := maxf(4.0, roundf(TAU * float(radii[0]) / 0.1))
	# (packed arrays are values: take them out, add to them, put them back)
	var vv: PackedVector3Array = st["v"]
	var nv: PackedVector3Array = st["n"]
	var tv: PackedFloat32Array = st["t"]
	var uv: PackedVector2Array = st["uv"]
	var uv2: PackedVector2Array = st["uv2"]
	var ix: PackedInt32Array = st["ix"]
	var first := vv.size()
	var side := Vector3.RIGHT
	var along := 0.0
	for i in n:
		var t: Vector3
		if i == 0:
			t = ((pts[1] as Vector3) - (pts[0] as Vector3)).normalized()
		elif i == n - 1:
			t = ((pts[i] as Vector3) - (pts[i - 1] as Vector3)).normalized()
		else:
			t = ((pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)).normalized()
		side = side - t * side.dot(t)
		if side.length() < 0.01:
			side = t.cross(Vector3.FORWARD if absf(t.z) < 0.9 else Vector3.UP)
		side = side.normalized()
		var up := t.cross(side)
		if i > 0:
			along += (pts[i] as Vector3).distance_to(pts[i - 1])
		var r: float = radii[i]
		for j in sides + 1:
			var a := TAU * j / sides
			var dd := side * cos(a) + up * sin(a)
			var wob := 1.0 + 0.05 * sin(a * 3.0 + i * 1.1) + 0.03 * sin(a * 7.0 - i * 0.7)
			vv.append((pts[i] as Vector3) + dd * r * wob)
			nv.append(dd)
			var tg := (-side * sin(a) + up * cos(a)).normalized()
			tv.append_array([tg.x, tg.y, tg.z, 1.0])
			uv.append(Vector2(float(j) / sides * plates, along))
			uv2.append(Vector2(plates, float(radii[0])))
	for i in n - 1:
		for j in sides:
			var a := first + i * (sides + 1) + j
			var b := a + 1
			var c := a + sides + 1
			var d := c + 1
			for tri in [[a, b, d], [a, d, c]]:
				var p0: Vector3 = vv[tri[0]]
				var p1: Vector3 = vv[tri[1]]
				var p2: Vector3 = vv[tri[2]]
				if (p1 - p0).cross(p2 - p0).dot(nv[tri[0]] + nv[tri[1]] + nv[tri[2]]) > 0.0:
					ix.append_array([tri[0], tri[2], tri[1]])
				else:
					ix.append_array([tri[0], tri[1], tri[2]])
	st["v"] = vv
	st["n"] = nv
	st["t"] = tv
	st["uv"] = uv
	st["uv2"] = uv2
	st["ix"] = ix


static func _bark_mat() -> ShaderMaterial:
	if not _cache.has("bark_mat"):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(BARK_SHADER)
		var m := ShaderMaterial.new()
		m.shader = sh
		_cache["bark_mat"] = m
	return _cache["bark_mat"]


static func _clumps(look: int, spots: Array) -> ArrayMesh:
	var key := "clumps_%d" % look
	if not _cache.has(key):
		var T: GDScript = load("res://scripts/trees.gd")
		_cache[key] = ClassicProps._clumps(spots.map(func(s: Array) -> Array: return [s[0], float(s[1]) * 0.86]), T.CLUMP[look], 7 + look, 10, 5)
	return _cache[key]


# ---------------------------------------------------------------- collision

static func _collide(root: Node3D, g: Dictionary) -> void:
	var body := StaticBody3D.new()
	body.name = "Solid"
	body.collision_layer = 1
	for bn: Array in g["bones"]:
		var a: Vector3 = bn[0]
		var b: Vector3 = bn[1]
		var r: float = bn[2]
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = r
		cap.height = maxf(a.distance_to(b) + r * 2.0, r * 2.0 + 0.01)
		cs.shape = cap
		var y := (b - a).normalized()
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		cs.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
		body.add_child(cs)
	if root.has_meta("crown_shape"):
		body.add_child(root.get_meta("crown_shape"))
		root.remove_meta("crown_shape")
	root.add_child(body)


# ---------------------------------------------------------------- the rope swing (swing_oak_rope)

# Two ropes, each wound three times round the limb and knotted under it, down to a plank seat at SEAT_Y. The seat
# and the ropes below the knots swing together (Playground.Sway: from the clock, the same on every screen).
static func _rope_swing(root: Node3D) -> void:
	var PG: GDScript = load("res://scripts/playground.gd")
	var rope_c := Color(0.78, 0.68, 0.48)
	var tie := Flora.cached("swing_oak_ties", func(b: Flora.Bag) -> void:
		b.sway = 0.0
		for hx: float in [-0.22, 0.22]:
			var x := SWING_X + hx
			var c := Vector3(x, _limb_y(x), 0.06 * sin(x * 0.9) + 0.012 * x * x)
			var r := _limb_r(x) * 1.05 + 0.016
			for w in 3:
				var pts := []
				for k in 15:
					var a := TAU * k / 14.0
					pts.append(c + Vector3((w - 1) * 0.034 + 0.01 * sin(a), cos(a) * r, sin(a) * r))
				b.tube(pts, pts.map(func(_p: Vector3) -> float: return 0.016), rope_c, 6, 6, Color(-1, 0, 0), false, false)
			b.ball(c - Vector3(0, r + 0.02, 0), Vector3(0.034, 0.03, 0.034), rope_c.darkened(0.08), 7, 4, 6))
	var mi := MeshInstance3D.new()
	mi.name = "RopeTies"
	mi.mesh = tie
	mi.material_override = Flora.material()
	root.add_child(mi)
	# what swings: hung from the knots
	var knot_y := _limb_y(SWING_X) - _limb_r(SWING_X) * 1.05 - 0.05
	var drop := knot_y - SEAT_Y
	var pivot := Node3D.new()
	pivot.name = "SwingSeat"
	pivot.position = Vector3(SWING_X, knot_y, 0.06 * sin(SWING_X * 0.9) + 0.012 * SWING_X * SWING_X)
	var seat := Flora.cached("swing_oak_seat", func(b: Flora.Bag) -> void:
		b.sway = 0.0
		for hx: float in [-1.0, 1.0]:
			var a := Vector3(hx * 0.22, 0.0, 0)
			var lo := Vector3(hx * 0.27, -drop + 0.05, 0)
			b.tube([a, a.lerp(lo, 0.5) + Vector3(0, 0, 0.004), lo], [0.015, 0.015, 0.015], rope_c, 6, 6)
			b.ball(lo - Vector3(0, 0.07, 0), Vector3(0.026, 0.024, 0.026), rope_c.darkened(0.1), 6, 3, 6)
		# the plank: a thick board with eased edges, the ropes through holes near its ends
		var FG: GDScript = load("res://scripts/flora_garden.gd")
		FG.box(b, Vector3(-0.34, -drop - 0.0225, 0), Vector3(0.34, -drop - 0.0225, 0), 0.2, 0.045, Color(0.6, 0.44, 0.3), 31, Vector3.BACK))
	var smi := MeshInstance3D.new()
	smi.name = "Seat"
	smi.mesh = seat
	smi.material_override = Flora.material()
	pivot.add_child(smi)
	var sway: Node3D = PG.Sway.new()
	sway.name = "Sway"
	sway.pivots.append([pivot, 0.06, 0.0, PG._period(drop)])
	root.add_child(sway)
	root.add_child(pivot)
