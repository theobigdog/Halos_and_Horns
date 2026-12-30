# The Road Captain's crown (road_captain.gd's CROWN "chrome_halo"; a chrome wheel rim until Dec 30): a ring of motorcycle
# chain, real rollers between real figure-eight plates, hot in its rollers and its lower plates and cooling to steel on
# top. The heat wanders round it slowly, it turns slowly, nothing strobes. (The key stays: people own it.)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const Mt = preload("res://scripts/tall/road_captain_metal.gd")

const R := 0.172               # the ring's radius at its pins (head-bone units, before the holder's scale)
const LINKS := 20
const CLEAR := 0.098           # its middle over the top of the head
const TILT := -0.17            # leaning back a little
const PLATE := 0.0215          # the plates' round ends
const HALF := 0.0150           # from the ring's middle to the plates

static var _mesh: ArrayMesh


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
	mi.mesh = _ring()
	mi.material_override = K.material("road_captain_halo", SHADER.replace("$METAL", Mt.GLSL + Mt.CHAIN_GLSL), {})
	holder.add_child(mi)
	return n


# COLOR.b: 0.5 a roller, 1 an outer plate, 0.75 an inner one, 0 a pin's head; COLOR.r 1 where the UV is chain_relief's.
static func _ring() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var b := K.Bag.new()
	b.use(["head"])
	var far := PackedInt32Array()
	var pins := []
	for i in LINKS:
		var a := TAU * i / LINKS
		pins.append(Vector3(cos(a), 0, sin(a)) * R)
	var th := PLATE * 0.20
	for i in LINKS:
		var c: Vector3 = pins[i]
		var c1: Vector3 = pins[(i + 1) % LINKS]
		b.paint(Color(0, 1, 0.5, 1), 0.0)
		Mt.disc(b, c, Vector3.UP, [[PLATE * 0.66, -HALF + th], [PLATE * 0.66, HALF - th]], 9)
		far.append_array(b.idx.slice(b.idx.size() - 54))
		var outer := i % 2 == 0
		var off := HALF + (th * 0.9 if outer else -th * 1.2)
		for s: float in [1.0, -1.0]:
			b.paint(Color(0, 1, 0.0, 1), 0.0)
			Mt.disc(b, c, Vector3.UP * s, [[PLATE * 0.36, HALF + th * 1.6], [PLATE * 0.33, HALF + th * 3.0], [0.0, HALF + th * 3.6]], 5)
			b.paint(Color(1, 1, 1.0 if outer else 0.75, 1), 0.0)
			var i0: int = b.idx.size()
			Mt.plate(b, c, c1, Vector3.UP * s, off + th, PLATE, 0.0, 6)
			far.append_array(b.idx.slice(i0))
			# the plate's edge, all round
			_edge(b, c, c1, Vector3.UP * s, off, th)
	# (far away: the rollers and the plates' faces, no pins and no edges)
	_mesh = Mt.with_far(b, b.idx.size(), far, 0.006)
	return _mesh


static func _edge(b, c0: Vector3, c1: Vector3, n: Vector3, off: float, th: float) -> void:
	var x := (c1 - c0).normalized()
	var k := c0.distance_to(c1) / (Mt.PITCH * PLATE)
	var y := n.cross(x).normalized()
	var mid := (c0 + c1) * 0.5
	b.paint(Color(0, 1, b.cur_col.b, 1), 0.0)
	b.group()
	var base: int = b.v.size()
	var pts := []
	for lobe: Array in Mt._eight(6):
		pts.append_array(lobe.slice(0, lobe.size() - 1))
	for h: float in [off - th, off + th]:
		for q: Vector2 in pts:
			b.add(c0 + x * q.x * PLATE * k + y * q.y * PLATE + n * h)
	var cnt := pts.size()
	for j in cnt:
		var j2 := (j + 1) % cnt
		var o: Vector3 = ((b.v[base + j] as Vector3) + (b.v[base + j2] as Vector3)) * 0.5 - mid
		b.tri(base + j, base + j2, base + cnt + j2, o - n * o.dot(n))
		b.tri(base + j, base + cnt + j2, base + cnt + j, o - n * o.dot(n))


const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 rp;
varying vec4 vc;
$METAL
void vertex() {
	rp = CUSTOM0.xyz;
	vc = COLOR;
	// turning slowly about its own upright
	float a = TIME * 0.16;
	mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	VERTEX.xz = r * VERTEX.xz;
	NORMAL.xz = r * NORMAL.xz;
}
void fragment() {
	vec3 n = munit(NORMAL, vec3(0.0, 0.0, 1.0));
	vec2 dux = dFdx(UV);
	vec2 duy = dFdy(UV);
	float dt = sign(dux.x * duy.y - duy.x * dux.y + 1e-20);
	vec3 tu = munit((dFdx(VERTEX) * duy.y - dFdy(VERTEX) * dux.y) * dt, vec3(1.0, 0.0, 0.0));
	vec3 tv = munit((dFdy(VERTEX) * dux.x - dFdx(VERTEX) * duy.x) * dt, vec3(0.0, 1.0, 0.0));
	vec4 link = chain_relief(UV) * step(0.5, vc.r);
	n = munit(n + tu * link.x + tv * link.y, n);
	float g = mn3(rp * 90.0);
	n = munit(n + (vec3(g, mn3(rp * 60.0 + 5.0), 0.5) - 0.5) * 0.14, n);
	vec3 rr = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	float s = seen(rr) * (0.62 + 0.45 * g) + 0.04;
	s *= 1.0 - 0.6 * link.w;
	bool roller = vc.b > 0.4 && vc.b < 0.6;
	vec3 c = mix(vec3(0.085, 0.060, 0.048), vec3(0.74, 0.62, 0.50), clamp(s, 0.0, 1.0));
	// how hot: the rollers and the undersides most, slow warm patches walking round the ring
	float an = atan(rp.z, abs(rp.x) < 1e-5 ? 1e-5 : rp.x);
	float walk = 0.5 + 0.28 * sin(an * 2.0 - TIME * 0.45) + 0.22 * sin(an * 3.0 + TIME * 0.31 + 1.0);
	float low = smoothstep(0.012, -0.022, rp.y);
	float heat = clamp((roller ? 0.60 : 0.15) + 0.40 * low + 0.36 * (walk - 0.5) + 0.40 * (g - 0.5), 0.0, 1.0);
	vec3 hot = mix(vec3(0.42, 0.030, 0.003), vec3(0.95, 0.17, 0.012), smoothstep(0.15, 0.55, heat));
	hot = mix(hot, vec3(1.25, 0.46, 0.07), smoothstep(0.55, 1.0, heat));
	vec3 lin = pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(2.2));
	ALBEDO = lin * 0.6;
	ROUGHNESS = 0.4;
	SPECULAR = 0.5;
	EMISSION = lin * 0.22 + hot * smoothstep(0.12, 0.80, heat) * (0.68 + 0.50 * s);
}
"""
