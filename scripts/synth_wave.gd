# The Oddest Cadet's blessing (Dec 26): "synth_wave", open to every angel like the others; the cadet's matching set brings it
# (Characters.OWN_TRAILS). Looks only: projectile.gd flies it, hits with it and hurts with it exactly as it does every other
# blessing; this file only draws it. A note played on the cadet's instrument (cadet_look.gd: its lights, its wave).
#  - in flight: a smooth ball of amber light (~0.2 m), pale and hot in its middle, a soft wave running round its waist. A thin
#    ring turns round it whose line is itself a running sine wave; a smaller cyan one crosses it;
#  - behind it (projectile.gd RIBBON_SHADER style 26): the note drawn out in the air, a clean amber sine line with a cyan and a
#    pink harmonic beside it; motes: short round-ended bars of light, like notes on a piano roll;
#  - where it lands: rings of sound wave open on the surface one after another, and a row of bars springs up out of it, each
#    higher than the last, an arpeggio.
# Nothing flashes: every light swells and fades over a third of a second or more. No per-instance uniforms (projectile.gd
# _plain_mat). Visual randomness: each throw's own generator. Sounds: blessing_sounds.gd _synth_throw / _synth_impact.
extends RefCounted

const L = preload("res://scripts/tall/cadet_look.gd")
const R := 0.1                   # the ball (m)
# each ring: radius, how far its wave swings, how many waves go round it, its line's thickness (half), how fast the wave runs
const RINGS := [[0.178, 0.0135, 12.0, 0.0056, 0.6], [0.143, 0.009, 9.0, 0.004, -0.7]]
const SEG := 144                 # round a ring
const SIDES := 6                 # round its line
const BARS := 7                  # notes in the arpeggio (Medium)

static var _cache := {}


static func _P():
	return load("res://scripts/projectile.gd")


static func _cached(key: String, make: Callable):
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


# The cadet's lights: 0 amber, 1 cyan, 2 pink.
static func light(i: int) -> Color:
	return L.hex("angel", ["light", "light2", "light3"][i % 3])


static func sprite_mat(shape: int, c: Color, boost := 1.0, face_cam := true) -> ShaderMaterial:
	return _P()._plain_mat("synth", SHAPES, shape, c, boost, face_cam)


# ---------------------------------- in flight ----------------------------------

static func make(p: Node3D) -> void:
	p.call("_mesh_child", p.get("_body"), ball_mesh(), ball_mat())
	var extras: Array = p.get("_extras")
	for i in 2:
		extras.append(p.call("_mesh_child", p, ring_mesh(), ring_mat(i)))
	# (its glow stands behind the ball, whichever way you look)
	var c := light(0)
	var glow: MeshInstance3D = p.call("_mesh_child", p, _cached("behind", func():
		var q := QuadMesh.new()
		q.center_offset = Vector3(0, 0, -0.3)
		return q), sprite_mat(0, Color(c.r, c.g, c.b, 0.42), 1.0))
	glow.scale = Vector3.ONE * 0.62


# Each frame: the ball upright, its rings turning round it, each leaning a set way off from whoever looks: edge-on, a ring's
# wave is only a scribble, so neither ever gets there, and they always cross.
static func spin(p: Node3D, _dir: Vector3) -> void:
	var t: float = p.get("_t")
	var extras: Array = p.get("_extras")
	var face: Basis = p.call("_face_cam")
	(p.get("_body") as Node3D).basis = face * Basis(Vector3.BACK, 0.3 * sin(t * 1.3))
	for i in 2:
		var a := t * 1.7 + i * 1.75
		(extras[i] as Node3D).basis = face * Basis(Vector3(cos(a), sin(a), 0.0), [0.8, -1.0][i] + 0.1 * sin(t * 1.9 + i)) * Basis(Vector3.RIGHT, PI * 0.5)


# A mote shed behind it: a note bar, level, left hanging where it was played.
static func mote(p: Node3D, parent: Node, at: Vector3) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var r := rng.randf()
	var c := light(0 if r < 0.5 else (1 if r < 0.76 else 2))
	var s := rng.randf_range(0.11, 0.17)
	var long := rng.randf_range(0.35, 1.0)
	P._fly(parent, P._quad(), sprite_mat(1, Color(c.r, c.g, c.b, 1.0), 1.25), at + (p.call("_rand_dir") as Vector3) * 0.15, {"plain": true,
		"vel": p.call("_rand_dir") * 0.12 + Vector3(0, 0.2, 0), "drag": 1.2, "life": rng.randf_range(0.8, 1.15),
		"s0": s, "s1": s * 0.9, "par": [long, long], "spin0": 0.0})


# ---------------------------------- where it lands ----------------------------------

static func impact(p: Node3D, parent: Node, pos: Vector3, n: Vector3, on_demon: bool, count: float) -> void:
	var P = _P()
	var rng: RandomNumberGenerator = p.get("_rng")
	var q: Mesh = P._quad()
	var c := light(0)
	# (the ball itself letting go: as bright as it was, then spreading and gone; off the surface, or that cuts it in half)
	P._fly(parent, q, sprite_mat(0, Color(c.r, c.g, c.b, 0.55), 1.1), pos + n * 0.22, {"plain": true, "life": 0.7, "s0": 0.42, "s1": 0.72, "vel": n * 0.35})
	if not on_demon:
		P._fly(parent, q, sprite_mat(2, Color(1, 1, 1, 0.95), 1.15, false), pos + n * 0.012, {"plain": true,
			"basis": P._flat_basis(n), "life": 1.7, "s0": 1.9, "s1": 1.9, "par": [0.02, 1.0], "spin0": rng.randf() * TAU})
	# the arpeggio: bars springing up side by side as you see them, each a step higher than the last
	var cam := parent.get_viewport().get_camera_3d() if parent.is_inside_tree() else null
	var side := cam.global_basis.x if cam else Vector3.RIGHT
	side = Vector3(side.x, 0.0, side.z).normalized() if Vector2(side.x, side.z).length() > 0.1 else Vector3.RIGHT
	var from := pos + n * (0.14 if n.y > -0.4 else 0.75)
	var many := clampi(int(BARS * minf(count, 1.3)), 3, 9)
	for i in many:
		var u := i - (many - 1) * 0.5
		var k: Color = light([0, 0, 1, 0, 2, 0, 1, 0, 2][i])
		var long := [0.5, 0.8, 0.42, 0.62, 0.9, 0.45, 0.7, 0.5, 0.8][i] as float
		_note(parent, from + side * u * 0.18, 0.14 + 0.11 * i, 0.23, long, sprite_mat(1, Color(k.r, k.g, k.b, 1.0), 1.3), 0.075 * i)
	# (and a few loose ones drifting off to the sides)
	for i in int(4 * count) + 1:
		var d := _rdir(rng)
		var k: Color = light(rng.randi() % 3)
		var long := rng.randf_range(0.35, 0.8)
		P._fly(parent, q, sprite_mat(1, Color(k.r, k.g, k.b, 0.9), 1.2), from + d * 0.12, {"plain": true,
			"vel": (d + n * 0.8) * rng.randf_range(0.5, 1.0), "drag": 1.7, "life": rng.randf_range(0.8, 1.2),
			"s0": rng.randf_range(0.1, 0.14), "s1": 0.1, "par": [long, long], "spin0": 0.0})


# One note of the row: waits its turn, springs up to `high` with a little bounce, hangs there and fades.
static func _note(parent: Node, from: Vector3, high: float, s: float, long: float, mat: Material, wait: float) -> void:
	var P = _P()
	var mi := MeshInstance3D.new()
	mi.mesh = P._quad()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	var life := 1.25
	var step := func(t: float) -> void:
		var tt := t * life
		var up := high * (1.0 - exp(-7.5 * tt) * cos(9.0 * tt))
		var fade := smoothstep(0.0, 0.34, tt) * (1.0 - smoothstep(0.62, 1.25, tt))
		mi.global_transform = Transform3D(P._plain_basis(Basis(), s * lerpf(0.55, 1.0, smoothstep(0.0, 0.3, tt)), 0.0, fade, long), from + Vector3.UP * up)
	step.call(0.0)
	mi.visible = wait <= 0.0
	var tw := mi.create_tween()
	if wait > 0.0:
		tw.tween_interval(wait)
		tw.tween_callback(mi.show)
	tw.tween_method(step, 0.0, 1.0, life)
	tw.tween_callback(mi.queue_free)


static func _rdir(rng: RandomNumberGenerator) -> Vector3:
	var v := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
	return v.normalized() if v.length() > 0.01 else Vector3.UP


# ---------------------------------- its shapes ----------------------------------

static func ball_mesh() -> Mesh:
	return _cached("ball", func():
		var s := SphereMesh.new()
		s.radius = R
		s.height = R * 2.0
		s.radial_segments = 40
		s.rings = 20
		return s)


# A ring's bare bones (UV: x how far round it, y how far round its own line); the shader bends it into its wave.
static func ring_mesh() -> Mesh:
	return _cached("ring", func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in SEG + 1:
			for k in SIDES + 1:
				var a := TAU * i / SEG
				st.set_normal(Vector3(cos(a), 0.0, sin(a)))
				st.set_uv(Vector2(float(i) / SEG, float(k) / SIDES))
				st.add_vertex(Vector3(cos(a), 0.0, sin(a)) * float(RINGS[0][0]))
		var row := SIDES + 1
		for i in SEG:
			for k in SIDES:
				var a := i * row + k
				for v in [a, a + 1, a + row, a + 1, a + row + 1, a + row]:
					st.add_index(v)
		var m := st.commit()
		m.custom_aabb = AABB(Vector3.ONE * -0.25, Vector3.ONE * 0.5)
		return m)


static func ball_mat() -> ShaderMaterial:
	return _cached("ball_mat", func():
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/shader_ahead.gd").of(BALL_SHADER.replace("$WAVE", L.WAVE))
		m.render_priority = -1   # (before its rings: what is behind the ball stays behind it)
		m.set_shader_parameter("col", light(0))
		return m)


static func ring_mat(i: int) -> ShaderMaterial:
	return _cached("ring_mat_%d" % i, func():
		var m := ShaderMaterial.new()
		m.shader = _cached("ring_shader", func(): return load("res://scripts/shader_ahead.gd").of(RING_SHADER.replace("$WAVE", L.WAVE)))
		var r: Array = RINGS[i]
		m.set_shader_parameter("col", light(i))
		m.set_shader_parameter("ring", Vector4(r[0], r[1], r[2], r[3]))
		m.set_shader_parameter("run", r[4])
		return m)


# The ball: light, not a lit thing. Amber, paler and hotter toward its middle, its very edge soft; the cadet's wave runs round
# its waist, in paler light, slowly.
const BALL_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_always, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0, 0.68, 0.26, 1.0);
varying vec3 lp;
$WAVE
void vertex() {
	lp = VERTEX;
}
void fragment() {
	float f = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	vec3 d = normalize(lp);
	float lon = atan(d.z, d.x) / 6.2831853;
	float y = d.y - 0.2 * cad_wave(lon * 4.0 - TIME * 0.35, 0.0);
	float px = fwidth(d.y) + 1e-4;
	float line = 1.0 - smoothstep(0.045, 0.045 + max(px * 1.5, 0.06), abs(y));
	float near = exp(-y * y * 14.0);
	vec3 deep = col.rgb * vec3(0.92, 0.52, 0.3);
	vec3 hot = mix(col.rgb, vec3(1.0, 0.92, 0.72), 0.75);
	vec3 c = mix(deep, col.rgb * 1.1, smoothstep(0.1, 0.62, f));
	c = mix(c, hot * 1.25, smoothstep(0.55, 1.0, f) * 0.7);
	c = mix(c, hot * 1.45, max(line * 0.85, near * 0.25) * smoothstep(0.12, 0.5, f));
	ALBEDO = c;
	ALPHA = smoothstep(0.02, 0.3, f);
}
"""

# A ring: `ring` = its radius, its wave's swing (in and out, in the ring's own plane: up and down too, it looked like bent wire), how
# many waves, its line's half thickness. It never gets thinner than a pixel, only fainter.
const RING_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform vec4 ring = vec4(0.17, 0.02, 9.0, 0.005);
uniform float run = 0.5;
varying float dim;
varying float round_it;
$WAVE
vec3 place(float u) {
	float a = u * 6.2831853;
	vec3 o = vec3(cos(a), 0.0, sin(a));
	return o * (ring.x + ring.y * cad_wave(u * ring.z - TIME * run, 0.0));
}
void vertex() {
	float a = UV.x * 6.2831853;
	vec3 o = vec3(cos(a), 0.0, sin(a));
	vec3 c = place(UV.x);
	vec3 along = normalize(place(UV.x + 0.001) - place(UV.x - 0.001));
	vec3 n1 = normalize(o - along * dot(o, along));
	vec3 n2 = cross(along, n1);
	float size = length(MODEL_MATRIX[0].xyz);
	float far = length((MODELVIEW_MATRIX * vec4(c, 1.0)).xyz);
	float px = 2.0 * far / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y * max(size, 1e-5));   // (a pixel there)
	float w = max(ring.w, px * 0.7);
	float b = UV.y * 6.2831853;
	NORMAL = n1 * cos(b) + n2 * sin(b);
	VERTEX = c + NORMAL * w;
	dim = clamp(ring.w / w, 0.25, 1.0);
	round_it = UV.x;
}
void fragment() {
	float f = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float swell = 0.5 + 0.5 * sin((round_it - TIME * 0.3) * 6.2831853);     // (a slow light going round it)
	vec3 c = mix(col.rgb * 1.3, mix(col.rgb, vec3(1.0, 0.95, 0.86), 0.45) * 1.5, smoothstep(0.35, 1.0, f) * (0.5 + 0.5 * swell));
	ALBEDO = c;
	ALPHA = dim * (0.72 + 0.28 * swell);
}
"""

# Its sprites (projectile.gd PLAIN_SPRITE: `par` 0..1 is a spare number of each one's own).
const SHAPES := """
	if (shape == 1) {
		// a note bar: a short level bar with round ends (`par`: how long), pale in its middle, a soft light round it
		float lh = 0.1 + 0.55 * par;
		float d = length(vec2(max(abs(p.x) - lh, 0.0), p.y)) - 0.15;
		float px = fwidth(p.x) + 1e-4;
		float body = 1.0 - smoothstep(-max(px, 0.03), max(px, 0.03), d);
		float halo = exp(-max(d, 0.0) * 9.0) * 0.32 * (1.0 - smoothstep(0.6, 0.95, abs(p.y))) * (1.0 - smoothstep(0.85, 1.0, abs(p.x)));
		c = mix(c, mix(c, vec3(1.0, 0.95, 0.86), 0.6), body * smoothstep(0.0, 0.13, -d));
		a = max(body, halo);
	} else if (shape == 2) {
		// rings of sound wave on a surface (`par`: its life): three, one after another, amber, cyan, pink, opening out from the middle. Each is
		// a line with a sound running round it: calm here, waving there (not the same all the way round: that made flowers of them)
		vec3 ink[3] = vec3[3](vec3(1.0, 0.42, 0.055), vec3(0.062, 0.716, 0.823), vec3(1.0, 0.212, 0.392));
		float px = fwidth(p.x) + 1e-4;
		vec3 sum = vec3(0.0);
		float on = 0.0;
		for (int i = 0; i < 3; i++) {
			float fi = float(i);
			float k = clamp((par - 0.13 * fi) / 0.7, 0.0, 1.0);
			float rr = mix(0.06, 0.86 - 0.17 * fi, 1.0 - pow(1.0 - k, 2.2));
			float n = 22.0 - 4.0 * fi;
			float sound = 0.5 + 0.5 * sin(ang * 3.0 + fi * 2.1 + par * (2.4 - 3.0 * fi));
			float am = rr * mix(0.075, 0.045, k) * (0.12 + 0.88 * sound * sound);
			float ph = ang * n + par * (9.0 - 15.0 * fi);
			float slope = am * n * cos(ph) / max(r, 0.05);
			float d = max(abs(r - rr - am * sin(ph)) / sqrt(1.0 + slope * slope), abs(r - rr) - am);
			float w = max(0.013 - 0.002 * fi, px * 0.7);
			float line = 1.0 - smoothstep(w, w + max(px, 0.008), d);
			float soft = exp(-d * d * 420.0) * 0.36;
			float e = (line + soft * (1.0 - line)) * smoothstep(0.0, 0.22, k) * (1.0 - smoothstep(0.45, 1.0, k)) * (1.0 - 0.22 * fi);
			sum += mix(ink[i], vec3(1.0, 0.95, 0.86), line * 0.16) * e;
			on += e;
		}
		c = sum / max(on, 1e-3) * col.rgb;
		a = min(on, 1.0) * (1.0 - smoothstep(0.92, 1.0, r));
	}
"""
