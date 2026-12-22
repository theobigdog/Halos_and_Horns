# The Road Captain's crown (road_captain.gd's CROWN "chrome_halo", "Chrome halo"): a polished chrome wheel rim lying as a
# halo: two rolled lips with a dropped channel between them, rivets round the channel, a fine wire bead inside.
# A metallic surface only mirrors what's round it (a flat sky reads as grey plastic), so the reflections are painted: a
# bright sky, a hard dark horizon and a warm road under it, looked up by the real reflection, and part of them is its
# own light, so it reads as chrome in the shade too. It turns slowly; nothing strobes (the picture in the metal hangs
# on the view, not on the turn).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

const R := 0.168               # the rim's radius at its lips (head-bone units, before the holder's scale)
const CLEAR := 0.092           # its underside over the top of the head
const TILT := -0.17            # leaning back a little
const RIVETS := 16

static var _cache := {}


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "ChromeHalo"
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
	mi.name = "Halo"
	mi.mesh = _rim_mesh()
	mi.material_override = K.material("chrome_halo", SHADER, {})
	holder.add_child(mi)
	return n


# The rim's section (out from the axis, up), once round: the outer face with its two lips and the channel, then the
# plain inner face.
const SECTION := [[0.0000, 0.0301], [0.0061, 0.0325], [0.0119, 0.0301], [0.0133, 0.0241], [0.0090, 0.0189], [0.0014, 0.0161], [-0.0032, 0.0084],
		[-0.0043, 0.0000], [-0.0032, -0.0084], [0.0014, -0.0161], [0.0090, -0.0189], [0.0133, -0.0241], [0.0119, -0.0301], [0.0061, -0.0325],
		[0.0000, -0.0301], [-0.0080, -0.0231], [-0.0123, -0.0112], [-0.0133, 0.0000], [-0.0123, 0.0112], [-0.0080, 0.0231]]


static func _rim_mesh() -> ArrayMesh:
	if _cache.has("rim"):
		return _cache["rim"]
	var b := K.Bag.new()
	b.use(["head"])
	var segs := 44
	var rows := []
	for i in SECTION.size() + 1:
		var e: Array = SECTION[i % SECTION.size()]
		var row := []
		for j in segs:
			var ph := TAU * j / segs
			row.append(Vector3(cos(ph), 0.0, sin(ph)) * (R + float(e[0])) + Vector3(0, float(e[1]), 0))
		rows.append(row)
	b.group()
	b.paint(Color(1, 1, 1), 0.0)
	# (every quad wound the same way round the section, the way that faces the channel's middle outward)
	var base: int = b.v.size()
	for i in rows.size():
		for j in segs:
			b.add(rows[i][j], Vector2(float(j) / segs, float(i) / (rows.size() - 1)))
	var q0: Vector3 = b.v[base + 7 * segs]
	var flip: bool = ((b.v[base + 7 * segs + 1] as Vector3) - q0).cross((b.v[base + 8 * segs + 1] as Vector3) - q0).dot(q0) > 0.0
	for i in rows.size() - 1:
		for j in segs:
			var j2 := (j + 1) % segs
			var q := [base + i * segs + j, base + i * segs + j2, base + (i + 1) * segs + j2, base + (i + 1) * segs + j]
			b.idx.append_array([q[0], q[2], q[1], q[0], q[3], q[2]] if flip else [q[0], q[1], q[2], q[0], q[2], q[3]])
	# the wire bead inside
	var wire := []
	for i in 6:
		var a := TAU * i / 5.0
		var row := []
		for j in 36:
			var ph := TAU * j / 36.0
			row.append(Vector3(cos(ph), 0.0, sin(ph)) * (R - 0.031 + cos(a) * 0.0036) + Vector3(0, sin(a) * 0.0036, 0))
		wire.append(row)
	b.group()
	b.paint(Color(1, 1, 1), 1.0)
	b.grid(wire, func(p: Vector3) -> Vector3: return p - Vector3(p.x, 0.0, p.z).normalized() * (R - 0.031), true)
	# short stays from the wire to the rim, and the rivets in the channel
	for k in RIVETS:
		var ph := TAU * k / RIVETS
		var rad := Vector3(cos(ph), 0.0, sin(ph))
		b.group()
		b.paint(Color(1, 1, 1), 2.0)
		var c := rad * (R - 0.0035)
		var side := Vector3(-rad.z, 0.0, rad.x)
		b.blob(c, 3, 7, func(d: Vector3) -> Vector3: return side * d.x * 0.0074 + Vector3.UP * d.y * 0.0074 + rad * d.z * 0.0074)
		if k % 4 == 0:
			b.group()
			b.paint(Color(1, 1, 1), 1.0)
			b.round_tube([rad * (R - 0.033), rad * (R - 0.022), rad * (R - 0.010)], Vector3.UP, 5, func(_t: float) -> float: return 0.0024)
	_cache["rim"] = b.commit_rigid()
	return _cache["rim"]


const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
varying float pt;
void vertex() {
	// turning slowly about its own upright
	float a = TIME * 0.2;
	mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	VERTEX.xz = r * VERTEX.xz;
	NORMAL.xz = r * NORMAL.xz;
	pt = CUSTOM0.w;
}
// what the chrome sees that way: road, a hard dark horizon, a pale haze, a blue sky going white overhead
vec3 seen(vec3 d) {
	float y = d.y + 0.05 * sin(atan(d.z, abs(d.x) < 1e-5 ? 1e-5 : d.x) * 3.0);
	vec3 c = mix(vec3(0.70, 0.69, 0.68), vec3(0.47, 0.475, 0.49), smoothstep(-0.95, -0.2, y));
	c = mix(c, vec3(0.17, 0.18, 0.21), smoothstep(-0.13, -0.05, y));
	c = mix(c, vec3(0.98, 0.99, 1.0), smoothstep(0.0, 0.05, y));
	c = mix(c, vec3(0.66, 0.75, 0.86), smoothstep(0.12, 0.42, y));
	c = mix(c, vec3(0.95, 0.97, 0.99), smoothstep(0.5, 0.9, y));
	return c;
}
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 rr = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	vec3 col = seen(rr);
	float f = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
	col = mix(col, vec3(0.9, 0.93, 0.97), 0.35 * f);
	if (pt < 0.5) { col *= 0.96; }
	vec3 lin = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ALBEDO = lin * 0.62;
	METALLIC = 0.0;
	ROUGHNESS = 0.16;
	SPECULAR = 0.6;
	EMISSION = lin * 0.4;
}
"""
