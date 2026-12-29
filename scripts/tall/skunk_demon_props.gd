# The Skunk Diva's props (Dec 17 rebuild, from scratch, to the owner's picture): her huge striped tail with teal smoke
# curling off it, the iron lantern of teal ghost fire on its chain in her right hand, the teal flame wreathing her left
# hand, and her crown (teal crescent horns carved with glowing runes). See skunk_demon.gd's header for the whole set.
#
# Model space at rest (tall_kit.gd): +Z her front, +X her LEFT (her right side is -X), the T-pose.
#   - The tail (rebuilt from scratch again Dec 18, round 9): a big bushy plume out of the base of her spine, just above
#     her belts, rising up behind her in an S and curling over at about her shoulder height, its end closing in one
#     smooth taper. Black all over, two white stripes along its top with a thin black line between them, widening
#     into an all-white tip (see "the tail" below). Oval in section, its fur skunk_fur.gd's (her belly's), lying along
#     it. Skinned to the Sway helper bones (written with the stand-ins kneeIK.l/.r, elbowIK.l/.r, remapped by
#     skunk_demon.gd's Sway.remapped).
#   - Ghost fire and smoke (GHOST_SHADER): ribbons whose vertices all sit on one anchor point; the shader stands each
#     up in WORLD up from its anchor, turned to the camera, and draws a teal tongue of fire or a drifting wisp of
#     smoke on it. No particles, no instance uniforms, no lights (emission). Shadows off.
#   - The lantern hangs on its chain from her right fist (a rigid piece on hand.r) but the shader swings it about the
#     grip so it always hangs DOWN, whatever her hand is doing (a gentle sway on top). Its panes show the flickering
#     ghost fire inside (drawn on the glass), smoke rises off its roof.
#   - The horns are built in a unit frame (origin the top middle of the head, one unit its half-width) so crown()
#     can seat them on any head the hull describes.
# Colours are written as seen and turned linear once in the shaders. Integer-hash noise only.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const SF = preload("res://scripts/tall/skunk_fur.gd")

static var _cache := {}

# ghost fire (as seen)
const FIRE_CORE := "#e9fffc"
const FIRE_BODY := "#3ce6d6"
const FIRE_TIP := "#0c6f92"
const SMOKE := "#58e3d6"
# the lantern
const IRON := "#2c2b31"
const GLASS := "#1d8f93"
const GLASS_GLOW := "#2fe3d3"
# the horns
const HORN := "#1f6a7e"
const HORN_DARK := "#0a2633"
const RUNE := "#8afff2"

# the Sway stand-in bones (tail0..3)
const STANDIN := ["kneeIK.l", "kneeIK.r", "elbowIK.l", "elbowIK.r"]


# ================================================================ the pieces

static func put_upper(sk: Skeleton3D) -> void:
	var att := K.hang(sk, "hand.r", "SkunkDemon_Lantern", _lantern_mesh(), _lantern_mat())
	var lm := att.get_child(0) as MeshInstance3D
	lm.extra_cull_margin = 0.8   # (the shader swings it about the grip)
	var fire := MeshInstance3D.new()
	fire.name = "SkunkDemon_LanternSmoke"
	fire.mesh = _lantern_smoke_mesh()
	fire.material_override = _ghost_mat(true)
	fire.transform = K.space("hand.r")
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fire.extra_cull_margin = 1.0
	att.add_child(fire)
	var hf := K.put(sk, "SkunkDemon_HandFlame", _hand_flame_mesh(), _ghost_mat(false))
	hf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hf.extra_cull_margin = 0.6


static func put_lower(sk: Skeleton3D, have_sway: bool) -> void:
	var SD = load("res://scripts/tall/skunk_demon.gd")
	K.put(sk, "SkunkDemon_Tail", SD.Sway.remapped(_tail_mesh(), sk, have_sway), _tail_mat())
	var w := K.put(sk, "SkunkDemon_TailSmoke", SD.Sway.remapped(_tail_smoke_mesh(), sk, have_sway), _ghost_mat(false))
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.extra_cull_margin = 1.0


# The Sway bones' pivots (model space at rest), one per skunk.tail0..3: the root (just inside her back, above the
# belts), the low bend behind her seat, half way up the rise, the start of the curl.
static func tail_pivots() -> Array:
	var out := []
	for k in 4:
		out.append(_at(float(T_P[k]))[0])
	return out


# ================================================================ the tail (Dec 18, round 9: rebuilt from scratch)
#
# The picture, and Ted's words: a big bushy skunk's tail from the base of her spine, rising up BEHIND her in an S and
# curling over at the top; black all over, underside too, with two white stripes along its TOP from the base, a thin
# but clear black line between them, the stripes widening toward the end and running into an all-white tip. So:
#   - its spine (TAIL_PTS): out of the middle of her back just above the belts (so the belts and the loincloth stay
#     under it), back and a little down round a wide low bend behind her seat, straight up behind her back (well clear
#     of her long hair and her elbows), and over at the top, about her shoulder height, back and out to her left, the
#     end drooping. It drifts a little to her left as it rises (the picture's plume stands at her left) but never
#     sweeps out sideways: under 0.44 out from her middle, all of it behind her;
#   - its TOP is the side facing up where it leaves her back, carried along without a twist: along the rise it faces
#     her back, over the curl it faces up, at the drooping end out behind. The frame comes from a side axis that turns
#     with the S's own heading (TAIL_TURN), so the stripes never wind round it;
#   - its section an oval, wider across than deep (TAIL_R the half-width across, _tail_deep() the depth over that):
#     thick and bushy at the root and fuller all the way up to the plume. The end is the plume itself, its width
#     closing in one long smooth rounded taper (no ball, no dome, no ridges);
#   - the pattern is worked out per pixel in the shader (tail_white() in TAIL_SHADER) from the angle round the tail
#     and how far along it is, so its edges are clean and crisp at any distance (the old per-vertex stripes blotched);
#   - the fur is her belly's (skunk_fur.gd), laid out flat round and along the tail as before (round 7).
# Never bigger than her body: about 0.29 across at the plume, its top near her shoulders. Under 9k triangles.
# Skinned to the Sway helper bones (the stand-ins in STANDIN, remapped by skunk_demon.gd's Sway.remapped).

const TAIL_PTS := [
	Vector3(0.0, 1.307, -0.035),     # (buried: her back is at z -0.115 here, just above the upper belt's top edge)
	Vector3(0.0, 1.306, -0.115),
	Vector3(0.0, 1.295, -0.17),
	Vector3(0.001, 1.264, -0.215),
	Vector3(0.004, 1.218, -0.25),
	Vector3(0.007, 1.16, -0.27),
	Vector3(0.009, 1.1, -0.28),
	Vector3(0.017, 1.046, -0.312),
	Vector3(0.034, 1.017, -0.361),   # the low bend, behind her seat
	Vector3(0.058, 1.017, -0.416),
	Vector3(0.079, 1.046, -0.463),
	Vector3(0.091, 1.1, -0.491),
	Vector3(0.095, 1.17, -0.5),
	Vector3(0.095, 1.26, -0.499),    # the rise, behind her back
	Vector3(0.092, 1.35, -0.492),
	Vector3(0.091, 1.435, -0.491),
	Vector3(0.095, 1.515, -0.5),
	Vector3(0.111, 1.597, -0.533),
	Vector3(0.146, 1.656, -0.584),
	Vector3(0.21, 1.681, -0.632),    # over the top of the curl
	Vector3(0.285, 1.666, -0.666),
	Vector3(0.343, 1.616, -0.692),
	Vector3(0.375, 1.542, -0.707),
	Vector3(0.382, 1.465, -0.71),    # the end, drooping
]
# [t along, half-width across]: thick at the root, fuller up to the plume (from TIP_T the end closes, _tail_r)
const TAIL_R := [[0.0, 0.072], [0.05, 0.078], [0.15, 0.084], [0.3, 0.094], [0.45, 0.108], [0.6, 0.123], [0.7, 0.135],
		[0.78, 0.143], [0.82, 0.145]]
const TIP_T := 0.82
# [t along, radians]: how far the S's heading has turned toward her left (the side axis of the frame)
const TAIL_TURN := [[0.0, 0.0], [0.1, 0.03], [0.3, 0.4], [0.55, 0.42], [0.7, 0.72], [0.8, 1.0], [0.9, 1.12], [1.0, 1.14]]
const TAIL_N := 241                  # spine samples
const TAIL_SIDES := 36
const TAIL_RINGS := 98               # rings up to TIP_T (then TIP_RINGS more over the closing end)
const TIP_RINGS := 20
# where each Sway bone takes over (t along the spine)
const T_P := [0.03, 0.27, 0.5, 0.72]
# how fluffy its fur (COLOR.g): her belly's, so the tail's fur is the same as hers
const FLUFF := 0.12


# The half-width across at t: the table, then the end closing from the plume's own width over the curl and the droop,
# slowly at first and then in a soft rounded point, like a brush's (round 9a: a quicker close read as a white club).
static func _tail_r(t: float) -> float:
	if t <= TIP_T:
		return K.curve(TAIL_R, t)
	var u := clampf((t - TIP_T) / (1.0 - TIP_T), 0.0, 1.0)
	return float(TAIL_R[TAIL_R.size() - 1][1]) * pow(maxf(1.0 - pow(u, 1.8), 0.0), 0.7)


# Its depth (top to underside) over its width at t: a full oval at the root, a little flatter up the plume.
static func _tail_deep(t: float) -> float:
	return 0.82 - 0.06 * clampf((t - 0.3) / 0.5, 0.0, 1.0)


# The spine: TAIL_N points evenly along it, their tangents, the TOP (the stripes' side) and the side axis (her left at
# the root) of each, and its length.
static func _spine() -> Array:
	if _cache.has("spine"):
		return _cache["spine"]
	var raw := K.spline(TAIL_PTS, 600)
	var acc := [0.0]
	for i in range(1, raw.size()):
		acc.append(float(acc[i - 1]) + (raw[i] as Vector3).distance_to(raw[i - 1]))
	var total: float = acc[acc.size() - 1]
	var pts := []
	var k := 0
	for i in TAIL_N:
		var want := total * float(i) / (TAIL_N - 1)
		while k < raw.size() - 2 and float(acc[k + 1]) < want:
			k += 1
		var f := (want - float(acc[k])) / maxf(float(acc[k + 1]) - float(acc[k]), 1e-6)
		pts.append((raw[k] as Vector3).lerp(raw[k + 1], clampf(f, 0.0, 1.0)))
	var tans := []
	var tops := []
	var sides := []
	for i in TAIL_N:
		var tg := ((pts[mini(i + 1, TAIL_N - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		# (the side axis: her left, turned with the S's heading; the top is square to it and to the spine, so it faces
		# up at the root and over the curl and her back along the rise, and never twists)
		var a := K.curve(TAIL_TURN, float(i) / (TAIL_N - 1))
		var top := Vector3(cos(a), 0.0, sin(a)).cross(tg).normalized()
		tans.append(tg)
		tops.append(top)
		sides.append(tg.cross(top).normalized())
	_cache["spine"] = [pts, tans, tops, sides, total]
	return _cache["spine"]


# The spine at t (between its samples): [point, tangent, side, top].
static func _at(t: float) -> Array:
	var sp := _spine()
	var f := clampf(t, 0.0, 1.0) * (TAIL_N - 1)
	var i := mini(int(f), TAIL_N - 2)
	var w := f - i
	var tg: Vector3 = (sp[1][i] as Vector3).lerp(sp[1][i + 1], w).normalized()
	var top: Vector3 = (sp[2][i] as Vector3).lerp(sp[2][i + 1], w)
	top = (top - tg * top.dot(tg)).normalized()
	return [(sp[0][i] as Vector3).lerp(sp[0][i + 1], w), tg, tg.cross(top).normalized(), top]


# The weights for a point t along the tail: [hips, tail0..3].
static func _tail_w(t: float) -> Array:
	var ws := []
	for k in 4:
		var lo := 1.0 if k == 0 else smoothstep(float(T_P[k]) - 0.07, float(T_P[k]) + 0.07, t)
		var hi := 0.0 if k == 3 else smoothstep(float(T_P[k + 1]) - 0.07, float(T_P[k + 1]) + 0.07, t)
		ws.append(maxf(lo - hi, 0.0))
	var h := 1.0 - smoothstep(0.0, 0.07, t)
	var out := [h]
	for k in 4:
		out.append(float(ws[k]) * (1.0 - h))
	return out


static func _tail_mesh() -> ArrayMesh:
	if _cache.has("plume"):
		return _cache["plume"]
	var L: float = _spine()[4]
	var b := K.Bag.new()
	b.use(["hips"])
	var vt := PackedFloat32Array()        # t along the tail (the skin weights, the pattern)
	var vf := PackedVector3Array()        # the fur's own place: round the tail (x, y) and along it (z), in metres
	# ---- one smooth oval tube. Its rings: evenly along it to TIP_T, then closer and closer over the closing end (so it
	# rounds off smoothly instead of ending in a nub)
	var ts := []
	for i in TAIL_RINGS + 1:
		ts.append(TIP_T * float(i) / TAIL_RINGS)
	for k in range(1, TIP_RINGS + 1):
		ts.append(TIP_T + (1.0 - TIP_T) * (1.0 - pow(1.0 - float(k) / (TIP_RINGS + 0.5), 1.5)))
	var rings := []
	var rl := []
	for t: float in ts:
		var at := _at(t)
		var a := _tail_r(t)
		var d := a * _tail_deep(t)
		# (the fur's way round is the tail's own girth, right to the end: round 9a kept the plume's girth over the
		# closing end, and its strands all ran together into the tip in ridges, a scallop shell)
		var rf := a * (1.0 + _tail_deep(t)) * 0.5
		var ring := []
		var locs := []
		for j in TAIL_SIDES:
			# (th 0 the middle of the top, PI the middle of the underside)
			var th := TAU * j / TAIL_SIDES
			ring.append((at[0] as Vector3) + (at[3] as Vector3) * cos(th) * d + (at[2] as Vector3) * sin(th) * a)
			locs.append(Vector3(cos(th) * rf, sin(th) * rf, t * L))
		rings.append(ring)
		rl.append(locs)
	var NR := ts.size()
	b.group()
	var base := b.v.size()
	b.tube(rings, true)
	for k in range(base, b.v.size()):
		var q := k - base
		var i := q / TAIL_SIDES
		var j := q % TAIL_SIDES
		if q >= NR * TAIL_SIDES:
			i = 0 if q == NR * TAIL_SIDES else NR - 1
			j = 0
		vt.append(ts[i])
		vf.append(rl[i][j] if q < NR * TAIL_SIDES else Vector3(0.0, 0.0, float(ts[i]) * L))
	var m := b.commit()
	_cache["plume"] = SF.with_rest_normals(_tail_finish(m, vt, vf))
	return _cache["plume"]


# Skin weights by t along the tail (the Sway stand-ins); the fur's own place in UV (x, y) and UV2.x (z), t in UV2.y;
# COLOR.g the fluff.
static func _tail_finish(m: ArrayMesh, vt: PackedFloat32Array, vf: PackedVector3Array) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var n: int = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var ids := [K.bone_index("hips")]
	for s in STANDIN:
		ids.append(K.bone_index(s))
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	bones.resize(n * 4)
	weights.resize(n * 4)
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var vc := PackedColorArray()
	uv.resize(n)
	uv2.resize(n)
	vc.resize(n)
	for i in n:
		var w := _tail_w(vt[i])
		var slot := 0
		for k in 5:
			if float(w[k]) > 0.0005 and slot < 4:
				bones[i * 4 + slot] = ids[k]
				weights[i * 4 + slot] = w[k]
				slot += 1
		var sum := 0.0
		for s in 4:
			sum += weights[i * 4 + s]
		for s in 4:
			weights[i * 4 + s] /= maxf(sum, 1e-6)
		uv[i] = Vector2(vf[i].x, vf[i].y)
		uv2[i] = Vector2(vf[i].z, vt[i])
		vc[i] = Color(0.0, FLUFF, 1.0, 1.0)
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = weights
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = vc
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


static func _tail_mat() -> ShaderMaterial:
	return K.material("skunk_plume", "shader_type spatial;\nrender_mode diffuse_burley;\n" + SF.UNIFORMS + SF.FUR_GLSL
			+ TAIL_SHADER, SF.params())


# skunk_fur.gd's fur, exactly as on her belly (round 7, Ted: the tail "doesn't look like it has the same texture as her
# belly"). The fur is laid out flat, as on her front: distance round the tail by distance along it, in metres, the lie
# straight along it. (In model space the lie turned all the way round the curl, and since the strands are drawn from
# the position along the lie, that squeezed them to a fifth of their length; and on a tube laid out round its own axis
# the fur's flattening of depth squeezed out the way round it too: blobs, no strands.) Flat, a sheet round a tube has
# a seam: two sheets with their seams on opposite sides (the middles of its top and its underside), each used away
# from its own seam. Then the body's shading, line for line (SF.BODY_SHADER).
# The pattern (round 9) is drawn here per pixel, so its edges are clean: see tail_white().
const TAIL_SHADER := """
varying vec3 lp;
varying float tv;
varying vec4 vcol;

void vertex() {
	vcol = COLOR;
	lp = vec3(UV.x, UV.y, UV2.x);
	tv = UV2.y;
}

// How white the fur is at t along the tail, `a` metres round it from the middle of its top (either way; R the way
// round over the angle): black, but for two white stripes along the top with a thin black line between them. The
// stripes run from the root, widen toward the end, and there wrap round under it to meet: the white tip.
float tail_white(float t, float a, float R) {
	// the line down the middle of the top: thin but clear (about 1.6 cm at the root, 2 cm up the plume), narrowing
	// away to nothing just before the tip, where the two stripes run together
	float line = mix(0.008, 0.0105, smoothstep(0.1, 0.8, t)) - 0.014 * smoothstep(0.91, 0.96, t);
	// the stripes' outer edges, as an angle round from the top: on the top only, black flanks either side of them
	// (about 41 degrees each side at the root, 53 over the curl: round 9a-c, wider, the end of the curl read as one
	// white lobe from behind), widening down the drooping end and sweeping round under it (past PI: no black left)
	// into the white tip, all white for its last few centimetres
	float edge = 0.72 + 0.08 * smoothstep(0.05, 0.6, t) + 0.12 * smoothstep(0.6, 0.85, t) + 0.35 * smoothstep(0.85, 0.95, t);
	edge = mix(edge, 3.4, smoothstep(0.91, 0.985, t)) * R;
	// (a clean edge: a few millimetres, never finer than a pixel)
	float e = max(0.0025, fwidth(a) * 0.8);
	return smoothstep(line - e, line + e, a) * (1.0 - smoothstep(edge - e, edge + e, a));
}

void fragment() {
	float R = length(lp.xy);
	float ta = atan(lp.y, lp.x);
	float tb = atan(-lp.y, -lp.x);
	float wh = tail_white(tv, abs(ta) * R, R);
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 lie = vec3(0.0, 0.0, 1.0);
	float ha;
	float ra;
	float hb;
	float rb;
	vec3 ca = skunk_fur(vec3(R * ta, 0.0, lp.z), up, lie, wh, vcol.g, ha, ra);
	vec3 cb = skunk_fur(vec3(R * tb + 7.3, 0.0, lp.z), up, lie, wh, vcol.g, hb, rb);
	float w = smoothstep(2.3, 2.9, abs(ta));
	vec3 c = mix(ca, cb, w);
	float h = mix(ha, hb, w);
	float r = mix(ra, rb, w);
	vec3 nb = bump(NORMAL, VERTEX, h);
	// (where the tube closes at its ends the bump has nothing to lean on: keep the plain normal there)
	if (any(isnan(nb)) || any(isinf(nb)) || dot(nb, nb) < 0.5) {
		nb = NORMAL;
	}
	NORMAL = nb;
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = r;
	SPECULAR = 0.26;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float st = clamp(h / mix(0.0006, 0.0024, vcol.g), 0.0, 1.0);
	ALBEDO += pow(max(sheen_col, vec3(0.0)), vec3(2.2)) * fres * 0.16 * (1.0 - wh) * mix(0.15, 1.6, st * st);
}
"""


# ================================================================ ghost fire and smoke (ribbons on anchors)

# A ribbon: every vertex on its anchor; UV x across 0..1, y along 0..1; UV2 its width and length (model units);
# COLOR r seed, g brightness, b 0 fire / 1 smoke, a how wild a fire.
# spec: [anchor, width, length, seed, bright, smoke, wild, segments, weights {bone: w} or {}]
static func _ribbons(specs: Array, skinned: bool) -> ArrayMesh:
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var idx := PackedInt32Array()
	for e in specs:
		var segs: int = e[7]
		var b0 := v.size()
		for s in segs + 1:
			for x in 2:
				v.append(e[0])
				nrm.append(Vector3.UP)
				uv.append(Vector2(float(x), float(s) / segs))
				uv2.append(Vector2(e[1], e[2]))
				col.append(Color(e[3], e[4], e[5], e[6]))
				if skinned:
					var w: Dictionary = e[8]
					var k := 0
					for bn in w:
						if k < 4:
							bones.append(K.bone_index(bn))
							weights.append(w[bn])
							k += 1
					while k < 4:
						bones.append(0)
						weights.append(0.0)
						k += 1
		for s in segs:
			var a := b0 + s * 2
			idx.append_array([a, a + 1, a + 3, a, a + 3, a + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	if skinned:
		arr[Mesh.ARRAY_BONES] = bones
		arr[Mesh.ARRAY_WEIGHTS] = weights
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static func _ghost_mat(pend: bool) -> ShaderMaterial:
	return K.material("skunk_ghost", GHOST_SHADER, {"c_core": Color(FIRE_CORE), "c_body": Color(FIRE_BODY),
		"c_tip": Color(FIRE_TIP), "c_smoke": Color(SMOKE), "pend": pend, "grip": _grip()})


# Teal smoke rising off the top of the plume, from high on the rise over the curl (the picture: wisps streaming up off
# it). Each anchor sits on the highest part of the tail's outline there (a little either way), so a wisp rises into
# the air and not back through the tail; not off the drooping end, which hangs under the curl.
static func _tail_smoke_mesh() -> ArrayMesh:
	if _cache.has("plume_smoke"):
		return _cache["plume_smoke"]
	var specs := []
	var n := 9
	for k in n:
		var t := clampf(lerpf(0.6, 0.91, float(k) / (n - 1)) + (K.hash1(k * 2.3) - 0.5) * 0.03, 0.0, 1.0)
		var at := _at(t)
		var side: Vector3 = at[2]
		var top: Vector3 = at[3]
		var a := _tail_r(t)
		var d := a * _tail_deep(t)
		var th := atan2(side.y * a, top.y * d) + (K.hash1(k * 5.9) - 0.5) * 1.4
		var p: Vector3 = (at[0] as Vector3) + (top * cos(th) * d + side * sin(th) * a) * 1.04
		var big := 1.0 + 0.5 * smoothstep(0.8, 0.92, t)
		var wd := _tail_w(t)
		var w := {}
		for q in 5:
			if float(wd[q]) > 0.001:
				w["hips" if q == 0 else STANDIN[q - 1]] = wd[q]
		specs.append([p, lerpf(0.09, 0.13, K.hash1(k * 6.1)) * big, lerpf(0.26, 0.4, K.hash1(k * 8.3)) * big, K.hash1(k * 4.7),
			lerpf(0.7, 1.0, K.hash1(k * 1.9)), 1.0, 0.0, 12, w])
	_cache["plume_smoke"] = _ribbons(specs, true)
	return _cache["plume_smoke"]


# Teal ghost fire wreathing her open left hand, a few wisps rising off it.
static func _hand_flame_mesh() -> ArrayMesh:
	if _cache.has("hand_flame"):
		return _cache["hand_flame"]
	var h := K.at("hand.l")
	var specs := []
	var w := {"hand.l": 1.0}
	for k in 11:
		var a := Vector3(lerpf(0.0, 0.12, K.hash1(k * 3.3)), (K.hash1(k * 5.1) - 0.5) * 0.06, (K.hash1(k * 7.9) - 0.5) * 0.07)
		specs.append([h + a, lerpf(0.06, 0.1, K.hash1(k * 2.2)), lerpf(0.12, 0.24, K.hash1(k * 4.4)), K.hash1(k * 6.6),
			lerpf(0.4, 0.62, K.hash1(k * 8.8)), 0.0, lerpf(0.5, 0.85, K.hash1(k * 1.1)), 6, w])
	for k in 3:
		var a := Vector3(0.03 + 0.03 * k, 0.0, (float(k) - 1.0) * 0.02)
		specs.append([h + a, 0.06, lerpf(0.3, 0.42, K.hash1(k * 9.1)), K.hash1(k * 3.9 + 1.0), 0.85, 1.0, 0.0, 10, w])
	_cache["hand_flame"] = _ribbons(specs, true)
	return _cache["hand_flame"]


const NOISE_GLSL := """
float h3(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)) + ivec3(32768));
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2798796415u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h3(i), h3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 0.0)), h3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float b = mix(mix(h3(i + vec3(0.0, 0.0, 1.0)), h3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 1.0)), h3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(a, b, f.z);
}
"""

# The lantern's swing: the turn that brings its up (model +Y as built) to the world's up (a gentle sway on top),
# about the grip in her fist.
const PEND_GLSL := """
mat3 pend_rot(mat4 m, float t) {
	vec3 a = normalize(mat3(m) * vec3(0.0, 1.0, 0.0));
	vec3 b = normalize(vec3(0.07 * sin(t * 1.3), 1.0, 0.05 * sin(t * 0.93 + 1.0)));
	vec3 ax = cross(a, b);
	float s = length(ax);
	float c = dot(a, b);
	if (s < 1e-4) {
		if (c > 0.0) {
			return mat3(1.0);
		}
		return mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, -1.0, 0.0), vec3(0.0, 0.0, -1.0));
	}
	ax /= s;
	mat3 kx = mat3(vec3(0.0, ax.z, -ax.y), vec3(-ax.z, 0.0, ax.x), vec3(ax.y, -ax.x, 0.0));
	return mat3(1.0) * c + kx * s + outerProduct(ax, ax) * (1.0 - c);
}
"""

const GHOST_SHADER := """
shader_type spatial;
// premultiplied: the fire adds its light and hides a little of what is behind it
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 c_core;
uniform vec3 c_body;
uniform vec3 c_tip;
uniform vec3 c_smoke;
uniform float glow = 1.0;
uniform bool pend = false;
uniform vec3 grip;
varying vec4 gc;
varying vec2 gsz;
""" + NOISE_GLSL + PEND_GLSL + """
void vertex() {
	vec3 aw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (pend) {
		vec3 gw = (MODEL_MATRIX * vec4(grip, 1.0)).xyz;
		aw = gw + pend_rot(MODEL_MATRIX, TIME) * (aw - gw);
	}
	float s = length(MODEL_MATRIX[1].xyz);
	float w = UV2.x * s;
	float L = UV2.y * s;
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 tn = normalize(CAMERA_POSITION_WORLD - aw + vec3(1e-6));
	vec3 side = cross(up, tn);
	if (dot(side, side) < 1e-6) {
		side = INV_VIEW_MATRIX[0].xyz;
	}
	side = normalize(side);
	vec3 dep = cross(side, up);
	float v = UV.y;
	float seed = COLOR.r * 97.0;
	float smoke = COLOR.b;
	float t = TIME;
	// a fire licks a little; smoke curls more and more as it rises
	float amp = mix(0.06, 0.45, smoke);
	float bx = (sin(v * mix(4.0, 3.2, smoke) - t * mix(3.4, 1.2, smoke) + seed) * 0.65
			+ sin(v * 8.0 - t * mix(4.6, 1.9, smoke) + seed * 1.7) * 0.35) * amp * v * v;
	float bz = sin(v * 2.7 - t * 0.9 + seed * 2.3) * amp * 0.8 * v * v;
	vec3 c = aw + up * v * L + (side * bx + dep * bz) * L;
	float wv = w * mix(1.0, mix(0.55, 1.9, v), smoke);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(c + side * (UV.x - 0.5) * wv, 1.0)).xyz;
	gc = COLOR;
	gsz = vec2(wv, L);
}

void fragment() {
	float seed = gc.r * 97.0;
	float t = TIME;
	float x0 = UV.x * 2.0 - 1.0;
	float f = UV.y;
	vec3 em;
	float cover;
	if (gc.b < 0.5) {
		float wild = gc.a;
		float rise = t * mix(0.9, 1.7, wild);
		vec3 q = vec3(x0 * mix(1.4, 2.4, wild), f * mix(1.6, 3.0, wild) - rise, seed + t * 0.3);
		float n = n3(q) * 0.62 + n3(vec3(q.x * 2.1 + 5.2, q.y * 2.2 - rise * 0.9, q.z * 1.7 + 2.7)) * 0.38;
		float x = x0 + (n - 0.5) * mix(0.25, 0.9, wild) * f;
		float wdt = mix(1.4, 1.15, wild) * pow(max(f + 0.015, 0.0), 0.42) * pow(max(1.0 - f, 0.0), mix(0.8, 0.55, wild));
		float d = abs(x) / max(wdt, 0.001);
		float dens = 1.0 - smoothstep(mix(0.45, 0.3, wild), 1.0, d);
		float bite = (1.0 - n) * mix(0.3, 1.0, wild) * (0.2 + f);
		dens = clamp(dens * 1.3 - bite * (0.55 + 0.7 * d), 0.0, 1.0);
		dens *= smoothstep(0.0, 0.08, f) * (1.0 - smoothstep(mix(0.8, 0.62, wild), 1.0, f));
		float core = (1.0 - smoothstep(0.0, 0.6, d)) * (1.0 - smoothstep(0.1, 0.5, f));
		float temp = clamp(dens * (1.05 - 0.55 * f) + core * 0.45 - (1.0 - dens) * 0.2, 0.0, 1.0);
		vec3 col = mix(c_tip, c_body, smoothstep(0.12, 0.55, temp));
		col = mix(col, c_core, smoothstep(0.75, 1.0, temp) * 0.7);
		float a = smoothstep(0.03, 0.55, dens);
		float breath = 0.9 + 0.2 * (n3(vec3(t * 0.7, seed * 3.1, 8.0)) - 0.5);
		em = pow(max(col, vec3(0.0)), vec3(2.2)) * a * (0.3 + 0.7 * smoothstep(0.02, 0.5, temp)) * glow * gc.g * breath * 1.2;
		cover = a * mix(0.08, 0.5, temp) * gc.g;
	} else {
		float rise = t * 0.5;
		float n = n3(vec3(x0 * 1.3 + seed, f * 5.0 - rise * 2.0, seed * 0.7 + t * 0.15)) * 0.6
				+ n3(vec3(x0 * 2.9 + 3.1, f * 11.0 - rise * 3.4, seed + 5.0)) * 0.4;
		float x = abs(x0 + (n - 0.5) * 0.9);
		float dens = 1.0 - smoothstep(0.15, 0.95, x);
		dens *= smoothstep(0.0, 0.22, f) * (1.0 - smoothstep(0.4, 1.0, f));
		dens *= smoothstep(0.3, 0.7, n + 0.25 * (1.0 - f));
		float thread = (1.0 - smoothstep(0.0, 0.25, x)) * dens;
		em = (pow(c_smoke, vec3(2.2)) * dens * 0.42 + pow(c_core, vec3(2.2)) * thread * 0.12) * glow * gc.g;
		cover = dens * 0.22 * gc.g;
	}
	// (never a runaway value: bloom would blow it up into a white disc)
	em = (any(isnan(em)) || any(isinf(em))) ? vec3(0.0) : min(em, vec3(3.0));
	ALBEDO = em;
	ALPHA = clamp(isnan(cover) ? 0.0 : cover, 0.0, 1.0);
}
"""


# ================================================================ the lantern (her right hand)

# Where the chain runs through her fist (model space at rest: the right hand, palm down, in the T-pose).
static func _grip() -> Vector3:
	return K.at("hand.r") + Vector3(-0.045, -0.03, 0.002)


# The lantern's middle (it hangs below the grip; the shader swings it to hang down).
static func _lamp_c() -> Vector3:
	return _grip() + Vector3(0, -0.275, 0)


# A chain link (a torus stretched along `along`): centre c, its plane's normal n.
static func _link(b, c: Vector3, n: Vector3, along: Vector3, R: float, r: float, long := 1.45) -> void:
	var u := along.normalized()
	var w := n.normalized().cross(u).normalized()
	var nn := u.cross(w).normalized()
	var rings := []
	for i in 8:
		var a := TAU * float(i) / 8.0
		var ctr := c + u * cos(a) * R * long + w * sin(a) * R
		var out := (u * cos(a) * long + w * sin(a)).normalized()
		var ring := []
		for j in 4:
			var tt := TAU * (float(j) + 0.5) / 4.0
			ring.append(ctr + out * cos(tt) * r + nn * sin(tt) * r)
		rings.append(ring)
	rings.append(rings[0])
	b.group()
	b.tube(rings, false)


# A chain from a to e: links turned alternately flat and edge-on.
static func _chain(b, a: Vector3, e: Vector3, step: float, R: float, r: float, seed: float) -> void:
	var along := e - a
	var n := maxi(int(round(along.length() / step)), 1)
	var u := along.normalized()
	var s1 := u.cross(Vector3.BACK if absf(u.z) < 0.9 else Vector3.RIGHT).normalized()
	var s2 := u.cross(s1).normalized()
	for k in n:
		b.paint(Color(0.55 + 0.4 * K.hash1(seed + k * 3.7), 0, 0, 1), 0.0)
		_link(b, a + along * ((float(k) + 0.5) / n), s1 if k % 2 == 0 else s2, u, R, r)


# A lathed shape round +Y through c: profile [radius, height] bottom to top, n sides (corner 0 on +X).
static func _lathe(b, c: Vector3, prof: Array, n: int, rot := 0.0) -> void:
	var rings := []
	for e in prof:
		var ring := []
		for k in n:
			var a := TAU * k / n + rot
			ring.append(c + Vector3(cos(a) * float(e[0]), float(e[1]), sin(a) * float(e[0])))
		rings.append(ring)
	b.group()
	b.tube(rings, true)


# An ornate octagonal iron lantern: a flared base drawn down to a spike with little feet at its corners, eight
# bowed panes of teal glass (the fire drawn on them) between iron posts, an eaved roof drawn up to a spiked finial,
# a three-chain bridle up to a ring, and the chain up into her fist (a loose end hanging beside it).
static func _lantern_mesh() -> ArrayMesh:
	if _cache.has("lantern"):
		return _cache["lantern"]
	var c := _lamp_c()
	var g := _grip()
	var b := K.Bag.new()
	b.use(["hand.r"])
	var rot := TAU / 16.0   # (corners between the bridle points)
	b.paint(Color(0.9, 0, 0, 1), 0.0)
	# the base, its spike below
	_lathe(b, c, [[0.0, -0.175], [0.005, -0.158], [0.01, -0.13], [0.015, -0.112], [0.024, -0.103], [0.042, -0.094],
			[0.06, -0.083], [0.073, -0.072], [0.077, -0.064], [0.072, -0.058], [0.064, -0.056]], 8, rot)
	# the roof and the finial
	_lathe(b, c, [[0.064, 0.054], [0.082, 0.058], [0.086, 0.065], [0.076, 0.071], [0.06, 0.079], [0.046, 0.092],
			[0.034, 0.108], [0.024, 0.122], [0.017, 0.13], [0.021, 0.136], [0.021, 0.142], [0.013, 0.149], [0.009, 0.158],
			[0.005, 0.172], [0.0, 0.188]], 8, rot)
	# a band round the panes' middle
	_lathe(b, c, [[0.068, -0.006], [0.076, -0.003], [0.076, 0.003], [0.068, 0.006]], 8, rot)
	# the panes: bowed out, each its own grid (UV 0..1 over it)
	var bow := func(y: float) -> float: return 0.062 + 0.012 * (1.0 - pow(y / 0.056, 2.0))
	for k in 8:
		var a0 := TAU * k / 8.0 + rot
		var a1 := TAU * (k + 1) / 8.0 + rot
		var rows := []
		for i in 5:
			var y := lerpf(-0.056, 0.054, float(i) / 4.0)
			var r: float = bow.call(y)
			var row := []
			for j in 3:
				var aa := lerpf(a0, a1, float(j) / 2.0)
				var rr := r * (1.0 if j != 1 else 1.0 / cos(PI / 8.0) * 0.97)
				row.append(c + Vector3(cos(aa) * rr, y, sin(aa) * rr))
			rows.append(row)
		var mid := Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5))
		b.group()
		b.paint(Color(float(k) / 8.0, 0, 0, 1), 1.0)
		b.grid(rows, func(_p: Vector3) -> Vector3: return mid, false)
	# the posts at the corners, following the bow
	for k in 8:
		var a := TAU * k / 8.0 + rot
		var path := []
		for i in 5:
			var y := lerpf(-0.06, 0.058, float(i) / 4.0)
			path.append(c + Vector3(cos(a), 0, sin(a)) * (float(bow.call(clampf(y, -0.056, 0.054))) + 0.004) + Vector3(0, y, 0))
		b.group()
		b.paint(Color(1.0, 0, 0, 1), 0.0)
		b.round_tube(path, Vector3.UP, 5, func(_t: float) -> float: return 0.0048, true)
		# a little foot at the base's corner, and a curled spur off the eave
		var od := Vector3(cos(a), 0, sin(a))
		b.group()
		b.round_tube([c + od * 0.07 + Vector3(0, -0.07, 0), c + od * 0.084 + Vector3(0, -0.088, 0), c + od * 0.09 + Vector3(0, -0.108, 0)],
				od, 4, func(t: float) -> float: return 0.007 * (1.0 - t) + 0.0008, true)
		b.group()
		b.round_tube([c + od * 0.08 + Vector3(0, 0.064, 0), c + od * 0.096 + Vector3(0, 0.062, 0), c + od * 0.104 + Vector3(0, 0.07, 0)],
				od, 4, func(t: float) -> float: return 0.0055 * (1.0 - t) + 0.0008, true)
	# the bridle: a ring above the finial, three chains down to the eave
	var ring := c + Vector3(0, 0.205, 0)
	b.paint(Color(1.0, 0, 0, 1), 0.0)
	_link(b, ring, Vector3.UP, Vector3.RIGHT, 0.013, 0.0032, 1.0)
	for k in 3:
		var a := TAU * k / 3.0
		var foot := c + Vector3(cos(a) * 0.06, 0.07, sin(a) * 0.06)
		_chain(b, ring + Vector3(cos(a), 0, sin(a)) * 0.011, foot, 0.03, 0.0075, 0.0022, k * 11.0)
	# up into her fist, and the loose end hanging out of it
	_chain(b, ring + Vector3(0, 0.012, 0), g, 0.028, 0.0095, 0.0027, 40.0)
	_chain(b, g + Vector3(0.0, -0.005, 0.02), g + Vector3(0.025, -0.12, 0.045), 0.028, 0.0095, 0.0027, 60.0)
	_cache["lantern"] = b.commit_rigid()
	return _cache["lantern"]


static func _lantern_mat() -> ShaderMaterial:
	return K.material("skunk_lantern", LANTERN_SHADER, {"grip": _grip(), "lamp_c": _lamp_c(), "iron_col": Color(IRON),
		"glass_col": Color(GLASS), "glow_col": Color(GLASS_GLOW), "core_col": Color(FIRE_CORE), "tip_col": Color(FIRE_TIP)})


# Smoke and a lick of fire off the lantern's roof (they swing with it).
static func _lantern_smoke_mesh() -> ArrayMesh:
	if _cache.has("lantern_smoke"):
		return _cache["lantern_smoke"]
	var c := _lamp_c()
	var specs := []
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		specs.append([c + Vector3(cos(a) * 0.05, 0.075, sin(a) * 0.05), 0.07, lerpf(0.28, 0.4, K.hash1(k * 3.3)), K.hash1(k * 7.7),
			0.9, 1.0, 0.0, 10, {}])
	for k in 2:
		var a := TAU * k / 2.0 + 1.2
		specs.append([c + Vector3(cos(a) * 0.04, 0.085, sin(a) * 0.04), 0.06, 0.1, K.hash1(k * 5.5 + 2.0), 0.9, 0.0, 0.6, 6, {}])
	_cache["lantern_smoke"] = _ribbons(specs, false)
	return _cache["lantern_smoke"]


const LANTERN_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 grip;
uniform vec3 lamp_c;
uniform vec3 iron_col;
uniform vec3 glass_col;
uniform vec3 glow_col;
uniform vec3 core_col;
uniform vec3 tip_col;
varying float part;
varying vec3 rp;
varying vec4 vc;
""" + NOISE_GLSL + PEND_GLSL + """
void vertex() {
	part = CUSTOM0.w;
	rp = CUSTOM0.xyz;
	vc = COLOR;
	mat3 r = pend_rot(MODEL_MATRIX, TIME);
	vec3 gw = (MODEL_MATRIX * vec4(grip, 1.0)).xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(gw + r * (w - gw), 1.0)).xyz;
	mat3 m3 = mat3(MODEL_MATRIX);
	NORMAL = normalize(inverse(m3) * (r * (m3 * NORMAL)));
}

void fragment() {
	float t = TIME;
	float flick = 0.78 + 0.3 * n3(vec3(t * 3.3, 1.0, 2.0)) + 0.14 * n3(vec3(t * 9.0, 4.0, 1.0));
	float wear = n3(rp * 170.0);
	vec3 iron = iron_col * (0.7 + 0.45 * vc.r) * (0.85 + 0.3 * wear);
	if (part > 0.5) {
		vec2 q = (UV - 0.5) * 2.0;
		float e = length(q * vec2(1.0 / 0.74, 1.0 / 0.86));
		float fw = fwidth(e);
		float win = 1.0 - smoothstep(1.0 - fw, 1.0 + fw, e);
		// the ghost fire inside, seen through the glass
		float seed = vc.r * 31.0;
		float f = UV.y * 1.15 + 0.05;
		vec3 qq = vec3(q.x * 1.6, f * 2.2 - t * 1.4, seed + t * 0.3);
		float n = n3(qq) * 0.62 + n3(vec3(qq.x * 2.1 + 5.2, qq.y * 2.2 - t * 1.2, qq.z * 1.7)) * 0.38;
		float x = q.x + (n - 0.5) * 0.8 * f;
		float wdt = 1.2 * pow(max(f, 0.0), 0.45) * pow(max(1.05 - f, 0.0), 0.6);
		float fire = clamp((1.0 - smoothstep(0.3, 1.0, abs(x) / max(wdt, 0.001))) * 1.3 - (1.0 - n) * 0.7 * f, 0.0, 1.0);
		vec3 glow = mix(glow_col, core_col, fire * 0.8) * (0.55 + 0.9 * fire);
		glow = mix(tip_col * 0.8, glow, smoothstep(0.0, 0.5, 0.35 + fire));
		ALBEDO = pow(max(mix(iron, glass_col * 0.4, win), vec3(0.0)), vec3(2.2));
		EMISSION = pow(glow, vec3(2.2)) * win * flick * 2.0;
		METALLIC = mix(0.75, 0.0, win);
		ROUGHNESS = mix(0.42, 0.12, win);
	} else {
		ALBEDO = pow(max(iron, vec3(0.0)), vec3(2.2));
		METALLIC = 0.75;
		ROUGHNESS = 0.38 + 0.22 * wear;
		// the panes' teal light catching the iron round them
		float near = 1.0 - smoothstep(0.07, 0.15, length(rp - lamp_c));
		EMISSION = pow(glow_col, vec3(2.2)) * near * 0.06 * flick;
	}
}
"""


# ================================================================ the horns (her crown)

# One horn (her left; the right is its mirror) in the unit frame: origin the top middle of the head, one unit its
# half-width, +Y up, +Z front. Rising from the top front of the head, out and up, then curving back in like a
# crescent moon, the tips toward each other.
const HORN_PTS := [
	Vector3(0.62, -0.5, 0.12),
	Vector3(0.8, -0.24, 0.0),
	Vector3(0.95, 0.06, -0.22),
	Vector3(1.02, 0.36, -0.38),
	Vector3(1.0, 0.62, -0.32),
	Vector3(0.92, 0.82, -0.1),
	Vector3(0.82, 0.9, 0.12),
	Vector3(0.72, 0.86, 0.28),
]
const HORN_RINGS := 44
const HORN_SIDES := 14


# Each horn: thick at the root, rising and sweeping BACK, then hooking FORWARD at the tip (a crescent seen from the
# side), flaring a little outward (a crescent from the front too). Smooth: the runes are carved by the shader.
# COLOR.r: 0 her right horn, 1 her left.
static func _horns_mesh() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	var b := K.Bag.new()
	b.use(["head"])
	for side: float in [-1.0, 1.0]:
		var pts := []
		for p: Vector3 in HORN_PTS:
			pts.append(Vector3(p.x * side, p.y, p.z))
		var path := K.spline(pts, HORN_RINGS - 1)
		var fr := K.frames(path, Vector3.BACK)
		var rings := []
		for i in path.size():
			var t := float(i) / (path.size() - 1)
			var r := 0.3 * pow(1.0 - t, 0.85) + 0.014
			var ring := []
			for j in HORN_SIDES:
				var a := TAU * j / HORN_SIDES
				ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) * 1.06 + (fr[i][1] as Vector3) * sin(a) * 0.94) * r)
			rings.append(ring)
		b.group()
		b.paint(Color(0.5 + 0.5 * side, 0, 0, 1), 0.0)
		b.tube(rings, true, [], true)
	_cache["horns"] = b.commit_rigid()
	return _cache["horns"]


# Faint smoke off the horn tips (unit frame).
static func _horn_smoke_mesh() -> ArrayMesh:
	if _cache.has("horn_smoke"):
		return _cache["horn_smoke"]
	var specs := []
	for side: float in [-1.0, 1.0]:
		var tip: Vector3 = HORN_PTS[HORN_PTS.size() - 1]
		specs.append([Vector3(tip.x * side, tip.y - 0.05, tip.z), 0.4, 2.2, 0.3 + 0.4 * side, 0.6, 1.0, 0.0, 8, {}])
	_cache["horn_smoke"] = _ribbons(specs, false)
	return _cache["horn_smoke"]


static func _horn_mat() -> ShaderMaterial:
	return K.material("skunk_horns", HORN_SHADER, {"horn_col": Color(HORN), "horn_dark": Color(HORN_DARK), "rune_col": Color(RUNE)})


const HORN_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 horn_col;
uniform vec3 horn_dark;
uniform vec3 rune_col;
varying vec2 hu;
varying vec3 mn;
varying vec3 mp;
varying float hside;
""" + NOISE_GLSL + """
float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

void vertex() {
	hu = UV2;
	mn = NORMAL;
	mp = VERTEX;
	hside = COLOR.r * 2.0 - 1.0;
}

void fragment() {
	float t = hu.x;
	float a = hu.y;
	// dark teal, a little lighter toward the tip, a fine grain along the horn
	float grain = n3(vec3(t * 60.0, a * 9.0, hside * 5.0));
	vec3 base = mix(horn_dark, horn_col, 0.35 + 0.45 * smoothstep(0.0, 1.0, t) + 0.12 * grain);
	// carved runes: angular glyphs (a stem and two or three strokes), one to a cell, on the outer and front faces
	vec2 cell = vec2(t * 6.0, a * 5.0);
	vec2 id = floor(cell);
	vec2 f = fract(cell) - 0.5;
	uvec2 ui = uvec2(ivec2(id) + ivec2(64, 64 + int(hside * 20.0)));
	uint h = ui.x * 2654435761u ^ ui.y * 2246822519u;
	h = (h ^ (h >> 15u)) * 2221713035u;
	h ^= h >> 13u;
	float d = seg(f, vec2(0.0, -0.36), vec2(0.0, 0.36));
	if ((h & 1u) != 0u) { d = min(d, seg(f, vec2(0.0, 0.36), vec2(0.26, 0.12))); }
	if ((h & 2u) != 0u) { d = min(d, seg(f, vec2(0.0, 0.08), vec2(0.26, -0.16))); }
	if ((h & 4u) != 0u) { d = min(d, seg(f, vec2(0.0, 0.36), vec2(-0.26, 0.12))); }
	if ((h & 8u) != 0u) { d = min(d, seg(f, vec2(0.0, -0.1), vec2(-0.26, 0.14))); }
	if ((h & 16u) != 0u) { d = min(d, seg(f, vec2(-0.22, -0.3), vec2(0.22, 0.3))); }
	if ((h & 30u) == 0u) { d = min(d, seg(f, vec2(0.0, 0.0), vec2(0.24, 0.24))); }
	float px = max(fwidth(cell.x), fwidth(cell.y));
	float rune = 1.0 - smoothstep(0.045, 0.045 + px * 1.5, d);
	vec3 n = normalize(mn);
	float face = clamp(n.x * hside * 1.2 + n.z * 0.8 + 0.2, 0.0, 1.0);
	float keep = step(0.55, fract(float(h >> 8u) / 256.0));
	rune *= smoothstep(0.3, 0.6, face) * keep;
	rune *= smoothstep(0.04, 0.1, t) * (1.0 - smoothstep(0.84, 0.92, t)) * (1.0 - smoothstep(0.3, 0.6, px));
	// the carving: a dark groove round each glowing line
	float groove = (1.0 - smoothstep(0.045, 0.1 + px, d)) * keep;
	float pulse = 0.85 + 0.3 * n3(vec3(TIME * 0.8, id.x * 0.7, hside));
	base *= 1.0 - 0.45 * groove * smoothstep(0.3, 0.6, face);
	ALBEDO = pow(max(mix(base, rune_col, rune * 0.5), vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.32 + 0.12 * grain;
	SPECULAR = 0.55;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = pow(rune_col, vec3(2.2)) * (rune * 2.2 * pulse + fres * 0.1 + 0.012);
}
"""


# Her crown, fitted to whatever head the hull (head-bone space points) describes: one unit of the horns' frame is the
# head's half-width, seated on the top middle of it.
static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "SkunkDivaHorns"
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for p in hull_pts:
		lo = lo.min(p)
		hi = hi.max(p)
	var top: Vector3
	var w: float
	if hull_pts.is_empty():
		top = K.space("head") * Vector3(0, 2.155, 0.02)
		w = 0.12
	else:
		top = Vector3((lo.x + hi.x) * 0.5, hi.y, (lo.z + hi.z) * 0.5)
		w = maxf((hi.x - lo.x) * 0.5, 0.02)
	var xf := Transform3D(K.space("head").basis.orthonormalized().scaled(Vector3.ONE * w), top)
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = _horns_mesh()
	mi.material_override = _horn_mat()
	mi.transform = xf
	n.add_child(mi)
	var sm := MeshInstance3D.new()
	sm.name = "HornSmoke"
	sm.mesh = _horn_smoke_mesh()
	sm.material_override = _ghost_mat(false)
	sm.transform = xf
	sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sm.extra_cull_margin = 0.5
	n.add_child(sm)
	return n
