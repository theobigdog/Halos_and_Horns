# The Plague Doctor's censer (Ted: "in his hands, could he be dangling a little incense thingy with a little smoke coming
# out, that can trail a little behind him when he moves?"): a small iron censer on a short chain hanging from his left
# hand, coals glowing through the slots in its lid, and a few thin wisps of dark smoke with a faint red glow rising out
# of it. The smoke is left in the world where the censer was, so when he moves it trails behind him, drifting up,
# curling and thinning away.
#
# One SkeletonModifier3D (Censer, added with his upper: it goes wherever his coat goes), stepped with the skeleton, so it
# runs wherever the body is posed (games, other players' bodies, the Wardrobe, the motion-strip tools):
#   - the chain and censer: one rigid mesh hung from his hand, swung as a damped pendulum from where his hand is in the
#     world (it swings back as he sets off, forward as he stops, out as he turns) and kept out of his coat skirt;
#   - the smoke: ONE MultiMesh of soft camera-facing quads (SMOKE_SHADER: premultiplied alpha, fog_disabled, no
#     particles), its instances placed in world space here each frame, from its own RandomNumberGenerator (fixed seed);
#     shorter-lived and closer together when he runs, so it trails a little way, not across the map.
# It hides with the body (a child of its skeleton: a disguised demon has no body, an invisible one shows none of it),
# does nothing but a check while hidden, and costs one small mesh, one draw of up to SMOKE_N quads and a few vector sums
# a frame. A body turned or moved in one jump (a respawn, a teleport, a preview turning its model) carries the smoke and
# the swing along with it instead of leaving them behind.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const PL = preload("res://scripts/tall/plague_doctor_look.gd")

const HAND := "hand.l"
const GRIP := Vector3(1.118, 1.79, -0.004)    # where the chain leaves his fist (model space, at rest: his left hand)
const CHAIN := 0.2             # the chain from his fist to the ring the censer hangs from
const HANG := 0.05             # the three short chains from that ring to the censer's rim
const BALL_R := 0.05           # the censer's globe
const LENGTH := CHAIN + HANG + BALL_R * 0.95    # his fist to the censer's middle
const SMOKE_N := 128           # puffs in the ring (128 small quads: one draw call)
const STAND_N := 30            # standing, this many alive at once: a thin column
const SPACING := 0.03          # moving, a puff every this much of the way (model units): they overlap into one ribbon
const TRAIL := 3.6             # moving, how far behind him the trail reaches (model units: about 1.7 m on a demon)

static var _cache := {}


# ================================================================ the mesh (built hanging down -Y from the fist at 0)

static func _link(b, c: Vector3, axis: Vector3, flat: Vector3, r: float, w: float) -> void:
	# one oval link: its long axis along `axis`, lying in the plane of axis and `flat`
	var n := 8
	var m := 4
	var rows := []
	var ax := axis.normalized()
	var fl := flat.normalized()
	var nn := ax.cross(fl).normalized()
	for i in n + 1:
		var a := TAU * float(i % n) / n
		var q := c + ax * cos(a) * r * 1.5 + fl * sin(a) * r
		var d := (ax * cos(a) * 1.5 + fl * sin(a)).normalized()
		var row := []
		for j in m:
			var bb := TAU * float(j) / m
			row.append(q + d * cos(bb) * w + nn * sin(bb) * w)
		rows.append(row)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3:
		var f := p - c
		var fp := f - nn * f.dot(nn)
		var on := c + ax * (fp.dot(ax)) + fl * (fp.dot(fl))
		return p - (c + (on - c).normalized() * (on - c).length() * 0.8), true)


static func _chain(b, from: Vector3, to: Vector3, r: float, w: float, twist := 0.0) -> void:
	var d := to - from
	var len := d.length()
	var ax := d / len
	var step := r * 2.2
	var cnt := maxi(int(round(len / step)), 1)
	var s1 := ax.cross(Vector3.FORWARD if absf(ax.z) < 0.9 else Vector3.RIGHT).normalized()
	var s2 := ax.cross(s1).normalized()
	for k in cnt:
		var c := from + ax * (len * (k + 0.5) / cnt)
		var fl := (s1 * cos(twist) + s2 * sin(twist)) if k % 2 == 0 else (s2 * cos(twist) - s1 * sin(twist))
		_link(b, c, ax, fl, r, w)


static func _lathe(b, c: Vector3, prof: Array, segs: int) -> void:
	var base: int = b.v.size()
	var m := prof.size()
	for i in m:
		for j in segs:
			var a := TAU * j / segs
			var r := float(prof[i][0])
			b.add(c + Vector3(cos(a) * r, float(prof[i][1]), sin(a) * r), Vector2(float(j) / segs, float(i) / (m - 1)))
	for i in m - 1:
		var dr := float(prof[i + 1][0]) - float(prof[i][0])
		var dh := float(prof[i + 1][1]) - float(prof[i][1])
		for j in segs:
			var j2 := (j + 1) % segs
			var a := TAU * (j + 0.5) / segs
			var o := Vector3(cos(a), 0, sin(a)) * dh - Vector3.UP * dr
			b.tri(base + i * segs + j, base + i * segs + j2, base + (i + 1) * segs + j2, o)
			b.tri(base + i * segs + j, base + (i + 1) * segs + j2, base + (i + 1) * segs + j, o)


static func mesh() -> ArrayMesh:
	if _cache.has("mesh"):
		return _cache["mesh"]
	var b := K.Bag.new()
	b.use(["hips"])
	b.paint(Color(1, 1, 1, 1), PL.P_IRON)
	# the chain from his fist, a ring, three short chains to the rim
	_chain(b, Vector3(0, -0.004, 0), Vector3(0, -CHAIN, 0), 0.0085, 0.0022)
	var ring := Vector3(0, -CHAIN - 0.006, 0)
	_link(b, ring, Vector3.RIGHT, Vector3.FORWARD, 0.0085, 0.003)
	var cy := -CHAIN - HANG - BALL_R * 0.95
	var rim_y := cy + BALL_R * 0.35
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		var rim := Vector3(cos(a) * BALL_R * 0.95, rim_y, sin(a) * BALL_R * 0.95)
		_chain(b, ring + Vector3(0, -0.004, 0), rim, 0.0055, 0.0016, a)
	var c := Vector3(0, cy, 0)
	var r := BALL_R
	# the lid: a pierced dome (its slots glow: COLOR.a 0.85), a finial and a ring on top
	b.group()
	b.paint(Color(1, 1, 1, 0.85), PL.P_IRON)
	var lid := []
	for k in 8:
		var t := float(k) / 7.0
		var a := lerpf(0.12, PI * 0.5, t)
		lid.append([r * cos(a) * (1.0 + 0.04 * sin(t * PI)), r * sin(a) * 0.92 + r * 0.06])
	lid.reverse()
	lid.push_front([0.0, r * 1.0])
	lid.append([r * 1.04, r * 0.06])
	lid.append([r * 1.04, -r * 0.02])
	_lathe(b, c, lid, 20)
	b.group()
	b.paint(Color(1, 1, 1, 1), PL.P_IRON)
	_lathe(b, c, [[0.0, r * 1.22], [r * 0.12, r * 1.18], [r * 0.16, r * 1.08], [r * 0.24, r * 0.98], [r * 0.1, r * 0.94], [0.0, r * 0.94]], 10)
	# the bowl: a band round its rim, rounded under, a little foot
	b.group()
	_lathe(b, c, [[r * 1.04, -r * 0.02], [r * 1.07, -r * 0.08], [r * 1.0, -r * 0.16], [r * 0.95, -r * 0.4], [r * 0.78, -r * 0.7],
			[r * 0.5, -r * 0.9], [r * 0.3, -r * 0.96], [r * 0.34, -r * 1.1], [r * 0.36, -r * 1.16], [r * 0.0, -r * 1.16]], 20)
	# coals glowing in it (seen through the slots and at the rim's gap)
	b.group()
	b.paint(Color(1, 1, 1, 1), PL.P_EMBER)
	b.blob(c + Vector3(0, -r * 0.15, 0), 5, 10, func(d: Vector3) -> Vector3:
		return d * Vector3(r * 0.82, r * 0.55, r * 0.82) * (1.0 + 0.12 * K.noise2(d.x * 4.0 + 2.0, d.z * 4.0 + d.y * 3.0)))
	_cache["mesh"] = b.commit_rigid()
	return _cache["mesh"]


# ================================================================ the smoke

const SMOKE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 smoke_col;
uniform vec3 glow_col;
varying vec4 dat;
$NOISE
void vertex() {
	dat = INSTANCE_CUSTOM;
	float sc = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sc, INV_VIEW_MATRIX[1] * sc, INV_VIEW_MATRIX[2] * sc, MODEL_MATRIX[3]);
}
void fragment() {
	float age = dat.x;
	float seed = dat.y;
	vec2 q = (UV - 0.5) * 2.0;
	float r = length(q);
	// a soft puff, its edge worn by noise that drifts up through it; dense and round at the lid, then growing,
	// softening and fraying as it ages (neighbours overlap, so the trail reads as one ribbon)
	vec2 w = q * 1.1 + (vec2(n2(q * 1.6 + seed * 17.0), n2(q * 1.6 + seed * 9.0 + 4.0)) - 0.5) * (0.3 + 0.7 * age)
			+ vec2(0.0, -age * 1.2);
	float nz = n2(w * 2.1 + seed * 31.0) * 0.65 + n2(w * 4.3 + seed * 13.0) * 0.35;
	float edge = mix(0.6, 1.0, age);
	float shape = 1.0 - smoothstep(edge * 0.25, edge, r + (nz - 0.5) * mix(0.2, 0.55, age));
	shape *= 1.0 - smoothstep(0.8, 1.0, r);
	float dens = mix(0.6, 0.15, pow(max(age, 0.0), 0.5));
	float a = shape * dens * mix(1.0, 0.45 + 0.9 * nz, 0.3 + 0.5 * age);
	a *= smoothstep(0.0, 0.05, age) * (1.0 - smoothstep(0.45, 1.0, age)) * dat.w;
	vec4 sv = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	a *= clamp((VERTEX.z - sv.z / sv.w) / 0.04, 0.0, 1.0);
	a = clamp(a, 0.0, 0.85);
	// dark grey smoke, a faint red glow in it while it is young (the coals'), warmest in its heart
	float hot = (1.0 - smoothstep(0.0, 0.28, age)) * dat.z * (1.0 - smoothstep(0.0, 0.7, r));
	vec3 c = smoke_col * (1.0 + 0.6 * age + 0.3 * nz);
	ALBEDO = c * a + glow_col * hot * a;
	ALPHA = a;
}
"""


static func smoke_material() -> ShaderMaterial:
	if _cache.has("smoke_mat"):
		return _cache["smoke_mat"]
	var sh := Shader.new()
	sh.code = SMOKE_SHADER.replace("$NOISE", PL.NOISE)
	var m := ShaderMaterial.new()
	m.shader = sh
	# (linear: the colours go straight to the screen, unshaded)
	var sc := Color(PL.PALETTE["iron"]).srgb_to_linear()
	m.set_shader_parameter("smoke_col", Vector3(sc.r, sc.g, sc.b) * 0.55)
	var gc := Color(PL.PALETTE["glow"]).srgb_to_linear()
	m.set_shader_parameter("glow_col", Vector3(gc.r, gc.g, gc.b) * 0.22)
	_cache["smoke_mat"] = m
	return m


# ================================================================ the swing and the smoke, each frame

class Censer extends SkeletonModifier3D:
	const GRAV := 9.8              # m/s2 (scaled to the body: see _scale)
	const DAMP := 4.5              # the swing's own damping (1/s, against his hand: no running in step with his arms)
	const DRAG := 0.35             # the air's (1/s): it trails back a little as he runs
	const RISE := 0.55             # the smoke's lift (model units/s2), its start up (model units/s)
	const UP0 := 0.32
	const NONE := Transform3D(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)

	var mat: Material              # the body's own material (iron and coals)
	var chain_mesh: Mesh           # mesh() and smoke_material(), handed in by whoever adds it
	var smoke_mat: Material
	var _body: MeshInstance3D      # the chain and censer
	var _mmi: MultiMeshInstance3D
	var _mm: MultiMesh
	var _smoke_mat: Material
	var _hand := -1
	var _grip := Vector3.ZERO      # the grip in the hand bone's space
	var _pos := Vector3.ZERO       # the censer's middle (world)
	var _vel := Vector3.ZERO
	var _anchor := Vector3.ZERO    # the grip (world) last frame
	var _anchor_l := Vector3.ZERO  # and in the skeleton's space
	var _yaw := 0.0
	var _org := Vector3.ZERO
	var _s := 1.0
	var _known := false
	var _ordered := false
	var _rng := RandomNumberGenerator.new()
	var _wisps := []               # [age, world position, velocity, seed, life (s), size, glow, density, speed at birth]
	var _next := 0
	var _due := 0.0
	var _last_src := Vector3.ZERO
	var _have_src := false
	var _wave := 0.0               # the trail's curl, slowly turning
	var _body_vel := Vector3.ZERO

	func _ready() -> void:
		_rng.seed = 4242
		_body = MeshInstance3D.new()
		_body.name = "CenserChain"
		_body.mesh = chain_mesh
		_body.material_override = mat
		add_child(_body)
		_mm = MultiMesh.new()
		_mm.transform_format = MultiMesh.TRANSFORM_3D
		_mm.use_custom_data = true
		_mm.mesh = QuadMesh.new()
		_mm.instance_count = SMOKE_N
		for i in SMOKE_N:
			_mm.set_instance_transform(i, NONE)
			_wisps.append([1.0, Vector3.ZERO, Vector3.ZERO, 0.0, 1.0, 0.1, 0.0, 1.0, 0.0])
		_smoke_mat = smoke_mat
		_mmi = MultiMeshInstance3D.new()
		_mmi.name = "CenserSmoke"
		_mmi.multimesh = _mm
		_mmi.material_override = _smoke_mat
		_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mmi.custom_aabb = AABB(Vector3(-30, -30, -30), Vector3(60, 60, 60))
		add_child(_mmi)

	func _scale_of(g: Transform3D) -> float:
		return maxf(g.basis.get_scale().x, 1e-3)

	func _scale(sk: Skeleton3D) -> float:
		return maxf(sk.global_transform.basis.get_scale().x, 1e-3)

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null or _body == null:
			return
		if not _ordered:
			# (after the crouch and anything else that moves the arms: the rig adds those after the body is built)
			_ordered = true
			if get_index() < get_parent().get_child_count() - 1:
				get_parent().move_child.call_deferred(self, -1)
		if _hand < 0:
			_hand = sk.find_bone(HAND)
			if _hand < 0:
				return
			_grip = sk.get_bone_global_rest(_hand).affine_inverse() * GRIP
		if not sk.is_visible_in_tree():
			_known = false
			return
		var dt := clampf(delta, 0.0, 1.0 / 20.0)
		var s := _scale(sk)
		var g := sk.global_transform
		var al := sk.get_bone_global_pose(_hand) * _grip
		var aw := g * al
		var yaw := g.basis.get_euler().y
		var org := g.origin
		if not _known or absf(s / _s - 1.0) > 0.02:
			_reset(aw, s, g, true)
		else:
			# a jump (a respawn, a teleport, a preview turning or moving the model): carry the swing and the smoke along
			var dyaw := wrapf(yaw - _yaw, -PI, PI)
			var moved := org - _org
			if absf(dyaw) > 0.3 or moved.length() > 2.0 * s + 40.0 * dt * s:
				var turn := Transform3D(Basis(Vector3.UP, dyaw), Vector3.ZERO)
				var into := Transform3D(Basis.IDENTITY, org) * turn * Transform3D(Basis.IDENTITY, -_org)
				_pos = into * _pos
				_vel = turn.basis * _vel
				for w: Array in _wisps:
					w[1] = into * (w[1] as Vector3)
					w[2] = turn.basis * (w[2] as Vector3)
				_anchor = into * _anchor
				_last_src = into * _last_src
			# the hand snapped somewhere (a pose set, not played): hang it straight again, the smoke carried with it
			if (al - _anchor_l).length() > 0.25 and dt > 0.0 and (al - _anchor_l).length() / dt > 12.0:
				var shift := aw - _anchor
				for w: Array in _wisps:
					w[1] = (w[1] as Vector3) + shift
				_reset(aw, s, g, false)
		_yaw = yaw
		_org = org
		_s = s
		_known = true
		var body_v := (aw - _anchor) / dt if dt > 0.0 else Vector3.ZERO
		_body_vel = _body_vel.lerp(body_v, 1.0 - exp(-dt * 8.0)) if body_v.length() < 60.0 * s else _body_vel
		_anchor = aw
		_anchor_l = al
		# ---- the swing: a damped pendulum from his fist, kept out of his coat
		var L := LENGTH * s
		if dt > 0.0:
			_vel.y -= GRAV * dt * clampf(s / 0.47, 0.6, 2.2)
			var hv := _body_vel
			_vel = hv + (_vel - hv) * exp(-DAMP * dt)
			_vel *= exp(-DRAG * dt)
			var np := _pos + _vel * dt
			np = aw + (np - aw).normalized() * L
			np = _keep_out(sk, np, aw, L)
			_vel = (np - _pos) / dt
			if _vel.length() > 25.0 * s:
				_vel = _vel.normalized() * 25.0 * s
			_pos = np
		var inv := g.affine_inverse()
		var pl := inv * _pos
		var down := (pl - al).normalized()
		var fwd := Vector3.BACK - down * down.z
		if fwd.length_squared() < 1e-4:
			fwd = Vector3.RIGHT
		fwd = fwd.normalized()
		var bx := (-down).cross(fwd).normalized()
		_body.transform = Transform3D(Basis(bx, -down, fwd), al)
		# ---- the smoke
		_smoke(dt, s, g, sk)

	func _reset(aw: Vector3, s: float, g: Transform3D, smoke: bool) -> void:
		_pos = aw + Vector3.DOWN * LENGTH * s
		_vel = Vector3.ZERO
		_anchor = aw
		_anchor_l = g.affine_inverse() * aw
		_yaw = g.basis.get_euler().y
		_org = g.origin
		_s = _scale_of(g)
		_body_vel = Vector3.ZERO
		_have_src = false
		if smoke:
			# as if he had been standing a while: a thin column already rising from it
			var src := _pos + Vector3.UP * BALL_R * 1.1 * s
			for i in SMOKE_N:
				var w: Array = _wisps[i]
				if i >= STAND_N:
					w[0] = 1.0
					_mm.set_instance_transform(i, NONE)
					continue
				var life := _rng.randf_range(1.9, 2.4)
				var age := float(i) / STAND_N
				w[0] = age
				w[7] = 1.0
				w[8] = 0.0
				w[3] = _rng.randf()
				w[4] = life
				w[5] = _rng.randf_range(0.85, 1.15)
				w[6] = 1.0
				var t := age * life
				w[1] = src + Vector3(0.03 * sin(t * 2.3 + w[3] * 9.0), UP0 * t + 0.5 * RISE * t * t * 0.35, 0.03 * cos(t * 1.7 + w[3] * 5.0)) * s
				w[2] = Vector3(0, UP0 + RISE * t * 0.35, 0) * s
			_due = 0.0
			_next = STAND_N % SMOKE_N

	# Keep the censer out of his coat skirt (an ellipse round his middle at each height, in the skeleton's space).
	func _keep_out(sk: Skeleton3D, p: Vector3, aw: Vector3, L: float) -> Vector3:
		var g := sk.global_transform
		var q := g.affine_inverse() * p
		var y := q.y
		if y > 1.45 or y < 0.15:
			return p
		var t := clampf((y - 0.32) / (1.37 - 0.32), 0.0, 1.0)
		var rx := lerpf(0.36, 0.205, t) + BALL_R + 0.02
		var rz := lerpf(0.26, 0.13, t) + BALL_R + 0.02
		var zc := -0.006
		var e := Vector2(q.x / rx, (q.z - zc) / rz)
		var el := e.length()
		if el >= 1.0 or el < 1e-4:
			return p
		var out := e / el
		q.x = out.x * rx
		q.z = zc + out.y * rz
		var np := g * q
		return aw + (np - aw).normalized() * L

	func _smoke(dt: float, s: float, g: Transform3D, sk: Skeleton3D) -> void:
		if _mmi.material_override != _smoke_mat:
			# (someone swapped the body's materials: the see-through look while invisible): no smoke then
			_mmi.visible = false
			return
		_mmi.visible = true
		var speed := _body_vel.length() / s       # model units a second (he runs at about 13)
		var fast := smoothstep(1.5, 12.0, speed)
		# standing: a thin column, STAND_N puffs alive at once
		var life := 2.2
		var every := life / STAND_N
		# moving: a puff every SPACING of the way (so they overlap into one ribbon however fast he goes), each living as
		# long as he takes to cover TRAIL (so the ribbon reaches about as far behind him at any speed)
		if speed > 0.5:
			var by_way := SPACING / speed
			if by_way < every:
				every = by_way
				life = clampf(TRAIL / speed, 0.25, 2.2)
				life = minf(life, every * (SMOKE_N - 2) / 1.15)
		# (overlapping puffs add up: thinner each the closer they come)
		var dens := lerpf(0.6, 0.62, fast)
		var up := (_anchor - _pos).normalized()
		var src := _pos + up * BALL_R * 1.05 * s
		if not _have_src:
			_last_src = src
			_have_src = true
		if dt > 0.0:
			_due -= dt
			var n := 0
			while _due <= 0.0 and n < 10:
				_due += every * _rng.randf_range(0.85, 1.15)
				n += 1
			_due = maxf(_due, -every)
			for k in n:
				var w: Array = _wisps[_next]
				_next = (_next + 1) % SMOKE_N
				w[0] = 0.0
				# (spread along the way the lid came this frame: no gaps at speed)
				var at := _last_src.lerp(src, float(k + 1) / n)
				w[1] = at + Vector3(_rng.randf_range(-0.012, 0.012), 0.0, _rng.randf_range(-0.012, 0.012)) * s
				# left behind in the air (none of his speed), a little of the swing's, rising less the faster he goes
				w[2] = _vel * 0.15 * (1.0 - fast) + Vector3(_rng.randf_range(-0.06, 0.06), UP0 * (1.0 - 0.5 * fast),
						_rng.randf_range(-0.06, 0.06)) * s
				w[3] = _rng.randf()
				w[4] = life * _rng.randf_range(0.88, 1.12)
				w[5] = _rng.randf_range(0.85, 1.15)
				w[6] = 1.0
				w[7] = dens
				w[8] = fast
		_last_src = src
		_wave += dt * 1.1
		var inv := _mmi.global_transform.affine_inverse()
		var ex := exp(-1.6 * dt)
		for i in SMOKE_N:
			var w: Array = _wisps[i]
			if float(w[0]) >= 1.0:
				_mm.set_instance_transform(i, NONE)
				continue
			w[0] = minf(float(w[0]) + dt / float(w[4]), 1.0)
			var age: float = w[0]
			var v: Vector3 = (w[2] as Vector3) * ex
			v.y += RISE * s * dt * (1.0 - 0.6 * fast)
			var sd: float = w[3]
			# a lazy curl as it rises (by its age, so neighbours along the ribbon curl together, not apart)
			var cph := age * 5.0 + sd * 1.5
			v.x += sin(cph) * 0.3 * s * dt
			v.z += cos(cph * 0.8 + 1.0) * 0.3 * s * dt
			w[2] = v
			w[1] = (w[1] as Vector3) + v * dt
			# small and dense at the lid, growing and thinning as it goes
			var size := s * float(w[5]) * lerpf(0.2, 0.62 + 0.18 * float(w[8]), pow(age, 0.6))
			# moving, the trail drifts up a little and curls as it ages (an offset by age: the whole ribbon waves as one)
			var cu := age * 7.0 + _wave
			var drift := Vector3(sin(cu) * 0.07, 0.2 * pow(age, 0.8) + cos(cu * 1.3) * 0.035, cos(cu * 0.8) * 0.07) * age * s * float(w[8])
			_mm.set_instance_transform(i, inv * Transform3D(Basis.from_scale(Vector3.ONE * size), (w[1] as Vector3) + drift))
			_mm.set_instance_custom_data(i, Color(age, sd, float(w[6]), float(w[7])))
