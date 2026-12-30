# The Doom Herald's blessing (Ted, Dec 15: "Can you add a Blessing for the Doom Herald? I was thinking something like a
# shuriken, or tiny spinning (end-over-end) dagger?"): "herald_dagger", open to every angel like the others; his
# matching set brings it (Characters.OWN_TRAILS). Looks only: projectile.gd flies it, hits with it and hurts with it
# exactly as it does every other blessing; this file only draws it.
#  - in flight: a little throwing dagger in his own style (doom_herald.gd: blackened gunmetal, the edge scraped bright,
#    a line of his cold blue runes down the flat, a gold winged guard, a violet-wrapped grip, a gold pommel set with a
#    pale blue gem) tumbling end over end, tip forward over the top, its flat to the side; a faint whirl of its sweep
#    trails each end (WHIRL, a sprite turning with it), a soft violet aura round it;
#  - behind it (projectile.gd RIBBON_SHADER style 16): a smoky band of royal violet, a gold thread along each edge and
#    his runes glowing down its middle; motes shed off it: runes of cold light, gold specks, violet wisps;
#  - where it lands: it thunks in tip first and sticks, quivering, then goes up in a sunburst of ghostly blades
#    sweeping out over the surface (his Halo of blades), a ring of gold and a ring of rune light, runes rising. On a
#    demon (host only) it glances off instead and the burst comes at once.
# His runes are an invented script of curves and dots only (no straight staves), as on the skin. Nothing flashes:
# every glow is steady or fades over a third of a second or more. Visual randomness: each throw's own generator.
# Sounds: blessing_sounds.gd _herald_throw / _herald_impact.
extends RefCounted

const K := 1.35                # the dagger is drawn this many times the sizes below (m): ~0.38 m tip to pommel
const SPIN := 15.0             # rad/s end over end (~2.4 turns a second)
const WHIRL := 0.47            # the whirl sprite's size (m): its edge just past the tip
const STICK := 0.38            # s it stays stuck in the surface, quivering, before the burst of blades
const BURY := 0.05             # how much of the blade goes in (m, before K)
const VIOLET := Color("#8c7dff")
const RUNE := Color("#a9dcff")
const GOLD := Color("#ffd27a")

# The blade along +Y from the guard (y 0) to the point: [y, half width, half thickness at the spine]. A diamond section,
# its flats facing +-Z, its edges +-X.
const BLADE := [[0.0, 0.0175, 0.004], [0.012, 0.0182, 0.0043], [0.05, 0.0186, 0.0041], [0.095, 0.0168, 0.0036],
		[0.135, 0.0128, 0.003], [0.165, 0.0068, 0.0019], [0.185, 0.0, 0.0]]
const BLADE_LEN := 0.185
const GRIP := [[0.0098, -0.073], [0.0114, -0.041], [0.0098, -0.008]]        # [radius, y], bottom to top
const POMMEL := [[0.0, -0.096], [0.0075, -0.0945], [0.0128, -0.089], [0.0145, -0.083], [0.0128, -0.077],
		[0.009, -0.0735], [0.0, -0.072]]

static var _cache := {}


static func _P():
	return load("res://scripts/projectile.gd")


static func _cached(key: String, make: Callable):
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


# ---------------------------------- in flight ----------------------------------

static func make(p: Node3D) -> void:
	var body: Node3D = p.get("_body")
	p.call("_mesh_child", body, mesh(), material())
	var whirl: MeshInstance3D = p.call("_mesh_child", body, _P()._quad(), sprite_mat(0, Color(0.8, 0.76, 1.0, 0.5), 1.6, false))
	whirl.scale = Vector3.ONE * WHIRL
	p.call("_glow_sprite", p, VIOLET, 0.6, 0.2)


# Its flight plane: X along the flight, Y up across it, Z to the side (the flat of the blade faces that way).
static func frame(dir: Vector3) -> Basis:
	var side := dir.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.05 else Vector3.BACK
	return Basis(dir, side.cross(dir).normalized(), side)


# Each frame: end over end, the tip going forward over the top.
static func spin(p: Node3D, dir: Vector3) -> void:
	var body: Node3D = p.get("_body")
	body.basis = frame(dir) * Basis(Vector3.BACK, -float(p.get("_t")) * SPIN)


# A mote shed behind it: a rune of cold light drifting down, a gold speck, or a wisp of violet.
static func mote(p: Node3D, parent: Node, at: Vector3) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var jit: Vector3 = p.call("_rand_dir") * 0.06
	var r := rng.randf()
	if r < 0.55:
		P._fly(parent, P._quad(), sprite_mat(1, Color(RUNE.r, RUNE.g, RUNE.b, 0.95), 1.9), at + jit * 2.0, {
			"vel": p.call("_rand_dir") * 0.25 + Vector3(0, -0.1, 0), "drag": 1.8, "life": rng.randf_range(0.6, 0.9),
			"s0": rng.randf_range(0.07, 0.1), "s1": 0.035, "sway": 0.04, "spin": rng.randf_range(-0.6, 0.6),
			"spin0": rng.randf() * TAU})
	elif r < 0.8:
		P._fly(parent, P._quad(), P._sprite_mat(1, Color(GOLD.r, GOLD.g, GOLD.b, 1.0), 2.0), at + jit, {
			"vel": p.call("_rand_dir") * 0.3, "grav": 0.6, "drag": 2.0, "life": rng.randf_range(0.3, 0.45),
			"s0": rng.randf_range(0.06, 0.09), "s1": 0.01, "spin": rng.randf_range(-3.0, 3.0)})
	else:
		P._fly(parent, P._quad(), P._sprite_mat(18, Color(0.42, 0.3, 0.9, 0.32), 1.2), at + jit, {
			"vel": p.call("_rand_dir") * 0.2, "drag": 1.5, "life": rng.randf_range(0.5, 0.7),
			"s0": 0.12, "s1": 0.3, "spin": rng.randf_range(-0.6, 0.6)})


# ---------------------------------- where it lands ----------------------------------

static func impact(p: Node3D, parent: Node, pos: Vector3, n: Vector3, on_demon: bool, count: float) -> void:
	var P = _P()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7307 + p.get_instance_id()
	var q: Mesh = P._quad()
	var flat: Basis = P._flat_basis(n)
	var at := pos + n * 0.05
	var vel: Vector3 = p.get("velocity")
	var dir := vel.normalized() if vel.length() > 0.01 else -n
	# the strike: a soft violet bloom, a ring of rune light over the surface, a few gold sparks
	P._fly(parent, q, P._sprite_mat(0, Color(0.74, 0.68, 1.0, 0.5), 1.6), at + n * 0.2, {"life": 0.4, "s0": 0.45, "s1": 0.85})
	P._fly(parent, q, P._sprite_mat(3, Color(0.66, 0.86, 1.0, 0.85), 1.8, false), pos + n * 0.02, {
		"basis": flat, "life": 0.42, "s0": 0.2, "s1": 1.3})
	for i in int(6 * count) + 1:
		P._fly(parent, q, P._sprite_mat(1, Color(GOLD.r, GOLD.g, GOLD.b, 1.0), 2.0), at, {
			"vel": (_rdir(rng) + n).normalized() * rng.randf_range(1.5, 3.0), "grav": 3.0, "drag": 2.5,
			"life": rng.randf_range(0.3, 0.45), "s0": 0.1, "s1": 0.01, "spin": rng.randf_range(-4.0, 4.0)})
	if on_demon:
		# (it glances off a demon, tumbling away, and the blades burst at once)
		var off := dir.cross(n)
		off = off.normalized() if off.length() > 0.05 else flat.x
		P._fly(parent, mesh(), material(), at + n * 0.1, {
			"vel": n * 2.4 + dir.slide(n) * 0.8 + off * rng.randf_range(-0.6, 0.6), "grav": 9.0, "life": 0.55, "s0": 1.0,
			"solid": true, "rot": Vector3(rng.randf_range(-4, 4), rng.randf_range(-4, 4), rng.randf_range(12, 18)),
			"basis": frame(dir)})
		burst(parent, at, flat, n, count * 0.7, rng.randi())
		return
	# stuck tip first, leaning the way it was flying, quivering; then gone into the burst
	var tip := (dir - n * 1.2).normalized()
	var side := tip.cross(n)
	side = side.normalized() if side.length() > 0.05 else flat.x
	var b := Basis(tip.cross(side), tip, side)
	var o := pos - tip * (BLADE_LEN - BURY) * K
	var mi := MeshInstance3D.new()
	mi.mesh = mesh()
	mi.material_override = material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_transform = Transform3D(b, o)
	var step := func(tt: float) -> void:
		var wob := Basis(side, 0.16 * exp(-tt * 9.0) * sin(tt * 80.0))
		var s := 1.0 - smoothstep(STICK, STICK + 0.1, tt)
		mi.global_transform = Transform3D((wob * b).scaled(Vector3.ONE * maxf(s, 0.001)), pos + wob * (o - pos) * s)
	var tw := mi.create_tween()
	tw.tween_method(step, 0.0, STICK + 0.1, STICK + 0.1)
	tw.tween_callback(mi.queue_free)
	var bseed := rng.randi()
	var go := func() -> void:
		if is_instance_valid(parent):
			burst(parent, at, flat, n, count, bseed)
	var later := mi.create_tween()
	later.tween_interval(STICK)
	later.tween_callback(go)


# His Halo of blades, let go: ghostly blades lying on the surface sweeping out from the spot (long and short by turns),
# a slow sunburst over it, a ring of gold spreading, runes of light rising.
static func burst(parent: Node, at: Vector3, flat: Basis, n: Vector3, count: float, bseed: int) -> void:
	var P = _P()
	var rng := RandomNumberGenerator.new()
	rng.seed = bseed
	var q: Mesh = P._quad()
	var blades := 12 if count >= 0.9 else 8
	var a0 := rng.randf() * TAU
	for i in blades:
		var a := a0 + TAU * i / blades
		var out := flat.x * cos(a) + flat.y * sin(a)
		var s := 0.26 if i % 2 == 0 else 0.19
		P._fly(parent, q, sprite_mat(2, Color(0.82, 0.86, 1.0, 0.9), 1.7, false), at - n * 0.03 + out * 0.14, {
			"basis": Basis(out.cross(n), out, n), "vel": out * (2.0 if i % 2 == 0 else 1.6), "drag": 2.6,
			"life": 0.62, "s0": s, "s1": s * 1.15})
	P._fly(parent, q, P._sprite_mat(5, Color(1.0, 0.9, 0.62, 0.5), 1.5), at + n * 0.3, {"life": 0.6, "s0": 0.4, "s1": 1.4, "spin": 0.4})
	P._fly(parent, q, P._sprite_mat(3, Color(1.0, 0.8, 0.42, 0.8), 1.8, false), at - n * 0.025, {
		"basis": flat, "life": 0.55, "s0": 0.3, "s1": 2.1})
	for i in int(5 * count) + 1:
		P._fly(parent, q, sprite_mat(1, Color(RUNE.r, RUNE.g, RUNE.b, 0.95), 1.9), at + n * 0.08 + _rdir(rng) * 0.15, {
			"vel": n * 0.3 + Vector3(0, 0.45, 0) + _rdir(rng) * 0.2, "drag": 1.2, "life": rng.randf_range(0.9, 1.2),
			"s0": 0.11, "s1": 0.05, "sway": 0.05, "spin": rng.randf_range(-0.5, 0.5), "spin0": rng.randf() * TAU})


static func _rdir(rng: RandomNumberGenerator) -> Vector3:
	var v := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
	return v.normalized() if v.length() > 0.01 else Vector3.UP


# ---------------------------------- the dagger ----------------------------------

# One mesh, one surface, in metres (x K), the spin centre at the foot of the blade. UV2.x says what each part is
# (0 blade, 1 gold, 2 grip, 3 gem); on the blade UV.x runs edge to edge (-1 .. 1, 0 the spine) and UV.y base to tip.
# 320 triangles.
static func mesh() -> Mesh:
	return _cached("mesh", func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# the blade: four faces round a diamond section, each flat
		for k in BLADE.size() - 1:
			var s0 := _section(BLADE[k])
			var s1 := _section(BLADE[k + 1])
			var v0: float = BLADE[k][0] / BLADE_LEN
			var v1: float = BLADE[k + 1][0] / BLADE_LEN
			for f in 4:
				var g := (f + 1) % 4
				var out := Vector3(s0[f].x + s0[g].x, 0.0, s0[f].z + s0[g].z)
				var ua := _across(f)
				var ub := _across(g)
				var a := [s0[f], Vector2(ua, v0)]
				var b := [s0[g], Vector2(ub, v0)]
				var c := [s1[g], Vector2(ub, v1)]
				var d := [s1[f], Vector2(ua, v1)]
				_tri(st, a, b, c, out, 0)
				_tri(st, a, c, d, out, 0)
		# the guard: a gold bar, and a wing of three feathers rising from each end toward the blade (each its own depth:
		# feathers lying in one plane would fight)
		_box(st, Vector3(0, -0.002, 0), Vector3(0.03, 0.007, 0.008), 1)
		for sd in [1.0, -1.0]:
			for i in 3:
				var root := Vector2(0.027 * sd, -0.002 + i * 0.002)
				var ang := deg_to_rad(30.0 + 22.0 * i)
				var dd := Vector2(cos(ang) * sd, sin(ang))
				var e: Vector2 = Vector2(-dd.y, dd.x) * sd
				var ln: float = [0.042, 0.036, 0.028][i]
				var w: float = [0.012, 0.011, 0.0095][i]
				var z := (i - 1) * 0.0016
				var pts := [root - e * w * 0.3, root + dd * ln * 0.3 - e * w * 0.5, root + dd * ln * 0.72 - e * w * 0.5,
						root + dd * ln * 0.93 - e * w * 0.25, root + dd * ln + e * w * 0.1, root + dd * ln * 0.9 + e * w * 0.42,
						root + dd * ln * 0.55 + e * w * 0.5, root + e * w * 0.3]
				for j in range(1, pts.size() - 1):
					_tri(st, [Vector3(pts[0].x, pts[0].y, z) * K, Vector2.ZERO], [Vector3(pts[j].x, pts[j].y, z) * K, Vector2.ZERO],
							[Vector3(pts[j + 1].x, pts[j + 1].y, z) * K, Vector2.ZERO], Vector3.BACK, 1)
		_lathe(st, GRIP, 8, 2)
		_lathe(st, POMMEL, 10, 1)
		for sz in [1.0, -1.0]:
			_ellipsoid(st, Vector3(0, -0.084, 0.0118 * sz), Vector3(0.0058, 0.0058, 0.0042), 8, 4, 3)
		return st.commit())


static func _section(row: Array) -> Array:
	var y: float = row[0]
	var hw: float = row[1]
	var ht: float = row[2]
	return [Vector3(hw, y, 0) * K, Vector3(0, y, ht) * K, Vector3(-hw, y, 0) * K, Vector3(0, y, -ht) * K]


static func _across(i: int) -> float:
	return [1.0, 0.0, -1.0, 0.0][i]


# A flat triangle facing `out`, written so its front faces out (Godot's front faces wind clockwise).
static func _tri(st: SurfaceTool, a: Array, b: Array, c: Array, out: Vector3, part: int) -> void:
	var face: Vector3 = (b[0] - a[0]).cross(c[0] - a[0])
	if face.length() < 1e-12:
		return
	var nrm := face.normalized()
	var tri := [a, c, b] if face.dot(out) > 0.0 else [a, b, c]
	if nrm.dot(out) < 0.0:
		nrm = -nrm
	for v in tri:
		_vert(st, v[0], nrm, v[1], part)


static func _vert(st: SurfaceTool, at: Vector3, nrm: Vector3, uv: Vector2, part: int) -> void:
	st.set_normal(nrm)
	st.set_uv(uv)
	st.set_uv2(Vector2(part, 0))
	st.add_vertex(at)


static func _box(st: SurfaceTool, c: Vector3, h: Vector3, part: int) -> void:
	for ax in 3:
		for sg in [1.0, -1.0]:
			var nn := Vector3.ZERO
			nn[ax] = sg
			var u := Vector3.ZERO
			u[(ax + 1) % 3] = h[(ax + 1) % 3]
			var v := Vector3.ZERO
			v[(ax + 2) % 3] = h[(ax + 2) % 3]
			var m: Vector3 = c + nn * h[ax]
			var q: Array = [m - u - v, m + u - v, m + u + v, m - u + v]
			_tri(st, [q[0] * K, Vector2.ZERO], [q[1] * K, Vector2.ZERO], [q[2] * K, Vector2.ZERO], nn, part)
			_tri(st, [q[0] * K, Vector2.ZERO], [q[2] * K, Vector2.ZERO], [q[3] * K, Vector2.ZERO], nn, part)


# A smooth solid of revolution about Y ([radius, y] from the bottom up), faces outward.
static func _lathe(st: SurfaceTool, prof: Array, n: int, part: int) -> void:
	var nr := []
	for k in prof.size():
		var a: Array = prof[maxi(k - 1, 0)]
		var b: Array = prof[mini(k + 1, prof.size() - 1)]
		var d := Vector2(b[0] - a[0], b[1] - a[1]).normalized()
		nr.append(Vector2(d.y, -d.x))
	for k in prof.size() - 1:
		for i in n:
			var q := []
			for c in [[k, i], [k, i + 1], [k + 1, i + 1], [k + 1, i]]:
				var ang: float = TAU * c[1] / n
				var pr: Array = prof[c[0]]
				var nn: Vector2 = nr[c[0]]
				q.append([Vector3(cos(ang) * pr[0], pr[1], sin(ang) * pr[0]) * K,
						Vector3(cos(ang) * nn.x, nn.y, sin(ang) * nn.x).normalized(), Vector2(float(c[1]) / n, float(c[0]) / (prof.size() - 1))])
			for t in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
				var face: Vector3 = (t[1][0] - t[0][0]).cross(t[2][0] - t[0][0])
				if face.length() < 1e-12:
					continue
				var out: Vector3 = t[0][1] + t[1][1] + t[2][1]
				for v in ([t[0], t[2], t[1]] if face.dot(out) > 0.0 else t):
					_vert(st, v[0], v[1], v[2], part)


static func _ellipsoid(st: SurfaceTool, c: Vector3, r: Vector3, seg: int, rings: int, part: int) -> void:
	var pt := func(i: int, j: int) -> Array:
		var th := PI * j / rings
		var ph := TAU * i / seg
		var u := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
		return [(c + u * r) * K, (u / r).normalized(), Vector2(float(i) / seg, float(j) / rings)]
	for j in rings:
		for i in seg:
			var q := [pt.call(i, j), pt.call(i + 1, j), pt.call(i + 1, j + 1), pt.call(i, j + 1)]
			for t in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
				var face: Vector3 = (t[1][0] - t[0][0]).cross(t[2][0] - t[0][0])
				if face.length() < 1e-14:
					continue
				var out: Vector3 = t[0][1] + t[1][1] + t[2][1]
				for v in ([t[0], t[2], t[1]] if face.dot(out) > 0.0 else t):
					_vert(st, v[0], v[1], v[2], part)


static func material() -> ShaderMaterial:
	return _cached("mat", func():
		var m := ShaderMaterial.new()
		var s: Shader = load("res://scripts/shader_ahead.gd").of(DAGGER_SHADER)
		m.shader = s
		m.set_shader_parameter("k", K)
		return m)


# shape 0 the whirl of its sweep (turning with it), 1 a rune of light, 2 a ghostly blade (pointing +y).
static func sprite_mat(shape: int, c: Color, boost: float, face_cam := true) -> ShaderMaterial:
	return _cached("sprite_%d_%s_%.2f_%s" % [shape, c.to_html(), boost, face_cam], func():
		var m := ShaderMaterial.new()
		m.shader = _cached("sprite_shader", func():
			var s: Shader = load("res://scripts/shader_ahead.gd").of(SPRITE_SHADER)
			return s)
		m.set_shader_parameter("col", c)
		m.set_shader_parameter("boost", boost)
		m.set_shader_parameter("shape", shape)
		m.set_shader_parameter("face_cam", face_cam)
		return m)


# The dagger's surfaces, colours as seen (doom_herald.gd PALETTE), made linear once. Blade: blackened gunmetal with a
# faint grain along it, the last of each edge scraped bright, a line of runes glowing down the flat (each a crescent
# round a dot and a dot below, curves only; seen too small to draw, they fade to a soft line so nothing glitters).
const DAGGER_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, specular_schlick_ggx;
uniform float k = 1.2;
varying flat float part;
varying vec3 lp;
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
float hh(float x) {
	uint h = uint(int(x) + 65536) * 1597334677u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	h ^= h >> 13u;
	return float(h & 65535u) / 65535.0;
}
void vertex() {
	part = UV2.x + 0.5;
	lp = VERTEX / k;
}
void fragment() {
	int pt = int(part);
	vec3 c;
	float metal = 0.0;
	float rough = 0.5;
	vec3 glow = vec3(0.0);
	if (pt == 0) {
		float across = abs(UV.x);
		float grain = 0.5 + 0.5 * sin(UV.y * 420.0 + hh(floor(UV.x * 30.0)) * 6.0);
		c = mix(vec3(0.1, 0.11, 0.13), vec3(0.27, 0.29, 0.33), 0.55 + 0.25 * grain);
		float edge = smoothstep(0.8, 0.96, across);
		c = mix(c, vec3(0.74, 0.77, 0.82), edge);
		metal = mix(0.7, 0.9, edge);
		rough = mix(0.42, 0.22, edge);
		// the runes: one to a cell down the middle of the flat
		float g = UV.y * 6.0 - 0.6;
		float cell = floor(g);
		vec2 q = vec2(UV.x * 1.25, (fract(g) - 0.5) * 2.0);
		float gap = hh(cell * 3.0 + 7.0) * 6.2832;
		float ra = atan(q.y, q.x);
		float dd = abs(sin((ra - gap) * 0.5)) * 2.0;
		float ring = (1.0 - smoothstep(0.1, 0.19, abs(length(q) - 0.5))) * smoothstep(0.55, 0.8, dd);
		float dotc = 1.0 - smoothstep(0.1, 0.17, length(q - 0.5 * vec2(cos(gap), sin(gap))));
		float dot2 = 1.0 - smoothstep(0.07, 0.13, length(q - vec2(0.0, -0.82)));
		float rune = max(ring, max(dotc, dot2)) * step(0.0, cell) * step(cell, 3.5);
		float tiny = smoothstep(0.12, 0.35, fwidth(g));
		rune = mix(rune, 0.32 * (1.0 - smoothstep(0.2, 0.6, across)) * step(0.0, g) * step(g, 4.5), tiny);
		vec3 rc = vec3(0.663, 0.863, 1.0);
		c = mix(c, rc * 0.6, rune * 0.7);
		glow = L(rc) * rune * 1.6;
	} else if (pt == 1) {
		c = vec3(0.96, 0.79, 0.42);
		metal = 0.6;
		rough = 0.32;
		glow = L(c) * 0.12;
	} else if (pt == 2) {
		float ang = atan(lp.z, lp.x);
		float s = fract(lp.y / 0.0075 + ang / 6.2832);
		float band = smoothstep(0.72, 0.92, s);
		band = mix(band, 0.25, smoothstep(0.15, 0.4, fwidth(lp.y / 0.0075)));
		c = mix(vec3(0.2, 0.13, 0.42), vec3(0.067, 0.04, 0.14), band);
		rough = 0.82;
	} else {
		c = vec3(0.56, 0.85, 1.0);
		rough = 0.12;
		glow = L(c) * 1.3;
	}
	ALBEDO = L(c);
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = 0.6;
	EMISSION = glow;
	RIM = 0.2;
	RIM_TINT = 0.5;
}
"""

# Its sprites (as projectile.gd SPRITE_SHADER, with `fade` and `spin` set by Projectile._fly).
const SPRITE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform float boost = 1.5;
uniform int shape = 0;
uniform bool face_cam = true;
instance uniform float fade = 1.0;
instance uniform float spin = 0.0;

void vertex() {
	if (face_cam) {
		mat4 mv = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = mv * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
				vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
				vec4(0.0, 0.0, 0.0, 1.0));
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	}
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float cs = cos(spin);
	float sn = sin(spin);
	p = vec2(cs * p.x - sn * p.y, sn * p.x + cs * p.y);
	float r = length(p);
	float ang = atan(p.y, p.x);
	float a = 0.0;
	float hot = 0.0;
	if (shape == 0) {
		// the whirl of a blade turning end over end (the quad turns with it: the tip at +y moving toward +x, the
		// pommel at -y): a faint swept fan and a brighter arc trailing each end, gone well before the next turn
		float d1 = mod(ang - 1.5708, 6.2832);
		float d2 = mod(ang + 1.5708, 6.2832);
		float fan = smoothstep(0.12, 0.3, r) * (1.0 - smoothstep(0.86, 0.97, r)) * exp(-d1 * 2.2) * 0.3;
		float arc = exp(-pow(abs((r - 0.9) * 14.0), 2.0)) * exp(-d1 * 1.5) * 0.65;
		float fan2 = smoothstep(0.1, 0.2, r) * (1.0 - smoothstep(0.46, 0.56, r)) * exp(-d2 * 2.6) * 0.22;
		a = fan + arc + fan2;
		hot = arc;
	} else if (shape == 1) {
		// a rune of his: a crescent round a dot, a dot beside it (curves and dots only)
		float dd = abs(sin((ang - 0.6) * 0.5)) * 2.0;
		float ring = (1.0 - smoothstep(0.12, 0.2, abs(r - 0.5))) * smoothstep(0.5, 0.75, dd);
		float d0 = 1.0 - smoothstep(0.1, 0.18, length(p - 0.5 * vec2(cos(0.6), sin(0.6))));
		float d1 = 1.0 - smoothstep(0.08, 0.15, length(p - vec2(-0.1, -0.05)));
		hot = max(ring, max(d0, d1));
		a = hot + 0.3 * pow(max(0.0, 1.0 - r), 2.0);
	} else {
		// a ghostly blade pointing +y: a tapering blade, a guard, a grip and a round pommel; bright at its outline,
		// a soft fill and a glow round it
		float w = 0.15 * clamp((0.88 - p.y) / 0.55, 0.0, 1.0);
		float blade = max(abs(p.x) - w, max(-0.12 - p.y, p.y - 0.88));
		float guard = length(max(abs(p - vec2(0.0, -0.16)) - vec2(0.34, 0.035), 0.0)) - 0.02;
		float grip = max(abs(p.x) - 0.06, abs(p.y + 0.39) - 0.2);
		float pom = length(p - vec2(0.0, -0.66)) - 0.085;
		float d = min(min(blade, guard), min(grip, pom));
		float fill = 1.0 - smoothstep(-0.01, 0.02, d);
		float edge = 1.0 - smoothstep(0.0, 0.045, abs(d + 0.02));
		hot = edge;
		a = max(fill * 0.45, edge) + 0.3 * exp(-max(d, 0.0) * 14.0) * (1.0 - fill);
		a *= 1.0 - smoothstep(0.9, 1.0, r);
	}
	vec3 c = mix(col.rgb, vec3(1.0), clamp(hot, 0.0, 1.0) * 0.45);
	ALBEDO = c * boost;
	ALPHA = clamp(a * col.a * fade, 0.0, 1.0);
}
"""
