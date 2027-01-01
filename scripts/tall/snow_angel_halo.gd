# The Snow Angel's crown (snow_angel.gd's CROWN "snowflake_halo", "Snowflake Circlet"): one big snowflake floating over the
# head, its heart left open as the halo's ring: a rounded ring of ice, six branched arms growing out of it and six short
# points turned inward, a smaller crystal between each pair of arms. It leans back enough to be read from in front and
# from behind, turns slowly (one turn in 50 s) and glows a soft, steady ice blue (nothing pulses).
# Built in its own frame (the flake in the xz plane), placed over the head from the hull like the other halos.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

const R := 0.108               # the ring's radius (head-bone units, before the holder's scale)
const ARM := 0.1             # how far an arm reaches past it
const CLEAR := 0.14           # its middle over the top of the head (its low side stays clear of a hat)
const TILT := -0.5            # leaning back
const PALETTE := {"ice": "#bfe6ff", "deep": "#5fb0ea", "frost": "#f2fbff"}

static var _cache := {}


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "SnowflakeHalo"
	n.set_meta("card_lift", -0.35)   # (its Wardrobe card is seen from a little below: outfit_thumbs.gd card_lift)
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
	var k := clampf(rx / 0.13, 0.7, 1.7)
	var holder := Node3D.new()
	holder.name = "Ring"
	holder.position = Vector3(0, top + CLEAR * k, (z0 + z1) * 0.5 - 0.01 * k)
	holder.rotation.x = TILT
	holder.scale = Vector3.ONE * k
	n.add_child(holder)
	var mi := MeshInstance3D.new()
	mi.name = "Halo"
	mi.mesh = _mesh()
	var pal := {}
	for key in PALETTE:
		var c := Color(PALETTE[key])
		pal[key + "_col"] = Vector3(c.r, c.g, c.b)
	mi.material_override = K.material("snow_angel_halo", SHADER, pal)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	return n


# A bar of ice from p to q in the flake's plane: a six-sided crystal section, half width w0 to w1, pointed at its end.
static func _bar(b, p: Vector2, q: Vector2, w0: float, w1: float, tip := 0.014) -> void:
	var d := (q - p).normalized()
	var s := Vector2(-d.y, d.x)
	var rings := []
	for e: Array in [[0.0, w0], [1.0, w1], [2.0, 0.0006]]:
		var c := p if e[0] == 0.0 else (q if e[0] == 1.0 else q + d * tip)
		var w: float = e[1]
		var ring := []
		for j in 6:
			var a := TAU * (j + 0.5) / 6.0
			var o := c + s * cos(a) * w
			ring.append(Vector3(o.x, sin(a) * w * 0.8, o.y))
		rings.append(ring)
	# (each side of the crystal its own flat face: a facet catches the light whole)
	for j in 6:
		var j2 := (j + 1) % 6
		b.group()
		for i in 2:
			var a0: int = b.add(rings[i][j], Vector2(0, i))
			var a1: int = b.add(rings[i][j2], Vector2(1, i))
			var a2: int = b.add(rings[i + 1][j2], Vector2(1, i + 1))
			var a3: int = b.add(rings[i + 1][j], Vector2(0, i + 1))
			var mid := (p + q) * 0.5
			var c2: Vector3 = (b.v[a0] + b.v[a2]) * 0.5
			var pr := d * (Vector2(c2.x, c2.z) - mid).dot(d) + mid
			var o := c2 - Vector3(pr.x, 0.0, pr.y)
			b.tri(a0, a1, a2, o)
			b.tri(a0, a2, a3, o)


static func _mesh() -> ArrayMesh:
	if _cache.has("mesh"):
		return _cache["mesh"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), 0.0)
	var rows := []
	var segs := 48
	var sides := 8
	for i in sides + 1:
		var a := TAU * (i % sides) / sides
		var row := []
		for j in segs:
			var ph := TAU * j / segs
			row.append(Vector3(cos(ph), 0, sin(ph)) * (R + cos(a) * 0.0135) + Vector3(0, sin(a) * 0.0115, 0))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - Vector3(p.x, 0, p.z).normalized() * R, true)
	b.paint(Color(1, 1, 1), 1.0)
	for k in 6:
		var a := TAU * k / 6.0
		var d := Vector2(cos(a), sin(a))
		# an arm: its spine, two pairs of branches at 60 degrees, a diamond at the end
		_bar(b, d * R, d * (R + ARM), 0.0115, 0.0095, 0.02)
		for e: Array in [[0.034, 0.05, 0.0082], [0.074, 0.034, 0.0074]]:
			for s: float in [-1.0, 1.0]:
				var da := Vector2(cos(a + s * PI / 3.0), sin(a + s * PI / 3.0))
				var p := d * (R + float(e[0]))
				_bar(b, p, p + da * float(e[1]), e[2], float(e[2]) * 0.8, 0.009)
		# a point turned inward, and a small crystal between this arm and the next
		_bar(b, d * R, d * (R - 0.026), 0.009, 0.0068, 0.016)
		var am := a + PI / 6.0
		var dm := Vector2(cos(am), sin(am))
		_bar(b, dm * R, dm * (R + 0.034), 0.0088, 0.0072, 0.016)
	_cache["mesh"] = b.commit_rigid()
	return _cache["mesh"]


const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 ice_col; uniform vec3 deep_col; uniform vec3 frost_col;
varying vec3 rp;
varying float part;
void vertex() {
	float a = TIME * 0.1257;
	mat2 m = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	VERTEX.xz = m * VERTEX.xz;
	NORMAL.xz = m * NORMAL.xz;
}
void fragment() {
	vec3 n = normalize(NORMAL);
	float facing = clamp(dot(n, normalize(VIEW)), 0.0, 1.0);
	float r = length(rp.xz);
	// clear blue ice within, frosted white along its edges and toward the arms' ends
	vec3 c = mix(deep_col, ice_col, 0.35 + 0.65 * pow(facing, 0.8));
	c = mix(c, frost_col, smoothstep(0.112, 0.235, r) * 0.55 + 0.35 * pow(1.0 - facing, 2.0));
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2)) * 0.75;
	EMISSION = pow(mix(deep_col, ice_col, 0.6 + 0.4 * facing), vec3(2.2)) * (part < 0.5 ? 0.6 : 0.42);
	ROUGHNESS = 0.42;
	SPECULAR = 0.45;
}
"""
