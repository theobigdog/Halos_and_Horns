# The Valkyrie's crown (valkyrie.gd's CROWN "hymn_halo", "Battle Hymn"): a staff of music bent into a ring over her head. Five
# thin gold lines run round it, wide apart over her brow and closing to a clasp behind, rising and falling in a slow wave; along
# them the notes of a hymn go round and round: single ones, pairs under a beam, each riding the wave and brightening as it comes
# past her brow. A tune you can read, if it ever stood still.
# Everything moves in the vertex shader from TIME: each point knows how high on the staff it is (UV2.x, in spaces between the lines,
# 0 the middle line) and whether it travels (UV2.y), so lines and notes bend on the same wave.
# Built in its own frame (the ring in the xz plane round the origin), placed over the head from the hull like the other halos.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

const R := 0.178               # the ring's radius (head-bone units, before the holder's scale)
const CLEAR := 0.085           # its middle over the top of the head
const TILT := -0.2             # leaning back a little
const SPACE := 0.0158          # how far apart the lines are at her brow
const WIRE := 0.0027

static var _cache := {}

# The hymn: [where round the ring (0..1), line (-2 lowest .. 2 highest, halves between), kind: 0 a note with its stem up, 1 stem down,
# 2 a pair under a beam, 3 a long open note].
const TUNE := [[0.0, 0.0, 0], [0.085, 1.0, 1], [0.16, -1.0, 2], [0.285, 0.5, 3], [0.37, -0.5, 0], [0.45, 1.5, 1], [0.53, -1.5, 2], [0.655, 0.0, 0],
		[0.735, 1.0, 3], [0.81, -1.0, 0], [0.885, 0.0, 2]]


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "HymnHalo"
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
	var k := clampf(rx / 0.13, 0.6, 2.2)
	var holder := Node3D.new()
	holder.name = "Ring"
	holder.position = Vector3(0, top + CLEAR * k, (z0 + z1) * 0.5 - 0.02 * k)
	holder.rotation.x = TILT
	holder.scale = Vector3.ONE * k
	n.add_child(holder)
	var mi := MeshInstance3D.new()
	mi.name = "Staff"
	mi.mesh = _mesh()
	mi.material_override = K.material("valkyrie_crown", SHADER, {"gold_col": Color("#f2c55e").linear_to_srgb(), "deep_col": Color("#a5661f").linear_to_srgb(),
			"light_col": Color("#fff3c9").linear_to_srgb(), "blue_col": Color("#7fd0ff").linear_to_srgb()})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	return n


static func _space(a: float) -> float:
	return SPACE * lerpf(0.34, 1.0, smoothstep(-1.0, 0.55, cos(a)))


# A point `a` round the ring (0 her brow, toward her left), `l` spaces up from the middle line, `o` out from it.
static func _pt(a: float, l: float, o := 0.0) -> Vector3:
	return Vector3(sin(a) * (R + o), l * _space(a), cos(a) * (R + o))


static func _mesh() -> ArrayMesh:
	if _cache.has("mesh"):
		return _cache["mesh"]
	var b := K.Bag.new()
	b.use(["head"])
	# the five lines
	for i in 5:
		var l := i - 2.0
		b.group()
		b.paint(Color(0, 0.5, 0), 0.0)
		var from: int = b.v.size()
		var rings := []
		for j in 48:
			var a := TAU * j / 48.0
			var ring := []
			for s in 3:
				var ph := TAU * (s + 0.5) / 3.0
				ring.append(_pt(a, l, cos(ph) * WIRE) + Vector3(0, sin(ph) * WIRE, 0))
			rings.append(ring)
		rings.append((rings[0] as Array).duplicate())
		b.tube(rings, false)
		for q in range(from, b.v.size()):
			b.uv2[q] = Vector2(l, 0.0)
	# two bar lines and the clasp they close on, behind her
	for e in [[PI - 0.3, 0.0021], [PI - 0.38, 0.0013], [PI + 0.3, 0.0021], [PI + 0.38, 0.0013]]:
		_rod(b, e[0], -2.0, 2.0, e[1], 0.0)
	b.group()
	b.paint(Color(0.4, 0.5, 0), 0.0)
	var from2: int = b.v.size()
	var c := Vector3(0, 0, -R)
	b.blob(c, 7, 12, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.02, d.y * 0.014, d.z * 0.008))
	b.group()
	b.paint(Color(1, 0.5, 1), 0.0)
	b.blob(c - Vector3(0, 0, 0.0055), 5, 10, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.0105, d.y * 0.0075, d.z * 0.007))
	for q in range(from2, b.v.size()):
		b.uv2[q] = Vector2(b.v[q].y / _space(PI), 0.0)
	# the notes
	for t: Array in TUNE:
		var a := TAU * float(t[0])
		var l: float = t[1]
		match int(t[2]):
			0:
				_head(b, a, l, false)
				_rod(b, a + 0.052, l + 0.1, l + 3.3, 0.0019, 1.0)
				_flag(b, a + 0.052, l + 3.3)
			1:
				_head(b, a, l, false)
				_rod(b, a - 0.052, l - 3.3, l - 0.1, 0.0019, 1.0)
			2:
				_head(b, a, l, false)
				_head(b, a + 0.21, l + 0.5, false)
				_rod(b, a + 0.052, l + 0.1, l + 3.4, 0.0019, 1.0)
				_rod(b, a + 0.262, l + 0.6, l + 3.9, 0.0019, 1.0)
				_beam(b, a + 0.052, l + 3.4, a + 0.262, l + 3.9)
			3:
				_head(b, a, l, true)
	_cache["mesh"] = b.commit_rigid()
	return _cache["mesh"]


# (round her left the notes read from left to right as seen from in front only if they go this way: +a is to the right of them)
static func _head(b, a: float, l: float, open: bool) -> void:
	b.group()
	b.paint(Color(0.6, 0.5, 0), 0.0)
	var from: int = b.v.size()
	var rx := 0.0122
	var ry := 0.0088
	if open:
		# a long note: a ring, leaning
		var rings := []
		for j in 13:
			var t := TAU * j / 12.0
			var ring := []
			for s in 5:
				var ph := TAU * s / 5.0
				var k := 1.0 + cos(ph) * 0.3
				var x := cos(t) * rx * 1.1 * k
				var y := sin(t) * ry * 0.98 * k
				ring.append(_local(a, l, x * 0.94 - y * 0.34, x * 0.34 + y * 0.94, sin(ph) * 0.0034))
			rings.append(ring)
		b.tube(rings, false)
	else:
		b.blob(_local(a, l, 0, 0, 0), 5, 8, func(d: Vector3) -> Vector3:
			var x := d.x * rx
			var y := d.y * ry
			return _local(a, l, x * 0.94 - y * 0.34, x * 0.34 + y * 0.94, d.z * 0.0052) - _local(a, l, 0, 0, 0))
	for q in range(from, b.v.size()):
		b.uv2[q] = Vector2(b.v[q].y / _space(_ang(b.v[q])), 1.0)


static func _ang(p: Vector3) -> float:
	return atan2(p.x, p.z)


# x along the ring (m), y up (m), o out, from the note's middle.
static func _local(a: float, l: float, x: float, y: float, o: float) -> Vector3:
	var aa := a + x / R
	return Vector3(sin(aa) * (R + o), l * _space(aa) + y * _space(aa) / SPACE, cos(aa) * (R + o))


static func _rod(b, a: float, l0: float, l1: float, r: float, moves: float) -> void:
	b.group()
	b.paint(Color(0.6 if moves > 0.5 else 0.0, 0.5, 0), 0.0)
	var from: int = b.v.size()
	var rings := []
	for l: float in [l0, l1]:
		var ring := []
		for s in 4:
			var ph := TAU * s / 4.0
			ring.append(_pt(a + cos(ph) * r / R, l, sin(ph) * r))
		rings.append(ring)
	b.tube(rings, true)
	for q in range(from, b.v.size()):
		b.uv2[q] = Vector2(b.v[q].y / _space(_ang(b.v[q])), moves)


static func _sheet(b, top: Callable, n: int) -> void:
	b.group()
	b.paint(Color(0.6, 0.5, 0), 0.0)
	var from: int = b.v.size()
	var rings := []
	for i in n + 1:
		var e: Array = top.call(float(i) / n)     # [a, upper l, lower l, half thickness]
		rings.append([_pt(e[0], e[1], float(e[3])), _pt(e[0], e[1], -float(e[3])), _pt(e[0], e[2], -float(e[3])), _pt(e[0], e[2], float(e[3]))])
	b.tube(rings, true)
	for q in range(from, b.v.size()):
		b.uv2[q] = Vector2(b.v[q].y / _space(_ang(b.v[q])), 1.0)


static func _flag(b, a: float, l: float) -> void:
	_sheet(b, func(t: float) -> Array:
		var w := 0.62 * (1.0 - 0.85 * t)
		var y := l - 1.9 * t
		return [a + 0.062 * sin(t * 2.3), y, y - w, 0.0015], 5)


static func _beam(b, a0: float, l0: float, a1: float, l1: float) -> void:
	_sheet(b, func(t: float) -> Array:
		var y := lerpf(l0, l1, t)
		return [lerpf(a0 - 0.01, a1 + 0.01, t), y + 0.05, y - 0.55, 0.0021], 3)


const SHADER := """
shader_type spatial;
render_mode diffuse_burley, shadows_disabled;
uniform vec3 gold_col; uniform vec3 deep_col; uniform vec3 light_col; uniform vec3 blue_col;
varying float note;
varying float front;
varying float stone;
const float SPACE = 0.0158;
const float GOES = 0.19;       // radians a second: once round in about half a minute

float space_at(float a) { return SPACE * mix(0.34, 1.0, smoothstep(-1.0, 0.55, cos(a))); }

void vertex() {
	float a = atan(VERTEX.x, VERTEX.z);
	float r = length(VERTEX.xz);
	float turn = UV2.y > 0.5 ? TIME * GOES : 0.0;
	float na = a + turn;
	// (how far this point is off its own line, kept as it is)
	float rest = VERTEX.y - UV2.x * space_at(a);
	float wave = 0.0085 * sin(na * 3.0 - TIME * 0.55) * smoothstep(-1.0, -0.2, cos(na));
	VERTEX = vec3(sin(na) * r, UV2.x * space_at(na) + rest + wave, cos(na) * r);
	float cs = cos(turn);
	float sn = sin(turn);
	NORMAL = vec3(NORMAL.x * cs + NORMAL.z * sn, NORMAL.y, -NORMAL.x * sn + NORMAL.z * cs);
	note = UV2.y;
	front = 0.5 + 0.5 * cos(na);
	stone = COLOR.b;
	// (never thinner than about a pixel and a half, so the lines can't break up far off)
	vec3 vp = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float px = 2.0 * -vp.z / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	float thin = note > 0.5 || stone > 0.5 ? 0.0 : 1.0;
	VERTEX += normalize(NORMAL) * thin * clamp(px * 0.7 / max(length(MODEL_MATRIX[0].xyz), 0.01) - 0.0027, 0.0, 0.0026);
}

void fragment() {
	vec3 nv = dot(NORMAL, NORMAL) > 1e-12 ? normalize(NORMAL) : vec3(0.0, 0.0, 1.0);
	NORMAL = nv;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(normalize(VIEW), 0.0)).xyz);
	float ry = reflect(-wv, wn).y;
	vec3 c = mix(deep_col, gold_col, smoothstep(-0.9, 0.05, ry));
	c = mix(c, light_col, smoothstep(0.05, 0.7, ry) * 0.7);
	float lit = note > 0.5 ? smoothstep(0.35, 1.0, front) : 0.0;
	c = mix(c, light_col, lit * 0.45);
	vec3 e = gold_col * (note > 0.5 ? 0.42 : 0.5) + light_col * lit * 0.4;
	if (stone > 0.5) { c = mix(blue_col, vec3(1.0), smoothstep(0.2, 0.8, ry) * 0.6); e = blue_col * 0.45; }
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	EMISSION = pow(clamp(e, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = 0.28;
	SPECULAR = 0.55;
	METALLIC = 0.25;
}
"""
