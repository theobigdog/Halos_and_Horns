# The Harpist's blessing (Dec 22, one of the six new angels' own): "harp_note", open to every angel like the others; her
# matching set brings it (Characters.OWN_TRAILS). Looks only: projectile.gd flies it, hits with it and hurts with it
# exactly as it does every other blessing; this file only draws it.
#  - in flight: a little golden lyre that is also a note (~0.3 m): two curved arms rising out of a tilted note head, the
#    left ending in a scroll, the right in a note's flag, a crossbar between them and four bright strings; it bobs and
#    sways, turned to face you;
#  - behind it (projectile.gd RIBBON_SHADER style 19): five golden staff lines waving gently, little notes sitting on them;
#    motes: tiny gold notes and soft specks of light;
#  - where it lands: its strings snap: they open in a soft fan of gold, a few curling away, the lyre tumbling off and
#    shrinking; two soft rings spread over the surface.
# Nothing flashes: every glow is steady or fades over a third of a second or more. No per-instance uniforms (projectile.gd
# _plain_mat). Visual randomness: each throw's own generator. Sounds: blessing_sounds.gd _harp_throw / _harp_impact.
extends RefCounted

const RollingPin = preload("res://scripts/rolling_pin.gd")   # (its _lathe)
const GOLD := Color("#ffd76a")
const PALE := Color("#fff2c4")

static var _cache := {}


static func _P():
	return load("res://scripts/projectile.gd")


static func _cached(key: String, make: Callable):
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


static func sprite_mat(shape: int, c: Color, boost := 1.1, face_cam := true) -> ShaderMaterial:
	return _P()._plain_mat("harp", SHAPES, shape, c, boost, face_cam)


# ---------------------------------- in flight ----------------------------------

static func make(p: Node3D) -> void:
	var body: Node3D = p.get("_body")
	p.call("_mesh_child", body, mesh(), material())
	var strings: MeshInstance3D = p.call("_mesh_child", body, _P()._quad(), sprite_mat(1, PALE, 1.25, false))
	strings.scale = Vector3.ONE * 0.2
	strings.position = Vector3(0.0, 0.0, 0.0)
	p.call("_plain_sprite", sprite_mat(0, Color(GOLD.r, GOLD.g, GOLD.b, 0.2)), 0.6)


# Each frame: turned to face you, swaying as if to its own tune.
static func spin(p: Node3D, _dir: Vector3) -> void:
	var body: Node3D = p.get("_body")
	var t: float = p.get("_t")
	var face: Basis = p.call("_face_cam")
	body.basis = face * Basis(Vector3.UP, sin(t * 3.4) * 0.55) * Basis(Vector3.BACK, sin(t * 5.2) * 0.28)
	body.position = Vector3(0, sin(t * 6.4) * 0.025, 0)


static func mote(p: Node3D, parent: Node, at: Vector3) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var jit: Vector3 = p.call("_rand_dir") * 0.09
	if rng.randf() < 0.45:
		P._fly(parent, P._quad(), sprite_mat(2, GOLD, 1.2), at + jit, {"plain": true,
			"vel": p.call("_rand_dir") * 0.15 + Vector3(0, 0.3, 0), "drag": 1.3, "life": rng.randf_range(0.7, 1.0),
			"s0": rng.randf_range(0.08, 0.11), "s1": 0.06, "sway": 0.04, "spin": rng.randf_range(-0.5, 0.5), "spin0": rng.randf_range(-0.3, 0.3)})
	else:
		P._fly(parent, P._quad(), sprite_mat(0, PALE, 1.3), at + jit, {"plain": true,
			"vel": p.call("_rand_dir") * 0.2, "drag": 1.5, "life": rng.randf_range(0.5, 0.8), "s0": rng.randf_range(0.04, 0.07), "s1": 0.02})


# ---------------------------------- where it lands ----------------------------------

static func impact(p: Node3D, parent: Node, pos: Vector3, n: Vector3, on_demon: bool, count: float) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var q: Mesh = P._quad()
	var flat: Basis = P._flat_basis(n)
	var at := pos + n * 0.05
	var stand: Array = P._stand(parent, n)
	# the fan of strings, opening (its foot on the surface: the sprite's lower edge)
	P._fly(parent, q, sprite_mat(3, GOLD, 1.25), pos + n * 0.04 + stand[1] * 0.42, {"plain": true, "life": 0.85, "s0": 1.0, "s1": 1.0,
		"par": [0.05, 1.0], "spin0": stand[0]})
	for i in 2:
		P._fly(parent, q, sprite_mat(4, Color(PALE.r, PALE.g, PALE.b, 0.6 - 0.2 * i), 1.1, false), pos + n * (0.015 + 0.004 * i), {"plain": true,
			"basis": flat, "life": 0.55 + 0.25 * i, "s0": 0.15, "s1": 1.15 - 0.3 * i})
	# strings curling away
	for i in int(5 * count) + 1:
		P._fly(parent, string_mesh(), material(), at + n * 0.05, {"solid": true,
			"vel": (_rdir(rng) + n * 1.2).normalized() * rng.randf_range(0.9, 1.7), "grav": 3.0, "drag": 1.2,
			"life": rng.randf_range(0.6, 0.85), "s0": rng.randf_range(0.7, 1.1), "rot": _rdir(rng) * 5.0,
			"basis": Basis.from_euler(_rdir(rng) * 3.0)})
	# the lyre, tumbling off
	var body: Node3D = p.get("_body")
	P._fly(parent, mesh(), material(), at + n * 0.1, {"solid": true, "vel": n * 1.9 + _rdir(rng) * 0.5, "grav": 6.5, "life": 0.7,
		"s0": 0.95, "s1": 0.7, "rot": Vector3(rng.randf_range(-3, 3), rng.randf_range(-3, 3), rng.randf_range(3, 5)),
		"basis": body.basis if is_instance_valid(body) else Basis()})
	for i in int(4 * count) + 1:
		P._fly(parent, q, sprite_mat(2, GOLD, 1.2), at + n * 0.1 + _rdir(rng) * 0.1, {"plain": true,
			"vel": n * 0.4 + Vector3(0, 0.5, 0) + _rdir(rng) * 0.4, "drag": 1.3, "life": rng.randf_range(0.8, 1.1), "s0": 0.13, "s1": 0.09,
			"sway": 0.05, "spin": rng.randf_range(-0.5, 0.5), "spin0": 0.0})


static func _rdir(rng: RandomNumberGenerator) -> Vector3:
	var v := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
	return v.normalized() if v.length() > 0.01 else Vector3.UP


# ---------------------------------- the lyre ----------------------------------

const ARM := [Vector2(0.012, -0.108), Vector2(0.058, -0.092), Vector2(0.09, -0.045), Vector2(0.08, 0.015), Vector2(0.06, 0.062), Vector2(0.066, 0.118)]
const SCROLL := [Vector2(0.066, 0.118), Vector2(0.085, 0.139), Vector2(0.113, 0.133), Vector2(0.116, 0.108), Vector2(0.098, 0.1)]
const FLAG := [Vector2(0.066, 0.114), Vector2(0.094, 0.098), Vector2(0.123, 0.07), Vector2(0.133, 0.03), Vector2(0.118, -0.014)]


static func mesh() -> Mesh:
	return _cached("mesh", func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ra := func(u: float) -> Vector2: return Vector2.ONE * lerpf(0.0125, 0.0082, u)
		for side in [-1.0, 1.0]:
			tube(st, _path(ARM, side, 4), ra, 8)
		tube(st, _path(SCROLL, -1.0, 4), func(u: float) -> Vector2: return Vector2.ONE * lerpf(0.0082, 0.0062, u), 8)
		# the flag: broad where it leaves the stem, thin at its tip
		tube(st, _path(FLAG, 1.0, 4), func(u: float) -> Vector2: return Vector2(lerpf(0.0125, 0.003, pow(u, 0.9)), lerpf(0.007, 0.003, u)), 8)
		_ball(st, Vector3(0.066, 0.12, 0.0), Basis.from_scale(Vector3.ONE * 0.012), 6, 10)   # (the stem's top, round)
		# the crossbar, a knob at each end
		tube(st, [Vector3(-0.086, 0.074, 0.0), Vector3(0.0, 0.08, 0.0), Vector3(0.086, 0.086, 0.0)], func(_u: float) -> Vector2: return Vector2.ONE * 0.0072, 8)
		for side in [-1.0, 1.0]:
			_ball(st, Vector3(0.088 * side, 0.08 + 0.006 * side, 0.0), Basis.from_scale(Vector3.ONE * 0.0115), 6, 10)
		# the note head the arms grow from
		_ball(st, Vector3(0.0, -0.112, 0.0), Basis(Vector3.BACK, 0.34) * Basis.from_scale(Vector3(0.056, 0.037, 0.03)), 10, 18)
		return st.commit())


# A snapped string: a thin curl.
static func string_mesh() -> Mesh:
	return _cached("string", func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pts := []
		for i in 13:
			var u := i / 12.0
			var a := u * u * 4.2
			pts.append(Vector3(0.16 * u - 0.03 * u * u + sin(a) * 0.03 * u, (1.0 - cos(a)) * 0.032, 0.01 * sin(u * 5.0)))
		tube(st, pts, func(u: float) -> Vector2: return Vector2.ONE * lerpf(0.0036, 0.002, u), 6)
		return st.commit())


# A smooth line through flat points (cubic), mirrored by `side`.
static func _path(pts: Array, side: float, per: int) -> Array:
	var out := []
	for i in pts.size() - 1:
		var a: Vector2 = pts[maxi(i - 1, 0)]
		var b: Vector2 = pts[i]
		var c: Vector2 = pts[i + 1]
		var d: Vector2 = pts[mini(i + 2, pts.size() - 1)]
		for k in per + (1 if i == pts.size() - 2 else 0):
			var v := b.cubic_interpolate(c, a, d, float(k) / per)
			out.append(Vector3(v.x * side, v.y, 0.0))
	return out


# A round (or oval) tube along `pts`, its ends closed unless they are hidden (`caps` false). rad(u) -> its half widths: across the line, and along Z.
static func tube(st: SurfaceTool, pts: Array, rad: Callable, segs: int, part := 0, caps := true) -> void:
	var rows := []
	for i in pts.size():
		var tan: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := tan.cross(Vector3.BACK)
		x = x.normalized() if x.length() > 0.05 else tan.cross(Vector3.RIGHT).normalized()
		var y := x.cross(tan).normalized()
		var r: Vector2 = rad.call(float(i) / (pts.size() - 1))
		var row := []
		for j in segs + 1:
			var a := TAU * j / segs
			row.append([pts[i] + x * cos(a) * r.x + y * sin(a) * r.y, (x * cos(a) * r.y + y * sin(a) * r.x).normalized()])
		if i == 0 and caps:
			rows.append(row.map(func(_v): return [pts[0] - tan * r.y * 0.6, -tan]))
		rows.append(row)
		if i == pts.size() - 1 and caps:
			rows.append(row.map(func(_v): return [pts[i] + tan * r.y * 0.6, tan]))
	skin(st, rows, part)


# An egg: a unit ball through `b`, at `at`.
static func _ball(st: SurfaceTool, at: Vector3, b: Basis, rings: int, segs: int, part := 0) -> void:
	var nb := b.inverse().transposed()
	var rows := []
	for i in rings + 1:
		var row := []
		for j in segs + 1:
			var d := Vector3(sin(PI * i / rings) * cos(TAU * j / segs), cos(PI * i / rings), sin(PI * i / rings) * sin(TAU * j / segs))
			row.append([at + b * d, (nb * d).normalized()])
		rows.append(row)
	skin(st, rows, part)


# Skins rows of [point, normal], every face turned the way its normals point. `part` goes into UV2.x (`y` into UV2.y, when
# a point has a third entry).
static func skin(st: SurfaceTool, rows: Array, part := 0) -> void:
	for i in rows.size() - 1:
		for j in rows[i].size() - 1:
			var q := [rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j]]
			for t in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
				var face: Vector3 = (t[1][0] - t[0][0]).cross(t[2][0] - t[0][0])
				if face.length() < 1e-12:
					continue
				var out: Vector3 = t[0][1] + t[1][1] + t[2][1]
				for v in ([t[0], t[2], t[1]] if face.dot(out) > 0.0 else t):
					st.set_normal(v[1])
					st.set_uv2(Vector2(part, v[2] if v.size() > 2 else 0.0))
					st.add_vertex(v[0])


static func material() -> ShaderMaterial:
	return _cached("mat", func():
		var m := ShaderMaterial.new()
		var s: Shader = load("res://scripts/shader_ahead.gd").of(GOLD_SHADER)
		m.shader = s
		return m)


# Warm gold, colours as seen: deeper where it turns away, a touch of its own light so it never goes brown in shade.
const GOLD_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque, specular_schlick_ggx;
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	vec3 c = L(mix(vec3(0.86, 0.55, 0.16), vec3(1.0, 0.84, 0.42), smoothstep(0.1, 0.8, ndv)));
	// (a soft sheen where it faces up, painted: it stays put as the lyre sways)
	c = mix(c, L(vec3(1.0, 0.95, 0.74)), smoothstep(0.35, 0.85, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y) * 0.6);
	ALBEDO = c;
	METALLIC = 0.45;
	ROUGHNESS = 0.34;
	SPECULAR = 0.5;
	EMISSION = c * 0.38;
}
"""

const SHAPES := """
	if (shape == 1) {
		// the four strings between the crossbar and the note head; too small to draw, they run together into a faint sheen
		vec2 q = p * 0.1;
		float w = max(0.0021, fwidth(q.x) * 0.8);
		float s = 0.0;
		for (int i = 0; i < 4; i++) {
			float dx = (q.x - (-0.03 + 0.02 * float(i)) * (0.86 + 1.4 * (q.y + 0.09))) / w;
			s += exp(-dx * dx);
		}
		a = min(s * 0.0021 / w, 1.0) * smoothstep(-0.086, -0.08, q.y) * (1.0 - smoothstep(0.076, 0.082, q.y));
	} else if (shape == 2) {
		// a tiny eighth note
		vec2 e = p - vec2(-0.2, -0.55);
		e = vec2(e.x * 0.94 + e.y * 0.34, -e.x * 0.34 + e.y * 0.94);
		float d = length(e / vec2(0.34, 0.24)) - 1.0;
		a = 1.0 - smoothstep(-0.1, 0.12, d);
		a = max(a, (1.0 - smoothstep(0.05, 0.1, abs(p.x - 0.08))) * step(-0.55, p.y) * (1.0 - smoothstep(0.68, 0.74, p.y)));
		float fy = (0.7 - p.y) / 0.75;
		float fx = 0.08 + 0.5 * sqrt(clamp(fy, 0.0, 1.0)) * (1.0 - 0.35 * fy);
		a = max(a, (1.0 - smoothstep(0.05, 0.13, abs(p.x - fx) - 0.06 * (1.0 - fy))) * smoothstep(-0.02, 0.05, fy) * (1.0 - smoothstep(0.75, 1.0, fy)));
	} else if (shape == 3) {
		// the strings letting go: seven of them opening in a fan from the foot of the sprite, their ends curling over, a soft
		// gold sheen between (`par` 0..1: how far it has opened)
		vec2 q = p - vec2(0.0, -0.84);
		float rr = length(q);
		float open = 1.0 - pow(max(1.0 - par, 0.0), 3.0);
		float an = atan(q.x, q.y) / mix(0.25, 1.0, open);
		float len = 1.5 * mix(0.3, 1.0, open);
		float x = clamp(rr / len, 0.0, 1.5);
		float s = 0.0;
		for (int i = -3; i <= 3; i++) {
			float k = float(i);
			float lk = 1.0 - 0.05 * k * k * 0.5;
			float line = an - k * 0.3 - (k == 0.0 ? 0.12 : sign(k) * 0.2) * pow(max(x / lk, 0.0), 3.0);
			float d = line * mix(0.25, 1.0, open) * rr;
			float w = max(0.017 * (1.0 - 0.4 * x), fwidth(rr) * 0.7);
			s += exp(-d * d / (w * w)) * (1.0 - smoothstep(lk - 0.12, lk, x));
		}
		float sheen = (1.0 - smoothstep(0.5, 1.2, abs(an))) * (1.0 - smoothstep(0.25, 1.0, x)) * 0.3;
		a = (min(s, 1.0) * 0.95 + sheen) * smoothstep(0.02, 0.12, rr) * smoothstep(-0.02, 0.05, q.y);
		c = mix(c, vec3(1.0, 0.92, 0.7), min(s, 1.0) * 0.6);
	} else if (shape == 4) {
		float d = (r - 0.82) * 9.0;
		a = exp(-d * d);
	}
"""
