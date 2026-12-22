# The Disco Angel's crown (disco_angel.gd's CROWN "mirror_ball_halo", "Mirror-ball halo"): a small mirror ball floating
# over the hair inside a broad gold ring, turning slowly. The ball is about 400 flat mirror tiles (every tile its own
# flat quad, tipped a hair of its own way), painted by what each would see of a made-up club: a dim room, a warm floor,
# a handful of soft lamps (the mirror balls of disco.gd do the same). A tile's glint swells and fades over about half a
# second as the ball turns; far off the tiles fade to their average. Nothing flashes, nothing throws light.
# Built round the origin, placed over the head from the hull like the other halos.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const W = preload("res://scripts/tall/disco_angel_wings.gd")

const BALL := 0.062            # the ball's radius (head-bone units, before the holder's scale)
const RING := 0.128            # the ring's
const CLEAR := 0.03            # the ball's underside over the top of the head
const TILT := -0.16            # the ring leaning back a little (its front higher: seen as a ring from the front)
const TILE := 0.0118

static var _cache := {}


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "MirrorBallHalo"
	var top := -INF
	var rx := 0.0
	var z0 := INF
	var z1 := -INF
	for p in hull_pts:
		top = maxf(top, p.y)
	for p in hull_pts:
		if p.y > top - 0.08:
			rx = maxf(rx, absf(p.x))
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	if hull_pts.is_empty() or rx == 0.0:
		top = 0.38
		rx = 0.12
		z0 = 0.0
		z1 = 0.0
	var k := clampf(rx / 0.13, 0.85, 1.3)
	var holder := Node3D.new()
	holder.name = "Ring"
	holder.position = Vector3(0, top + (CLEAR + BALL) * k, (z0 + z1) * 0.5 - 0.01 * k)
	holder.rotation.x = TILT
	holder.scale = Vector3.ONE * k
	n.add_child(holder)
	var ball := MeshInstance3D.new()
	ball.name = "Ball"
	ball.mesh = _ball_mesh()
	ball.material_override = K.material("disco_angel_ball", BALL_SHADER, {"silver_col": Color("#d5dbe6").linear_to_srgb(),
			"dark_col": Color("#3a4152").linear_to_srgb(), "warm_col": Color("#f2c66a").linear_to_srgb(), "grout_col": Color("#20232b").linear_to_srgb()})
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(ball)
	var ring := MeshInstance3D.new()
	ring.name = "Halo"
	ring.mesh = _ring_mesh()
	ring.material_override = K.material("disco_angel_ring", RING_SHADER.replace("$SEQUIN", W.SEQUIN), W.gold_params())
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(ring)
	return n


# The ball: rows of flat tiles from pole to pole. UV 0..1 across a tile, COLOR (its number, its tilt x, its tilt y).
static func _ball_mesh() -> ArrayMesh:
	if _cache.has("ball"):
		return _cache["ball"]
	var b := K.Bag.new()
	b.use(["head"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 7707
	var rows := int(round(PI * BALL / TILE))
	for i in rows:
		var a0 := PI * float(i) / rows - PI * 0.5
		var a1 := PI * float(i + 1) / rows - PI * 0.5
		var am := (a0 + a1) * 0.5
		var n := maxi(5, int(round(TAU * BALL * cos(am) / TILE)))
		var shift := rng.randf() * TAU
		for j in n:
			var p0 := shift + TAU * j / n
			var p1 := shift + TAU * (j + 1) / n
			b.group()
			b.paint(Color(rng.randf(), rng.randf(), rng.randf()), 0.0)
			var q := []
			for e: Array in [[a0, p0, 0, 0], [a0, p1, 1, 0], [a1, p1, 1, 1], [a1, p0, 0, 1]]:
				q.append(b.add(Vector3(cos(e[0]) * cos(e[1]), sin(e[0]), cos(e[0]) * sin(e[1])) * BALL, Vector2(e[2], e[3])))
			var o := Vector3(cos(am) * cos((p0 + p1) * 0.5), sin(am), cos(am) * sin((p0 + p1) * 0.5))
			if i > 0:
				b.tri(q[0], q[1], q[2], o)
			if i < rows - 1:
				b.tri(q[0], q[2], q[3], o)
			elif i > 0:
				b.tri(q[0], q[1], q[3], o)
	_cache["ball"] = b.commit_rigid()
	return _cache["ball"]


# The ring: a flat broad band (its section a rounded bar), polished gold with a row of sequins let into its faces, and
# two little pins top and bottom of the ball's axle. UV.x round it, UV.y round its section. Parts: 0 the ring, 1 plain.
static func _ring_mesh() -> ArrayMesh:
	if _cache.has("ring"):
		return _cache["ring"]
	var b := K.Bag.new()
	b.use(["head"])
	var segs := 48
	var sec := 10
	var rows := []
	var uvs := []
	for i in sec + 1:
		var a := TAU * i / sec
		var x := signf(cos(a)) * pow(absf(cos(a)), 0.7) * 0.0125
		var y := signf(sin(a)) * pow(absf(sin(a)), 0.7) * 0.0062
		var row := []
		var uvr := []
		for j in segs:
			var ph := TAU * j / segs
			row.append(Vector3(cos(ph) * (RING + x), y, sin(ph) * (RING + x)))
			uvr.append(Vector2(float(j) / segs, x / 0.0125))
		rows.append(row)
		uvs.append(uvr)
	b.group()
	b.paint(Color(1, 1, 1), 0.0)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - Vector3(p.x, 0.0, p.z).normalized() * RING, true, uvs)
	for s: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), 1.0)
		b.round_tube([Vector3(0, s * (BALL - 0.004), 0), Vector3(0, s * (BALL + 0.003), 0), Vector3(0, s * (BALL + 0.0045), 0)],
				Vector3.RIGHT, 10, func(t: float) -> float: return 0.0105 - 0.004 * t)
	_cache["ring"] = b.commit_rigid()
	return _cache["ring"]


const BALL_SHADER := """
shader_type spatial;
render_mode cull_back;
uniform vec3 silver_col; uniform vec3 dark_col; uniform vec3 warm_col; uniform vec3 grout_col;
varying vec3 tile;

void vertex() {
	tile = COLOR.rgb;
	float a = TIME * 0.22;       // one turn in about 29 seconds
	mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	VERTEX.xz = r * VERTEX.xz;
	NORMAL.xz = r * NORMAL.xz;
	NORMAL = normalize(NORMAL + (tile.gbr - 0.5) * 0.16);
}

void fragment() {
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 r = reflect(-vw, nw);
	// the made-up room: dim walls, a lighter ceiling, a warm floor
	vec3 c = mix(dark_col, silver_col, smoothstep(-0.15, 0.85, r.y) * 0.75 + 0.12);
	c = mix(c, warm_col, smoothstep(-0.1, -0.9, r.y) * 0.6);
	float g = 0.0;
	for (int k = 0; k < 9; k++) {
		float fk = float(k) + 0.5;
		float y = mix(-0.3, 0.9, fk / 9.0);
		float a = fk * 2.39996;
		float s = sqrt(1.0 - y * y);
		g += pow(max(dot(r, vec3(cos(a) * s, y, sin(a) * s)), 0.0), 26.0);
	}
	float px = max(fwidth(UV.x), fwidth(UV.y));
	float far = smoothstep(0.3, 0.8, px);
	c *= mix(0.72 + 0.5 * tile.r, 0.97, far);
	c = mix(c, vec3(1.0), clamp(mix(g * 0.85, 0.22, far), 0.0, 0.88));
	vec2 e = min(UV, 1.0 - UV);
	float gr = 1.0 - smoothstep(0.05, 0.05 + max(px, 0.03), min(e.x, e.y));
	c = mix(c, grout_col, gr * mix(0.85, 0.2, far));
	c = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ALBEDO = c * 0.6;
	EMISSION = c * 0.36;
	METALLIC = 0.2;
	ROUGHNESS = 0.3;
	SPECULAR = 0.4;
}
"""

const RING_SHADER := """
shader_type spatial;
render_mode cull_back;
$SEQUIN
varying float part;

void vertex() { part = CUSTOM0.w; }

void fragment() {
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float pl = 0.6 + 0.6 * min(sq_lamps(reflect(-vw, nw), 6.0), 1.0);
	float l = pl;
	if (part < 0.5) {
		float s = sq_light(vec2(UV.x * 0.80424, UV.y * 0.0125), 0.0116, nw, vw);
		float e = max(fwidth(UV.y), 0.02);
		float in_b = 1.0 - smoothstep(0.62 - e, 0.62 + e, abs(UV.y));
		l = mix(pl, s, in_b);
	}
	vec3 c = pow(clamp(sq_gold(l), 0.0, 1.0), vec3(2.2));
	ALBEDO = c;
	METALLIC = 0.5;
	ROUGHNESS = 0.3;
	EMISSION = c * 0.22;
}
"""
