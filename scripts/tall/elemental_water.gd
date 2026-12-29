# The Water Elemental (demon; the four Elementals vs the Four Seasons, Dec 8: Ted's pick). An ORIGINAL design (the SDXL
# pictures in tools/previews/concepts/beasts/elem_water_* were mood only): a deep-sea demon of living water, menacing
# and a little silly.
#   - a build of its own (mixable since Dec 17: Characters.TALL_FIGURE "man", so its head, upper and lower go with any man's; tried on the plain men's body), shaped on the tall men's figure
#     (tall_figure_m.gd, M: its torso, arms, legs and joins, so every joint bends as theirs do) and made lean and
#     long-backed by elemental_water_head.gd's bulk(): a V from broad lats to a narrow waist, a forward hunch, strong
#     forearms;
#   - its skin is water: dark teal, glassy and wet (clearcoat, a bright fresnel rim), with depth faked inside it (murk
#     and caustic light seen through the surface along the view ray, bubbles drifting up inside), water running down
#     its surface, and rows of glowing photophores down its flanks, arms and legs (as deep-sea fish have);
#   - a window in its chest: a glass lens over a shallow socket rimmed with coral, the glowing cyan core in it, three
#     bubbles rising past it and a small golden fish swimming round it (moved in the vertex shader: P_FISH, P_BUBBLE);
#   - fins: a fan on the back of each forearm and the outside of each calf (spiny rays, a see-through membrane between
#     that ripples: the VEIL material), webbed hands with long clawed fingers, webbed three-toed feet with a heel spur;
#   - wings: demon_wings.gd's wings made fins (glassy rays, a rippling see-through membrane), tagged for wing_motion;
#   - the head, its jaw, gill fans, tendrils and coral horns: elemental_water_head.gd;
#   - water dripping off him now and then (Ted, Dec 10): drops swell at his fingertips, fin and ribbon ends and chin,
#     fall and ring on the ground (drip_fx.gd: one MultiMesh a slot, moved by a script, no particles).
# Model space at rest (tall_kit.gd), skinned by the Bag. Two shaders: SHADER (everything solid) and VEIL (fins, webs,
# the window's glass); everything moves from TIME, no particles, no instance uniforms.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const WH = preload("res://scripts/tall/elemental_water_head.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")
const DripFx = preload("res://scripts/tall/drip_fx.gd")
const DT = preload("res://scripts/tall/demon_tail.gd")

const MOUTH_ROLES := ["demon"]
const NAME := "ElementalWater"
const LABEL := "Water Elemental"
const ROLE := "demon"
const CROWN := "horns_coral"
const CROWN_LABEL := "Coral horns"
const PALETTE := WH.PALETTE

const P_BODY := WH.P_BODY
const P_SPINE := WH.P_SPINE
const P_CLAW := WH.P_CLAW
const P_CORE := WH.P_CORE
const P_FISH := WH.P_FISH
const P_BUBBLE := WH.P_BUBBLE
const P_RIM := WH.P_RIM
const V_FIN := WH.V_FIN
const V_WEB := WH.V_WEB
const V_LENS := WH.V_LENS

# The chest's window (model space at rest): the lens's half width and height round (0, CORE_Y), the fish's orbit.
const LENS_W := WH.CORE_W + 0.012
const LENS_H := WH.CORE_H + 0.012
const FISH_RX := 0.043
const FISH_RY := 0.057

static var _cache := {}


# ---------------- the pieces Characters asks for ----------------

# Sara, Dec 13: "All demons should have tails." An eel's tail of the same glassy water, a fin along its top and a fish's fluke on its end.
const DEMON_TAIL := {
	"pts": [Vector3(0, 1.18, -0.12), Vector3(0, 1.15, -0.22), Vector3(-0.02, 1.06, -0.34), Vector3(-0.06, 0.92, -0.45), Vector3(-0.13, 0.81, -0.53), Vector3(-0.21, 0.77, -0.58), Vector3(-0.28, 0.81, -0.59), Vector3(-0.32, 0.9, -0.56)],
	"r": [[0.0, 0.034], [1.0, 0.01]],
	"flat": 0.7,
	"sides": 9,
	"n": 40,
	"part": DT.P_GLOSS,
	"col": "#11586a",
	"col2": "#2aaab0",
	"grad": [0.3, 1.0],
	"under": "#2aaab0",
	"fin": [0.3, 0.92, 0.04, "#2a8f92", DT.P_GLOSS, 0.12],
	"tip": ["fluke", 0.1, "#2aaab0", DT.P_GLOSS, 0.15],
}


static func add(sk: Skeleton3D, slot: String, role: String, _skin_hex: String) -> void:
	var tail := DT.Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	var m := material()
	var v := veil()
	match slot:
		"head":
			var hm := m
			if role in MOUTH_ROLES:
				# (its own copy, so no one else's maw glows with its)
				hm = _own(m)
				MouthRig.mouth_material(sk, hm)
			K.put(sk, "Water_Head", WH.head_mesh(), hm).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			K.put(sk, "Water_HeadShadow", WH.shadow_mesh(), m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			K.put(sk, "Water_HeadBits", WH.bits_mesh(), hm).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			K.put(sk, "Water_Gills", WH.veil_mesh(), v).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var jaw := K.hang(sk, "head", "WaterJaw", WH.jaw_mesh(), hm).get_child(0) as MeshInstance3D
			if role in MOUTH_ROLES:
				MouthRig.hinge_jaw(sk, jaw, WH.JAW_HINGE, WH.JAW_OPEN)
			jaw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			DripFx.attach(sk, "WaterDrips_head", [[_chin_drip(), jaw]], 1, Vector2(3.0, 6.5))
		"upper":
			K.put(sk, "Water_Upper", _upper_mesh(), m)
			K.put(sk, "Water_UpperFins", _upper_veil(), v).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			DripFx.attach(sk, "WaterDrips_upper", _upper_drips(), 2, Vector2(0.9, 2.4))
		"lower":
			DT.put(sk, "Water_Tail", DEMON_TAIL, tail)
			K.put(sk, "Water_Lower", _lower_mesh(), m)
			K.put(sk, "Water_LowerFins", _lower_veil(), v).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			DripFx.attach(sk, "WaterDrips_lower", _lower_drips(), 3, Vector2(1.1, 2.8))


# ---------------- water dripping off him (Ted, Dec 10, T12: drip_fx.gd draws and moves the drops) ----------------

# Where drops form, at rest in model space, each with the bones it rides (the figure's own rule there, so it moves with
# the skin under it): the tip of each finger, just behind the claw (they hang down a little), and the longest rays of
# each forearm's fin; the free end of each hip ribbon and the calf fins' longest rays; under his chin (on the jaw, so it
# goes with the jaw). A node a slot, each its own gap: about one drop every 1.6 s from his hands, 2 s from his legs,
# 5 s from his chin.
static func _upper_drips() -> Array:
	var out := []
	for side: float in [-1.0, 1.0]:
		for f in 4:
			var pts := _finger_pts(side, f)
			var last: Vector3 = pts[pts.size() - 1]
			var dir: Vector3 = (last - (pts[pts.size() - 2] as Vector3)).normalized()
			var p := last + dir * 0.008 + Vector3.DOWN * 0.008
			out.append([WH.bulk(p), M.body_weights(p)])
		var fin := _arm_fin(side)
		for k in [3, 5]:
			var tip: Vector3 = fin[k][2]
			out.append([tip, M.body_weights(tip)])
	return out


static func _lower_drips() -> Array:
	var out := []
	for side: float in [-1.0, 1.0]:
		for k in RIBBONS.size():
			var r: Array = RIBBONS[k]
			var p := _leg_pt(side, 1.0 - float(r[1]), float(r[0]) + 0.12 * (1.0 if k % 2 == 0 else -1.0), 0.017)
			out.append([p, M.body_weights(p)])
		var fin := _calf_fin(side)
		for k in [2, 4]:
			var tip: Vector3 = fin[k][2]
			out.append([tip, M.body_weights(tip)])
	return out


static func _chin_drip() -> Vector3:
	return WH.HEAD_C + WH.JAW_C + WH._jaw_r(Vector3(0.0, -0.62, 0.78).normalized())


static func hull() -> PackedVector3Array:
	return WH.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return WH.crown(hull_pts, material())


# Fin wings: demon_wings.gd's mesh (tagged for wing_motion by the rig), glassy rays and a rippling see-through membrane.
static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mats := _wing_materials()
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(0.12 * side, 1.7, -0.155)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Wing"
		mi.mesh = DemonWings.mesh(side)
		mi.scale = Vector3.ONE * 0.84
		mi.set_surface_override_material(0, mats[0])
		mi.set_surface_override_material(1, mats[1])
		wing.add_child(mi)
	return n


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# The bag's mesh with its first `count` points (all if -1) moved through WH.bulk (his build), skinned as they were
# where the figure put them; normals from the moved shape, rest normals in CUSTOM1.
static func _bulked(b, count := -1) -> ArrayMesh:
	var n: int = b.v.size() if count < 0 else count
	var m0: ArrayMesh = b.commit()
	for i in n:
		b.v[i] = WH.bulk(b.v[i])
	var a0 := m0.surface_get_arrays(0)
	var a1 := (b.commit() as ArrayMesh).surface_get_arrays(0)
	a1[Mesh.ARRAY_BONES] = a0[Mesh.ARRAY_BONES]
	a1[Mesh.ARRAY_WEIGHTS] = a0[Mesh.ARRAY_WEIGHTS]
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a1, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return WH.finish(out)


# A claw along the points: thick at the root, hooked, to a point (UV.y along it).
static func _claw(b, pts: Array, r: float) -> void:
	var path := K.spline(pts, 8)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_CLAW)
	b.round_tube(path, Vector3.UP, 8, func(t: float) -> float: return r * (1.0 - pow(t, 1.2) * 0.95))


# A long finger (or toe) along the points, knuckled, its claw carried on from its end.
static func _finger(b, pts: Array, r: float, claw_len: float, curl: Vector3) -> void:
	var path := K.spline(pts, 9)
	var cnt := path.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BODY)
	b.round_tube(path, Vector3.UP, 8, func(t: float) -> float:
		return r * (1.0 - 0.3 * t) * (1.0 + 0.1 * g(t - 0.38, 0.06) + 0.08 * g(t - 0.72, 0.05)))
	var last: Vector3 = path[cnt - 1]
	var dir: Vector3 = (last - (path[cnt - 2] as Vector3)).normalized()
	_claw(b, [last - dir * r * 0.8, last + dir * claw_len * 0.5 + curl * claw_len * 0.1, last + dir * claw_len * 0.85 + curl * claw_len * 0.5], r * 0.78)


# Rays of a fin: [root, mid, tip] each; round tubes thinning to a point (UV.y along).
static func _fan_rays(b, rays: Array, r0: float) -> void:
	b.paint(Color(1, 1, 1, 1), P_SPINE)
	for r: Array in rays:
		var path := K.spline([r[0], r[1], r[2]], 7)
		b.group()
		b.round_tube(path, Vector3.UP, 5, func(t: float) -> float: return lerpf(r0, r0 * 0.25, t), true)


# The membrane between a fin's rays (the veil): from the roots to the tips, its edge sagging back between two rays.
# UV.x along from the root (0..1), UV.y across the rays (0..1).
static func _fan_web(b, rays: Array, outv: Vector3) -> void:
	var nu := 7
	var paths := []
	for r: Array in rays:
		paths.append(K.spline([r[0], r[1], r[2]], nu))
	var rows := []
	var uvs := []
	for i in nu + 1:
		var t := float(i) / nu
		var row := []
		var urow := []
		for k in rays.size():
			row.append(paths[k][i])
			urow.append(Vector2(t, float(k) / (rays.size() - 1)))
			if k < rays.size() - 1:
				var sag := 1.0 - 0.3 * smoothstep(0.4, 1.0, t)
				var root_mid: Vector3 = ((paths[k][0] as Vector3) + (paths[k + 1][0] as Vector3)) * 0.5
				var mid: Vector3 = ((paths[k][i] as Vector3) + (paths[k + 1][i] as Vector3)) * 0.5
				row.append(root_mid.lerp(mid, sag))
				urow.append(Vector2(t * sag, (k + 0.5) / (rays.size() - 1)))
		rows.append(row)
		uvs.append(urow)
	b.group()
	b.grid(rows, func(_p: Vector3) -> Vector3: return outv, false, uvs)


# A web between two paths (fingers, toes), up to `reach` of their length, its free edge sagging toward the roots.
static func _web(b, pa: Array, pb: Array, reach: float, drop: Vector3) -> void:
	var nu := 6
	var nv := 6
	var rows := []
	var uvs := []
	for i in nu + 1:
		var t := float(i) / nu
		var row := []
		var urow := []
		for j in nv + 1:
			var s := float(j) / nv
			var tm := reach * (1.0 - 0.45 * sin(PI * s)) * t
			var a := _along(pa, tm)
			var c := _along(pb, tm)
			row.append(a.lerp(c, s) + drop * sin(PI * s) * t)
			urow.append(Vector2(t, s))
		rows.append(row)
		uvs.append(urow)
	b.group()
	b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3.UP, false, uvs)


static func _along(path: Array, t: float) -> Vector3:
	var f := clampf(t, 0.0, 1.0) * (path.size() - 1)
	var i := mini(int(f), path.size() - 2)
	return (path[i] as Vector3).lerp(path[i + 1], f - i)


# ---------------- the upper body ----------------

static func _upper_mesh() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BODY)
	M.torso(b, 64, 0.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_BODY)
		M.arm(b, side, -1.0, 24)
		_hand(b, side)
	var n := b.v.size()
	# on the bulked body: the forearms' fin rays and the chest's window (rim, core, fish, bubbles)
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		_fan_rays(b, _arm_fin(side), 0.0042)
	_window(b)
	_cache["upper"] = _bulked(b, n)
	return _cache["upper"]


# The forearm's fin (his left +1): rays from the back of the forearm (top-back, hanging: the outside-back), raked back
# toward the elbow but never past it, longest at the elbow end. [root, mid, tip], on the bulked arm.
static func _arm_fin(side: float) -> Array:
	var key := "armfin%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var out := []
	for k in 6:
		var t := float(k) / 5.0
		var x := lerpf(0.925, 0.72, t)
		var phi := -0.85
		var root := WH.bulk(M.arm_point(side, x, phi, -0.004))
		var nrm := (WH.bulk(M.arm_point(side, x, phi, 0.02)) - WH.bulk(M.arm_point(side, x, phi, 0.0))).normalized()
		var ln := lerpf(0.032, 0.088, pow(t, 0.8))
		var dir := (nrm + Vector3(-side, 0.0, 0.0) * lerpf(0.35, 0.75, t)).normalized()
		var tip := root + dir * ln
		if absf(tip.x) < 0.675:
			tip.x = 0.675 * side
		var mid := root.lerp(tip, 0.5) + Vector3(-side * 0.006, 0.0, 0.0)
		out.append([root, mid, tip])
	_cache[key] = out
	return out


# A long webbed hand, palm down (the rest pose): a slender palm, three long fingers curling down a little and a thumb
# forward, each ending in a hooked claw; the webs between are the veil's (_upper_veil).
static func _finger_pts(side: float, f: int) -> Array:
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.004
	var y0 := M.ARM_Y
	if f == 3:
		return [Vector3(0.988 * side, y0 - 0.006, z0 + 0.03), Vector3(1.032 * side, y0 - 0.013, z0 + 0.058),
				Vector3(1.072 * side, y0 - 0.026, z0 + 0.07)]
	var z := z0 + lerpf(0.025, -0.025, f / 2.0)
	var len: float = [0.118, 0.13, 0.112][f]
	var x0 := 1.088
	return [Vector3(x0 * side, y0 - 0.002, z), Vector3((x0 + len * 0.4) * side, y0 - 0.006, z0 + (z - z0) * 1.25),
			Vector3((x0 + len * 0.75) * side, y0 - 0.017, z0 + (z - z0) * 1.45), Vector3((x0 + len) * side, y0 - 0.034, z0 + (z - z0) * 1.55)]


static func _hand(b, side: float) -> void:
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.004
	var y0 := M.ARM_Y
	var rings := []
	for i in 8:
		var t := float(i) / 7.0
		var x := lerpf(0.972, 1.094, t)
		var hw := lerpf(0.036, 0.04, smoothstep(0.0, 0.45, t)) - 0.004 * smoothstep(0.85, 1.0, t)
		var hh := lerpf(0.027, 0.016, smoothstep(0.0, 0.7, t))
		var ring := []
		for j in 16:
			var a := TAU * j / 16.0
			var up := sin(a)
			ring.append(Vector3(x * side, y0 + up * (hh + 0.0025 * g(t - 0.86, 0.1) * maxf(up, 0.0)) - 0.002, z0 + cos(a) * hw))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BODY)
	b.tube(rings, false)
	b.group()
	b.blob(Vector3(1.092 * side, y0 - 0.003, z0), 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.012, 0.015, 0.038))
	for f in 4:
		_finger(b, _finger_pts(side, f), 0.0098 if f < 3 else 0.0115, 0.034 if f < 3 else 0.028, Vector3.DOWN)


# The window in his chest: a coral lip round the socket, the core in it, a fish and three bubbles (moved in the
# vertex shader round FISH_O and up past the core).
static func _rim_pt(a: float, d := 0.0) -> Vector3:
	var x := cos(a) * LENS_W
	var y := WH.CORE_Y + sin(a) * LENS_H
	var p := WH.bulk(M.torso_front(y, x, 0.0))
	var n := (WH.bulk(M.torso_front(y, x, 0.01)) - p).normalized()
	return p + n * d


static func fish_o() -> Vector3:
	return Vector3(0.0, WH.CORE_Y, WH._floor_z() + 0.021)


static func _window(b) -> void:
	# the lip: a knobbly coral ring
	var path := []
	for i in 48:
		path.append(_rim_pt(TAU * i / 48.0, 0.002))
	path.append(path[0])
	b.group()
	b.paint(Color(1, 1, 1, 1), P_RIM)
	var cnt := path.size()
	b.sweep(path, Vector3.BACK, 8, func(i: int, j: int) -> Vector2:
		var a := TAU * j / 8.0
		var r := 0.0085 * (1.0 + 0.22 * pow(absf(sin(float(i) * PI * 12.0 / (cnt - 1))), 3.0))
		return Vector2(cos(a), sin(a)) * r, false)
	# the core: a glowing teardrop, point up
	var fz := WH._floor_z()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_CORE)
	b.blob(Vector3(0.0, WH.CORE_Y - 0.006, fz + 0.01), 14, 20, func(d: Vector3) -> Vector3:
		var k := 1.0 - 0.45 * smoothstep(-0.3, 1.0, d.y)
		return Vector3(d.x * 0.024 * k, d.y * 0.034 + 0.006 * maxf(d.y, 0.0), d.z * 0.019 * k))
	# the fish, built where it is at the start of its orbit (on his left, heading up): nose up, flat sides to the
	# front and back (seen side-on through the glass), a forked tail, a little top fin
	var o := fish_o()
	var c := o + Vector3(FISH_RX, 0.0, 0.0)
	var fp := []
	for i in 13:
		var t := float(i) / 12.0
		fp.append(c + Vector3(0.0, lerpf(0.016, -0.013, t), 0.0))
	var fcnt := fp.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_FISH)
	var base: int = b.v.size()
	b.sweep(fp, Vector3.RIGHT, 10, func(i: int, j: int) -> Vector2:
		var t := float(i) / (fcnt - 1)
		var a := TAU * j / 10.0
		var h := 0.0082 * pow(sin(PI * clampf(0.05 + t * 0.92, 0.0, 1.0)), 0.7) * (1.0 - 0.45 * smoothstep(0.55, 1.0, t)) + 0.0006
		var w := 0.0042 * pow(sin(PI * clampf(0.05 + t * 0.92, 0.0, 1.0)), 0.8) + 0.0004
		return Vector2(cos(a) * w, sin(a) * h), true)
	# its tail: two lobes fanning out behind (thin)
	var tail_root: Vector3 = fp[fcnt - 1] + Vector3(0.0, 0.002, 0.0)
	var tp := []
	for i in 7:
		var t := float(i) / 6.0
		tp.append(tail_root + Vector3(0.0, -0.013 * t, 0.0))
	b.sweep(tp, Vector3.RIGHT, 6, func(i: int, j: int) -> Vector2:
		var t := float(i) / 6.0
		var a := TAU * j / 6.0
		var h := 0.0015 + 0.0085 * t * (1.0 - 0.35 * smoothstep(0.7, 1.0, t) * (1.0 - absf(sin(a))))
		return Vector2(cos(a) * 0.0009, sin(a) * h), true)
	# its back fin (toward his outside)
	var dp := [c + Vector3(0.007, 0.004, 0.0), c + Vector3(0.011, -0.002, 0.0), c + Vector3(0.0095, -0.008, 0.0)]
	b.round_tube(K.spline(dp, 4), Vector3.BACK, 5, func(t: float) -> float: return 0.0022 * (1.0 - 0.7 * t), true)
	# along (UV.y) for every fish vertex: 0 the nose .. 1 the tail's end
	for i in range(base, b.v.size()):
		var t := clampf((c.y + 0.016 - b.v[i].y) / 0.042, 0.0, 1.0)
		b.uv[i] = Vector2(b.uv[i].x, t)
	# three bubbles rising past the core (their offset from their middle in UV / UV2.x, their phase in UV2.y)
	b.paint(Color(1, 1, 1, 1), P_BUBBLE)
	for k in 3:
		var bc := Vector3([-0.016, 0.012, 0.024][k], WH.CORE_Y, fz + 0.028)
		var r: float = [0.0062, 0.0048, 0.0072][k]
		var b0: int = b.v.size()
		b.group()
		b.blob(bc, 6, 10, func(d: Vector3) -> Vector3: return d * r)
		for i in range(b0, b.v.size()):
			var off: Vector3 = b.v[i] - bc
			b.uv[i] = Vector2(off.x, off.y)
			b.uv2[i] = Vector2(off.z, k * 0.333 + 0.1)


# The see-through parts of the upper body: the forearm fins' membranes, the hands' webs, the window's glass.
static func _upper_veil() -> ArrayMesh:
	if _cache.has("upper_veil"):
		return _cache["upper_veil"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.paint(Color(1, 1, 1, 1), V_FIN)
		_fan_web(b, _arm_fin(side), Vector3(0.0, 0.0, -1.0))
		b.paint(Color(1, 1, 1, 1), V_WEB)
		var paths := []
		for f in 4:
			paths.append(K.spline(_finger_pts(side, f), 9))
		for f in 2:
			_web(b, paths[f], paths[f + 1], 0.62, Vector3(0.0, -0.003, 0.0))
		_web(b, paths[3], paths[0], 0.75, Vector3(0.0, -0.002, 0.0))
	# the glass over the window: a low dome from the rim, its top a hand's breadth out from the socket's floor
	b.paint(Color(1, 1, 1, 1), V_LENS)
	var top_z := WH._floor_z() + 0.047
	var rows := []
	for i in 9:
		var r := 1.0 - float(i) / 8.0
		var row := []
		for j in 40:
			var a := TAU * j / 40.0
			var rim := _rim_pt(a, 0.004)
			var p := Vector3(rim.x * r, WH.CORE_Y + (rim.y - WH.CORE_Y) * r, 0.0)
			p.z = lerpf(rim.z, top_z, sqrt(maxf(1.0 - r * r, 0.0)))
			row.append(p)
		rows.append(row)
	var lc := Vector3(0.0, WH.CORE_Y, WH._floor_z() - 0.05)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3: return p - lc, true)
	_cache["upper_veil"] = WH.finish(b.commit())
	return _cache["upper_veil"]


# ---------------- the lower body ----------------

const P_RIBBON := 13.0       # the hips' water ribbons: UV2.x along (0 root .. 1 tip), UV2.y its own phase

static func _lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_BODY)
		_leg(b, side)
		_foot(b, side)
		_fan_rays(b, _calf_fin(side), 0.0045)
		_ribbons(b, side)
	_cache["lower"] = _bulked(b)
	return _cache["lower"]


# How far his muscles stand off the figure's plain leg at height y, `a` round it (0 front, + toward his outside, PI
# behind): the quadriceps (the outer sweep, the front, the teardrop over the knee's inside), the groove down the outside,
# the hamstrings and the seam between them, the calf's two heads (the inner one lower), the shin muscle, the Achilles.
static func _ga(a: float, a0: float, s: float) -> float:
	var da := wrapf(a - a0, -PI, PI)
	return exp(-(da / s) * (da / s))


static func _muscle(y: float, a: float) -> float:
	var m := 0.0
	m += 0.006 * g(y - 0.82, 0.08) * _ga(a, 0.95, 0.55)
	m += 0.0045 * g(y - 0.84, 0.09) * _ga(a, 0.0, 0.45)
	m += 0.0075 * g(y - 0.69, 0.045) * _ga(a, -0.75, 0.5)
	m -= 0.0035 * smoothstep(0.66, 0.74, y) * _ga(a, 1.75, 0.22)
	m += 0.005 * g(y - 0.8, 0.08) * _ga(a, PI, 0.6)
	m -= 0.0022 * g(y - 0.78, 0.1) * _ga(a, PI, 0.13)
	m -= 0.003 * g(y - 0.83, 0.1) * _ga(a, -1.55, 0.35)
	m += 0.0062 * g(y - 0.43, 0.06) * _ga(a, -2.45, 0.5)
	m += 0.0048 * g(y - 0.47, 0.055) * _ga(a, 2.35, 0.45)
	m -= 0.0026 * g(y - 0.46, 0.07) * _ga(a, PI, 0.14)
	m += 0.003 * g(y - 0.4, 0.08) * _ga(a, 0.55, 0.35)
	m -= 0.003 * smoothstep(0.34, 0.24, y) * smoothstep(0.17, 0.22, y) * _ga(a, PI, 0.6)
	# (none up where the hips take over, so the leg still slips into the torso as the figure's does)
	return 1.4 * m * smoothstep(0.99, 0.9, y)


# A point on (or d off) his contoured leg.
static func _leg_pt(side: float, y: float, a: float, d := 0.0) -> Vector3:
	var p := M.leg_point(side, y, a)
	var c := M.leg_center(side, y)
	var h := Vector3(p.x - c.x, 0.0, p.z - c.z)
	var o := h.normalized()
	# its top drawn in a little, so it slips into the hips at a shallow angle (no ledge where it leaves them)
	return p - h * 0.09 * smoothstep(1.0, 1.2, y) + o * (_muscle(y, a) + d)


# The leg: the figure's, its rings closer (so the muscles read), 24 round.
static func _leg(b, side: float) -> void:
	var rings := []
	var y := M.LEG_TOP
	while true:
		var ring := []
		for j in 24:
			ring.append(_leg_pt(side, y, TAU * j / 24.0))
		rings.append(ring)
		if y <= 0.1:
			break
		y = maxf(y - (0.04 if y > 1.0 else 0.024), 0.1)
	b.tube(rings, true)


# Ribbons of water hanging from his hips over the outside and back of each thigh (none in front, where the thigh folds
# up into the hip): rooted inside the skin at the hips' edge, lying a little off the thigh and swaying outward (the vertex
# shader), so they move with the thigh under them and never into it. They break up his outline and hide the line where
# the hips meet the legs at the sides and back.
const RIBBONS := [[0.7, 0.25, 0.028], [1.4, 0.33, 0.032], [2.1, 0.31, 0.031], [2.75, 0.27, 0.028], [-2.75, 0.23, 0.026]]   # [round the leg, length, width]


static func _ribbons(b, side: float) -> void:
	b.paint(Color(1, 1, 1, 1), P_RIBBON)
	for k in RIBBONS.size():
		var r: Array = RIBBONS[k]
		var a0: float = r[0]
		var ln: float = r[1]
		var w0: float = r[2]
		var path := []
		for i in 10:
			var t := float(i) / 9.0
			var y := 1.0 - ln * t
			var a := a0 + 0.12 * t * (1.0 if k % 2 == 0 else -1.0)
			var d := lerpf(-0.004, 0.01, smoothstep(0.0, 0.35, t)) + 0.007 * t * t
			path.append(_leg_pt(side, y, a, d))
		var c0 := M.leg_center(side, 1.0)
		var p0: Vector3 = path[0]
		var up := Vector3(p0.x - c0.x, 0.0, p0.z - c0.z).normalized()
		b.group()
		var base: int = b.v.size()
		b.sweep(path, up, 8, func(i: int, j: int) -> Vector2:
			var t := float(i) / 9.0
			var w := (w0 * 0.75 + w0 * 0.45 * sin(PI * minf(t * 1.1, 1.0))) * (1.0 - 0.88 * smoothstep(0.65, 1.0, t))
			var th := 0.0036 * (1.0 - 0.55 * t)
			var an := TAU * j / 8.0
			return Vector2(cos(an) * w, sin(an) * th), true)
		var ph := float(k) * 1.7 + side * 0.9
		for i in range(base, b.v.size()):
			var t := float((i - base) / 8) / 9.0 if i - base < 80 else (0.0 if i == b.v.size() - 2 else 1.0)
			b.uv2[i] = Vector2(clampf(t, 0.0, 1.0), ph)
	b.paint(Color(1, 1, 1, 1), P_BODY)


# The calf's fin: on the outside-back of the calf, low (clear of the thigh when the knee folds), raked down and back.
static func _calf_fin(side: float) -> Array:
	var key := "calffin%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var out := []
	for k in 5:
		var t := float(k) / 4.0
		var y := lerpf(0.2, 0.45, t)
		var a := PI - 0.6
		var root := _leg_pt(side, y, a, -0.004)
		var nrm := (_leg_pt(side, y, a, 0.02) - _leg_pt(side, y, a, 0.0)).normalized()
		var ln := lerpf(0.036, 0.074, pow(t, 0.9))
		var dir := (nrm + Vector3(0.0, -0.45, -0.35)).normalized()
		var tip := root + dir * ln
		var mid := root.lerp(tip, 0.5) + Vector3(0.0, 0.006, 0.0)
		out.append([root, mid, tip])
	_cache[key] = out
	return out


# Three long splayed toes, webbed (the webs are the veil's), with hooked claws; a heel spur behind.
static func _toe_pts(side: float, k: int) -> Array:
	var x := M.HIP_X * side
	var u := float(k - 1)
	var spread := u * 0.34 * side
	var dir := Vector3(sin(spread), 0.0, cos(spread))
	var root := Vector3(x + u * 0.026 * side, 0.036, 0.085)
	var len := 0.105 - absf(u) * 0.016
	return [root, root + dir * len * 0.45 + Vector3(0, 0.004, 0), root + dir * len * 0.85 + Vector3(0, -0.006, 0),
			root + dir * len + Vector3(0, -0.012, 0)]


static func _foot(b, side: float) -> void:
	var x := M.HIP_X * side
	var path := K.spline([Vector3(x, 0.06, -0.1), Vector3(x, 0.066, -0.04), Vector3(x, 0.05, 0.04), Vector3(x, 0.036, 0.095)], 12)
	var n := path.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BODY)
	b.sweep(path, Vector3.UP, 14, func(i: int, j: int) -> Vector2:
		var t := float(i) / (n - 1)
		var w := 0.036 + 0.014 * smoothstep(0.2, 0.9, t)
		var h := lerpf(0.055, 0.03, smoothstep(0.2, 1.0, t))
		var a := TAU * j / 14.0
		var yy := sin(a) * h
		yy = maxf(yy, -((path[i] as Vector3).y - 0.004))
		var round_end := lerpf(0.6, 1.0, sqrt(smoothstep(0.0, 0.2, t)))
		return Vector2(cos(a) * w * round_end, yy), true)
	for k in 3:
		_finger(b, _toe_pts(side, k), 0.0135, 0.04, Vector3.DOWN)
	var spur := [Vector3(x, 0.055, -0.105), Vector3(x, 0.042, -0.135), Vector3(x, 0.02, -0.152), Vector3(x, 0.004, -0.15)]
	_claw(b, spur, 0.013)


static func _lower_veil() -> ArrayMesh:
	if _cache.has("lower_veil"):
		return _cache["lower_veil"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.paint(Color(1, 1, 1, 1), V_FIN)
		_fan_web(b, _calf_fin(side), Vector3(side, 0.0, 0.0))
		b.paint(Color(1, 1, 1, 1), V_WEB)
		for k in 2:
			_web(b, K.spline(_toe_pts(side, k), 9), K.spline(_toe_pts(side, k + 1), 9), 0.8, Vector3(0.0, -0.002, 0.0))
	_cache["lower_veil"] = WH.finish(b.commit())
	return _cache["lower_veil"]


# ---------------- the materials ----------------

# A material of one body's own, the same shader and values.
static func _own(shared: ShaderMaterial) -> ShaderMaterial:
	var own := ShaderMaterial.new()
	own.shader = shared.shader
	for u in shared.shader.get_shader_uniform_list():
		own.set_shader_parameter(u["name"], shared.get_shader_parameter(u["name"]))
	return own


static func _params() -> Dictionary:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	return params


static func _v3(p: Vector3) -> String:
	return "%.4f, %.4f, %.4f" % [p.x, p.y, p.z]


static func _code(src: String) -> String:
	return src.replace("$HC", _v3(WH.HEAD_C)).replace("$EX", "%.4f" % WH.EYE_X).replace("$EY", "%.4f" % WH.EYE_Y) \
			.replace("$ES", "%.4f" % WH.EYE_SLANT).replace("$MY", "%.4f" % WH.MOUTH_Y).replace("$MK", "%.4f" % WH.MOUTH_K) \
			.replace("$MW", "%.4f" % WH.MOUTH_W).replace("$FO", _v3(fish_o())).replace("$FRX", "%.4f" % FISH_RX) \
			.replace("$FRY", "%.4f" % FISH_RY).replace("$AY", "%.4f" % M.ARM_Y)


static func material() -> ShaderMaterial:
	return K.material("elemental_water", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(UNIFORMS + SHADER_V) + NOISE + _code(SHADER_F), _params())


static func veil() -> ShaderMaterial:
	return K.material("elemental_water_veil", _code(VEIL_HEAD + UNIFORMS + VEIL_V) + NOISE + VEIL_F, _params())


static func _wing_materials() -> Array:
	if not _cache.has("wing_mats"):
		var out := []
		for code in [WING_SKIN + UNIFORMS + WING_SKIN_V + NOISE + WING_SKIN_F, WING_BONE + UNIFORMS + WING_BONE_V + NOISE + WING_BONE_F]:
			var sh := Shader.new()
			sh.code = code
			var m := ShaderMaterial.new()
			m.shader = sh
			for k in _params():
				m.set_shader_parameter(k, _params()[k])
			out.append(m)
		_cache["wing_mats"] = out
	return _cache["wing_mats"]


const UNIFORMS := """
uniform vec3 deep_col; uniform vec3 water_col; uniform vec3 shallow_col; uniform vec3 foam_col;
uniform vec3 glow_col; uniform vec3 glow_hot_col; uniform vec3 claw_col; uniform vec3 tooth_col;
uniform vec3 coral_col; uniform vec3 coral_tip_col; uniform vec3 fish_col; uniform vec3 fish_hi_col;
uniform vec3 star_col; uniform vec3 maw_col;
"""

# Integer-hash noise and the water's helpers (placed after the uniforms and varyings).
const NOISE := """
uint hu(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v.x ^= v.x >> 16u; v.y ^= v.y >> 16u; v.z ^= v.z >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v.x ^ v.y ^ v.z;
}
float hi(ivec3 c) { return float(hu(uvec3(c)) & 16777215u) / 16777215.0; }
vec3 hv(ivec3 c) {
	uint h = hu(uvec3(c));
	return vec3(float(h & 1023u), float((h >> 10u) & 1023u), float((h >> 20u) & 1023u)) / 1023.0;
}
float n3(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hi(i), hi(i + ivec3(1, 0, 0)), f.x), mix(hi(i + ivec3(0, 1, 0)), hi(i + ivec3(1, 1, 0)), f.x), f.y),
			mix(mix(hi(i + ivec3(0, 0, 1)), hi(i + ivec3(1, 0, 1)), f.x), mix(hi(i + ivec3(0, 1, 1)), hi(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}
// round polyps scattered over coral (1 on one)
float polyps(vec3 q) {
	ivec3 i = ivec3(floor(q));
	vec3 o = 0.5 + (hv(i) - 0.5) * 0.4;
	float d = length(fract(q) - o);
	float fw = max(fwidth(d), 1e-3);
	return step(0.5, hi(i + ivec3(3, 1, 7))) * (1.0 - smoothstep(0.16 - fw, 0.24 + fw, d)) * (1.0 - smoothstep(0.2, 0.5, fw));
}
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
// caustic light: thin wavering lines where two drifting noise fields cross their middles (ridges), brightest where they
// meet
float ripple_light(vec3 p, float t) {
	float a = n3(p + vec3(0.0, -t * 0.35, t * 0.12));
	float b = n3(p * 1.37 + vec3(5.2, t * 0.27, -t * 0.2));
	float ra = 1.0 - abs(2.0 * a - 1.0);
	float rb = 1.0 - abs(2.0 * b - 1.0);
	float fw = max(fwidth(a) + fwidth(b), 1e-3);
	float k = 1.0 - smoothstep(0.1, 0.35, fw);
	return (pow(max(ra, 0.0), 14.0) + pow(max(rb, 0.0), 14.0) + 1.5 * pow(max(ra * rb, 0.0), 6.0)) * k;
}
// a bubble inside, seen along the view ray v from the surface point p: x its bright rim, y inside it
vec2 bubble(vec3 p, vec3 v, float t) {
	vec3 q = p * 15.0 + vec3(0.0, -t * 0.45, 0.0);
	ivec3 i = ivec3(floor(q));
	if (hi(i + ivec3(7, 3, 11)) < 0.93) { return vec2(0.0); }
	vec3 o = 0.5 + (hv(i) - 0.5) * 0.3;
	float r = 0.09 + 0.1 * hi(i + ivec3(1, 9, 4));
	float d = length(cross(o - fract(q), v)) / r;
	float fw = max(fwidth(d), 1e-3);
	float fade = 1.0 - smoothstep(0.3, 0.8, fw);
	float rim = smoothstep(0.62 - fw, 0.9, d) * (1.0 - smoothstep(1.0 - fw, 1.0 + fw, d));
	return vec2(rim, 1.0 - smoothstep(1.0 - fw, 1.0 + fw, d)) * fade;
}
"""

const SHADER_V := """
uniform float mouth_open = 0.0;   // (0 shut .. 1 the jaw dropped its widest: scripts/mouth_rig.gd, on its own copy)
varying vec3 rp;
varying vec3 rn;
varying float part;
varying vec3 vin;
varying vec2 u2;
varying vec4 vc;

const vec3 HEAD_C = vec3($HC);
const vec2 EYE = vec2($EX, $EY);
const float SLANT = $ES;
const float MOUTH_Y = $MY;
const float MOUTH_K = $MK;
const float MOUTH_W = $MW;
const vec3 FISH_O = vec3($FO);
const float FISH_RX = $FRX;
const float FISH_RY = $FRY;
const float ARM_Y = $AY;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	rn = CUSTOM1.xyz;
	u2 = UV2;
	vc = COLOR;
	vec3 dl = vec3(0.0);
	if (abs(part - 6.0) < 0.5) {
		// a tendril sways, more toward its tip, a wave running down it
		float t = UV2.x;
		float ph = UV2.y;
		float w = t * t;
		dl = vec3(sin(TIME * 1.3 + ph - t * 3.0) * 0.026, sin(TIME * 1.9 + ph * 1.7 - t * 4.0) * 0.008,
				cos(TIME * 1.05 + ph * 0.7 - t * 2.5) * 0.018) * w;
	} else if (abs(part - 13.0) < 0.5) {
		// a hip ribbon sways out from the thigh (never in toward it), a wave running down it, and flutters sideways
		float t = UV2.x;
		float ph = UV2.y;
		vec3 o = normalize(vec3(rp.x - sign(rp.x) * 0.13, 0.0, rp.z) + vec3(0.0001));
		vec3 sd = vec3(-o.z, 0.0, o.x);
		float w = t * t;
		dl = o * (0.5 + 0.5 * sin(TIME * 1.7 + ph - t * 3.2)) * 0.013 * w
				+ sd * sin(TIME * 1.2 + ph * 1.3 - t * 2.4) * 0.007 * w + vec3(0.0, 0.003 * w * sin(TIME * 2.1 + ph), 0.0);
	} else if (abs(part - 8.0) < 0.5) {
		// the fish swims round its orbit, its tail beating
		float a = TIME * 0.8;
		vec3 l = rp - FISH_O;
		vec2 lo = l.xy - vec2(FISH_RX, 0.0);
		float al = UV.y;
		lo.x += sin(TIME * 11.0 - al * 5.0) * 0.0028 * al * al;
		vec2 pos = vec2(FISH_RX * cos(a), FISH_RY * sin(a));
		vec2 T = normalize(vec2(-FISH_RX * sin(a), FISH_RY * cos(a)));
		vec2 N = vec2(T.y, -T.x);
		vec2 np = pos + N * lo.x + T * lo.y;
		dl = vec3(np, l.z + 0.002 * sin(TIME * 0.9)) - l;
		NORMAL = vec3(N * NORMAL.x + T * NORMAL.y, NORMAL.z);
	} else if (abs(part - 9.0) < 0.5) {
		// a bubble rises past the core, wobbling, born small and gone at the top
		vec3 off = vec3(UV, UV2.x);
		vec3 c = rp - off;
		float k = fract(TIME * 0.2 + UV2.y);
		float s = smoothstep(0.0, 0.15, k) * (1.0 - smoothstep(0.82, 1.0, k));
		vec3 nc = c + vec3(sin(TIME * 2.3 + UV2.y * 9.0) * 0.004, (k - 0.5) * 0.11, 0.0);
		dl = nc + off * s - rp;
	}
	VERTEX += dl;
	vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vin = normalize(VERTEX - cam);
}
"""

const SHADER_F := """
// glowing photophores in rows: down each flank, the outside of each leg, along the top of each arm (pulsing in waves)
float dots(float across, float along, float step_len) {
	float v = (fract(along / step_len) - 0.5) * step_len;
	float d = length(vec2(across, v));
	float fw = max(fwidth(d), 1e-4);
	return 1.0 - smoothstep(0.0032 - fw, 0.0055 + fw, d);
}
float photophores(vec3 p, out float along) {
	float ax = abs(p.x);
	float best = 0.0;
	along = 0.0;
	if (p.y > 1.04 && p.y < 1.74 && ax < 0.26) {
		float ang = atan(ax, p.z);
		float r = length(vec2(ax, p.z));
		best = max(best, dots((ang - 1.22) * r, p.y, 0.036) * smoothstep(1.04, 1.1, p.y));
		best = max(best, 0.8 * dots((ang - 0.86) * r, p.y + 0.018, 0.036) * smoothstep(1.16, 1.24, p.y) * smoothstep(1.5, 1.42, p.y));
		along = p.y;
	}
	if (p.y < 0.98 && p.y > 0.16) {
		float zc = mix(-0.06, 0.02, smoothstep(0.15, 0.61, p.y));
		float lx = ax - 0.142;
		float ang = atan(lx, p.z - zc);
		float r = length(vec2(lx, p.z - zc));
		best = max(best, dots((ang - 1.4) * r, p.y, 0.04));
		along = p.y;
	}
	if (ax > 0.34 && ax < 0.95 && p.y > 1.7) {
		float ang = atan(p.z + 0.01, p.y - ARM_Y);
		float r = length(vec2(p.z + 0.01, p.y - ARM_Y));
		best = max(best, dots((ang + 0.4) * r, ax, 0.04));
		along = 2.0 - ax;
	}
	return best;
}

// How clear the water is here: the forearms, hands, shins and feet run lighter and brighter (the body thins to
// clear water at its ends), the trunk deep and dark.
float clearness(vec3 p) {
	float ax = abs(p.x);
	return max(smoothstep(0.62, 1.02, ax) * step(1.6, p.y), smoothstep(0.5, 0.12, p.y));
}

// living water: depth seen through the surface along the view ray (murk, faint caustic light, a rare bubble), water
// running down it, a bright wet rim
vec3 water(vec3 p, vec3 v, float facing, float lightness, inout vec3 emit, inout float rough) {
	vec3 q1 = p + v * 0.03;
	vec3 q2 = p + v * 0.075;
	float m1 = n3(q1 * 13.0 + vec3(0.0, -TIME * 0.12, TIME * 0.03));
	float m2 = n3(q2 * 5.0 + vec3(TIME * 0.04, -TIME * 0.07, 0.0));
	float cl = clamp(clearness(p) + lightness, 0.0, 1.0);
	vec3 c = mix(deep_col, water_col, 0.15 + 0.55 * m2);
	c = mix(c, shallow_col, 0.22 * smoothstep(0.5, 0.85, m1) + 0.55 * cl);
	// caustic light, faint and in drifting patches, finer where the water is clear
	float patch = 0.5 + 0.5 * smoothstep(0.25, 0.6, n3(q2 * 3.0 + vec3(0.0, -TIME * 0.05, 1.7)));
	float ca = ripple_light(q1 * 16.0, TIME) * patch;
	vec2 bb = bubble(p + v * 0.025, v, TIME);
	float st = smoothstep(0.62, 0.92, n3(vec3(p.x * 70.0, p.y * 4.5 + TIME * 0.9, p.z * 70.0)));
	float fr = pow(max(1.0 - facing, 0.0), 2.5);
	c = mix(c, shallow_col * 1.2, st * 0.18);
	c = mix(c, foam_col * 0.85, bb.y * 0.12 + bb.x * 0.45);
	c = mix(c, mix(shallow_col, foam_col, 0.6), fr * (0.55 + 0.3 * cl));
	emit += lin(glow_col) * (ca * (0.07 + 0.2 * cl) + bb.x * 0.3 + cl * 0.05 * m1) + lin(shallow_col) * 0.04 * (1.0 - fr) * m2;
	rough = 0.3 + 0.07 * (1.0 - st);
	return c;
}

// A height on the surface turned into a bent normal (surface-gradient bump; no tangents needed).
vec3 bumped(vec3 n, vec3 pos, float h) {
	vec3 dpdx = dFdx(pos);
	vec3 dpdy = dFdy(pos);
	vec3 r1 = cross(dpdy, n);
	vec3 r2 = cross(n, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(det) * n - grad);
}

// The skin's relief: fine ripples running down it.
float relief(vec3 p) {
	float h = 0.0006 * n3(vec3(p.x * 90.0, p.y * 55.0 + TIME * 2.5, p.z * 90.0)) * smoothstep(0.4, 0.8, n3(p * 7.0 + vec3(0.0, TIME * 0.3, 0.0)));
	return h;
}

void fragment() {
	vec3 c = vec3(0.5);
	vec3 emit = vec3(0.0);
	float rough = 0.1;
	float spec = 0.6;
	float coat = 0.0;
	vec3 v = normalize(vin);
	// where the legs swing out, the crotch's skin is folded over (its triangles turn round): light it as a crease,
	// not as the bright edge-on rim a normal pointing away would give
	float crease = 0.0;
	if (dot(NORMAL, VIEW) < 0.0) {
		NORMAL = -NORMAL;
		crease = 1.0;
	}
	if (part < 0.5 || abs(part - 10.0) < 0.5 || abs(part - 6.0) < 0.5) {
		NORMAL = bumped(NORMAL, VERTEX, relief(rp));
	}
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	if (part < 0.5 || abs(part - 10.0) < 0.5 || abs(part - 12.0) < 0.5) {
		// the crotch and the inner thighs in shade (deep water there, no rim)
		float fork = 0.6 * smoothstep(0.97, 0.88, rp.y) * smoothstep(0.1, 0.04, abs(rp.x)) * step(0.62, rp.y);
		fork = max(fork, crease);
		c = water(rp, v, mix(facing, 1.0, fork), 0.0, emit, rough);
		c *= 1.0 - 0.32 * fork;
		// (matt there too: glossy, a fold turned up to the sky mirrored it white)
		coat = 0.22 * (1.0 - fork);
		rough = mix(rough, 0.75, fork);
		spec = 0.22 - 0.15 * fork;
		emit *= 1.0 - 0.6 * fork;
		float al;
		float ph = photophores(rp, al);
		if (part < 0.5) {
			float pulse = 0.55 + 0.45 * sin(TIME * 2.0 - al * 14.0);
			c = mix(c, glow_col * 0.6, ph * 0.6);
			emit += lin(glow_col) * ph * 2.4 * pulse;
		}
		vec3 q = rp - HEAD_C;
		float ax = abs(q.x);
		// gill slits on the sides of the neck, under the jowls
		if (rp.y > 1.9 && rp.y < 2.02) {
			for (int k = 0; k < 3; k++) {
				float zk = q.z + 0.03 + 0.016 * float(k);
				float yl = q.y + 0.06 + 0.35 * zk;
				float sl = (1.0 - smoothstep(0.0018, 0.004, abs(zk + 0.06 * yl))) * smoothstep(0.038, 0.016, abs(yl));
				sl *= smoothstep(0.05, 0.07, ax) * step(0.0, -q.z + 0.02);
				c = mix(c, deep_col * 0.4, sl * 0.8);
				emit += lin(glow_col) * sl * 0.5 * (0.6 + 0.4 * sin(TIME * 1.5 + float(k)));
			}
		}
		if (abs(part - 10.0) < 0.5) {
			// the face: dark round the eyes, the maw behind the grin glowing deep inside
			vec2 e = vec2(ax - EYE.x, q.y - EYE.y - SLANT * (ax - EYE.x));
			float socket = exp(-pow(abs(e.x / 0.03), 2.0) - pow(abs(e.y / 0.018), 2.0)) * step(0.0, q.z);
			c = mix(c, deep_col * 0.5, socket * 0.55);
			emit += lin(glow_col) * socket * 0.12;
			bool jaw = vc.a < 0.75;
			float ym = MOUTH_Y + MOUTH_K * q.x * q.x;
			if (!jaw) {
				float maw = smoothstep(ym + 0.0015, ym - 0.004, q.y) * smoothstep(MOUTH_W + 0.012, MOUTH_W - 0.004, ax) * step(0.04, q.z);
				float lip = exp(-pow(abs((q.y - ym - 0.004) / 0.003), 2.0)) * smoothstep(MOUTH_W + 0.01, MOUTH_W - 0.01, ax) * step(0.04, q.z);
				c = mix(c, maw_col, maw);
				c = mix(c, deep_col * 0.6, lip * 0.5);
				emit = mix(emit, vec3(0.0), maw);
				emit += lin(glow_col) * maw * (0.12 + 1.2 * mouth_open) * (0.6 + 0.4 * n3(rp * 60.0 + vec3(0.0, TIME, 0.0)));
			} else {
				// the jaw: the floor of the mouth (its flat top) dark and faintly lit, a dark gum line round it
				float top = ym - 0.004;
				float floor_m = smoothstep(0.35, 0.7, rn.y) * smoothstep(top - 0.01, top - 0.003, q.y);
				float gum = exp(-pow(abs((q.y - top + 0.004) / 0.003), 2.0)) * step(0.02, q.z);
				c = mix(c, maw_col, max(floor_m, gum * 0.6));
				emit = mix(emit, lin(glow_col) * (0.1 + 0.9 * mouth_open) * n3(rp * 70.0), floor_m);
			}
		}
		if (abs(part - 12.0) < 0.5) {
			// the window's coral lip: knobbly, polyps glowing in its bumps
			float pol = smoothstep(0.7, 0.85, n3(rp * 260.0));
			c = mix(coral_col * 0.8, coral_tip_col * 0.7, 0.3 * n3(rp * 80.0));
			c = mix(c, glow_col, pol * 0.5);
			emit += lin(glow_col) * pol * 0.9;
			coat = 0.5;
			rough = 0.4;
		}
	} else if (part < 1.5) {
		// fin rays: glass, deep at the root, pale and glowing toward the tip
		float t = UV.y;
		c = mix(water_col, foam_col * 0.8, smoothstep(0.1, 1.0, t));
		c = mix(c, foam_col, pow(1.0 - facing, 2.0) * 0.5);
		emit += lin(glow_col) * smoothstep(0.6, 1.0, t) * 0.5;
		rough = 0.08;
		coat = 1.0;
	} else if (part < 2.5) {
		// claws: glossy black-teal, sea glass at the point
		float t = UV.y;
		c = mix(claw_col, shallow_col * 0.8, smoothstep(0.55, 1.0, t));
		c *= 0.85 + 0.3 * n3(rp * 120.0);
		emit += lin(glow_col) * smoothstep(0.85, 1.0, t) * 0.25;
		rough = 0.12;
		spec = 0.8;
		coat = 1.0;
	} else if (part < 3.5) {
		// the eyes: glowing almonds, a slit pupil, blinking now and then
		vec3 q = rp - HEAD_C;
		float ax = abs(q.x);
		vec2 e = vec2(ax - EYE.x, q.y - EYE.y - SLANT * (ax - EYE.x));
		float pup = (1.0 - smoothstep(0.0018, 0.003, abs(e.x) + 0.004 * pow(abs(e.y) / 0.012, 2.0))) * smoothstep(0.012, 0.007, abs(e.y));
		float lit = 1.0 - smoothstep(0.0, 0.021, length(e * vec2(1.0, 1.6)));
		c = mix(glow_col, glow_hot_col, lit);
		float bt = fract(TIME / 4.3 + 0.21);
		float shut = 1.0 - smoothstep(0.0, 0.02, abs(bt - 0.02));
		float bt2 = fract(TIME / 4.3 + 0.21 - 0.045);
		shut = max(shut, step(0.83, fract(TIME / 12.9)) * (1.0 - smoothstep(0.0, 0.02, abs(bt2 - 0.02))));
		float lid = smoothstep(-0.001, 0.001, e.y - mix(0.014, -0.014, shut));
		emit = lin(c) * 3.2 * (1.0 - pup * 0.9);
		c = mix(c * 0.4, deep_col, pup);
		c = mix(c, water_col, lid);
		emit *= 1.0 - lid;
		rough = 0.05;
		coat = 1.0;
	} else if (part < 4.5) {
		// glassy needle teeth
		c = mix(tooth_col, foam_col, 0.3) * (0.8 + 0.2 * facing);
		emit += lin(shallow_col) * 0.08;
		rough = 0.1;
		spec = 0.8;
	} else if (part < 5.5) {
		// coral horns: deep at the root, sea-glass pale at the tips, ridged, glowing polyps in their bumps
		float t = u2.x;
		c = mix(water_col, coral_col, smoothstep(0.0, 0.35, t));
		c = mix(c, coral_tip_col, smoothstep(0.55, 1.0, t));
		float ridge = 0.5 + 0.5 * sin(rp.y * 420.0 + n3(rp * 90.0) * 4.0);
		c *= 0.85 + 0.25 * ridge;
		float pol = polyps(rp * 150.0);
		c = mix(c, glow_hot_col, pol * 0.35);
		emit += lin(glow_col) * (pol * (0.6 + 0.4 * sin(TIME * 1.7 + rp.y * 90.0)) + smoothstep(0.86, 1.0, t) * 0.9);
		emit += lin(shallow_col) * 0.04;
		rough = 0.28;
		coat = 0.7;
	} else if (part < 6.5) {
		// tendrils: water, paler and see-through looking, light running down them to a glowing drop
		float t = u2.x;
		c = water(rp, v, facing, 0.3 + 0.3 * t, emit, rough);
		float run = smoothstep(0.55, 1.0, sin(t * 9.0 - TIME * 2.2 + u2.y * 3.0)) * smoothstep(0.1, 0.4, t);
		c = mix(c, foam_col * 0.8, run * 0.25);
		emit += lin(glow_col) * (run * 0.12 + smoothstep(0.84, 0.97, t) * 1.6);
		coat = 1.0;
	} else if (part < 7.5) {
		// the core: churning cyan light, pulsing like a slow tide
		float sw = n3(rp * 160.0 + vec3(0.0, -TIME * 0.7, TIME * 0.3));
		float beat = 0.5 + 0.5 * sin(TIME * 1.4);
		c = mix(glow_col, glow_hot_col, 0.3 + 0.7 * sw * (0.6 + 0.4 * facing));
		emit = lin(c) * (2.2 + 1.6 * beat);
		c *= 0.4;
		rough = 0.05;
	} else if (part < 8.5) {
		// the fish: gold, a pale belly, darker fins, a tiny black eye either side
		float al = UV.y;
		vec3 l = rp - FISH_O - vec3(FISH_RX, 0.0, 0.0);
		c = mix(fish_col, fish_hi_col, smoothstep(0.0, -0.006, l.x) * 0.7);
		c = mix(c, fish_col * 0.55, smoothstep(0.72, 0.95, al));
		c = mix(c, fish_col * 0.6, smoothstep(0.006, 0.009, l.x));
		float eye = 1.0 - smoothstep(0.0011, 0.0017, length(vec2(l.x - 0.0018, l.y - 0.0105)));
		c = mix(c, vec3(0.02), eye);
		emit += lin(fish_col) * 0.25;
		rough = 0.3;
	} else if (part < 9.5) {
		// bubbles: a bright rim, clear in the middle
		float fr = pow(1.0 - facing, 2.0);
		c = mix(water_col * 0.5, foam_col, fr);
		emit += lin(foam_col) * fr * 0.6 + lin(glow_col) * 0.05;
		rough = 0.02;
		spec = 1.0;
	} else if (abs(part - 13.0) < 0.5) {
		// the hips' ribbons: water clearing toward the tip, fine rays down them, a glowing hem
		float t = u2.x;
		c = water(rp, v, facing, 0.2 + 0.4 * t, emit, rough);
		float across = cos(UV.x * 6.2832);
		float ray = smoothstep(0.55, 1.0, abs(sin(across * 6.5))) * smoothstep(0.05, 0.3, t);
		c = mix(c, foam_col * 0.75, ray * 0.22);
		float hem = smoothstep(0.82, 1.0, abs(across)) * smoothstep(0.2, 0.8, t);
		emit += lin(glow_col) * (hem * 0.3 + smoothstep(0.86, 1.0, t) * 0.5 + ray * 0.06 * t);
		coat = 0.4;
		spec = 0.35;
	} else {
		// the starfish: orange, knobbly
		float bump = smoothstep(0.55, 0.8, n3(rp * 700.0));
		c = mix(star_col, fish_hi_col, bump * 0.6) * (0.8 + 0.2 * facing);
		rough = 0.6;
		spec = 0.3;
	}
	ALBEDO = lin(c);
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = emit;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = 0.24;
	RIM = 0.25;
	RIM_TINT = 0.7;
}
"""

# The veil: fins' membranes, webs, the window's glass. See-through, both sides drawn, rippling.
const VEIL_HEAD := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, diffuse_burley;
"""

const VEIL_V := """
varying vec3 rp;
varying float part;
void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	if (part < 1.5) {
		float t = UV.x;
		VERTEX += NORMAL * sin(TIME * 3.1 - t * 8.0 + UV.y * 5.0) * 0.0022 * t;
	}
}
"""

const VEIL_F := """
void fragment() {
	float facing = min(abs(dot(NORMAL, VIEW)), 1.0);
	float fr = pow(1.0 - facing, 2.0);
	vec3 c;
	vec3 emit = vec3(0.0);
	float a;
	if (part < 1.5) {
		float t = UV.x;
		float fine = 1.0 - smoothstep(0.0, 0.18, abs(fract(UV.y * 18.0) - 0.5) * 2.0 - 0.6);
		float edge = smoothstep(0.7, 1.0, t);
		float shim = 0.5 + 0.5 * sin(TIME * 2.4 - t * 10.0 + UV.y * 6.0);
		c = mix(water_col, shallow_col, 0.4 + 0.4 * t);
		c = mix(c, foam_col, edge * 0.55 + fine * 0.12);
		a = 0.32 + 0.3 * fr + 0.25 * edge + 0.1 * fine;
		if (part > 0.5) {
			c = mix(c, water_col, 0.4);
			a += 0.15;
		}
		emit = lin(glow_col) * (edge * 0.45 * (0.6 + 0.4 * shim) + 0.06);
		ROUGHNESS = 0.12;
		SPECULAR = 0.6;
		BACKLIGHT = lin(shallow_col) * 0.4;
	} else {
		// the window's glass: clear, a cyan tint, bright toward its edge
		c = mix(shallow_col * 0.4, foam_col, fr);
		a = 0.06 + 0.55 * fr * fr;
		emit = lin(glow_col) * fr * 0.15;
		ROUGHNESS = 0.02;
		SPECULAR = 1.0;
	}
	ALBEDO = lin(c);
	ALPHA = clamp(a, 0.0, 0.95);
	EMISSION = emit;
}
"""

# The wings' membrane (demon_wings.gd's mesh: UV.x along the fingers, UV.y panel + across, COLOR.r 1 mid-panel): a fin,
# fine rays along the fingers, see-through, rippling, its trailing edge pale and glowing.
const WING_SKIN := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, diffuse_burley;
"""

const WING_SKIN_V := """
varying vec2 pv;
varying float thin;
void vertex() {
	pv = UV;
	thin = COLOR.r;
	VERTEX += NORMAL * sin(TIME * 2.6 - UV.x * 7.0 + floor(UV.y) * 1.3) * 0.006 * thin * UV.x;
}
"""

const WING_SKIN_F := """
void fragment() {
	float across = fract(pv.y);
	float panel = floor(pv.y);
	float n = 7.0 + pv.x * 5.0;
	float w = across * n + (n3(vec3(pv.x * 5.0, panel * 3.1, 0.5)) - 0.5) * 0.6;
	float ray = 1.0 - smoothstep(0.0, 0.12, abs(fract(w) - 0.5) * 2.0 - 0.7);
	float facing = min(abs(dot(NORMAL, VIEW)), 1.0);
	float fr = pow(1.0 - facing, 2.0);
	float edge = 1.0 - smoothstep(0.0, 0.25, thin);
	float shim = 0.5 + 0.5 * sin(TIME * 2.0 - pv.x * 9.0 + panel);
	vec3 c = mix(water_col, shallow_col, 0.35 + 0.35 * pv.x);
	c = mix(c, foam_col, ray * 0.25 + edge * 0.4);
	ALBEDO = lin(c);
	ALPHA = clamp(0.38 + 0.25 * fr + 0.2 * ray + 0.3 * edge, 0.0, 0.92);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	EMISSION = lin(glow_col) * (edge * 0.35 * (0.6 + 0.4 * shim) + ray * 0.05);
	BACKLIGHT = lin(shallow_col) * 0.4;
}
"""

const WING_BONE := """
shader_type spatial;
render_mode diffuse_burley;
"""

const WING_BONE_V := """
varying vec3 lp;
varying vec4 vc;
void vertex() {
	lp = VERTEX;
	vc = COLOR;
}
"""

# The wings' bones: glassy deep water; the claws (the mesh's pale ones) black-teal with sea-glass points.
const WING_BONE_F := """
void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 c;
	float m = n3(lp * 30.0 + vec3(0.0, -TIME * 0.2, 0.0));
	if (vc.r > 0.4) {
		c = claw_col * (0.85 + 0.3 * m);
	} else {
		c = mix(deep_col, water_col, 0.4 + 0.5 * m);
		c *= 0.8 + 1.2 * (vc.r - 0.13);
	}
	c = mix(c, foam_col, pow(1.0 - facing, 3.0) * 0.5);
	ALBEDO = lin(c);
	ROUGHNESS = 0.1;
	SPECULAR = 0.7;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.14;
	EMISSION = lin(glow_col) * 0.04 * m;
}
"""
