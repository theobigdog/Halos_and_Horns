# The Sysop Seraph's crown, "uptime_halo" (sysop_seraph.gd): a slim brushed-silver ring set with sixteen little status
# lights, green and steady, and a soft loading glow (a bright head with a fading tail) running slowly round them, one
# turn every four seconds (each light brightens and settles at a quarter of a hertz: no flashing). A thin glowing inner
# ring under the lights. Fitted to whatever head the hull describes (scaled to its width, set over its top), the way
# boop.gd's halo is. Built in head-bone space (the crown rides a BoneAttachment3D on "head").
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

const HALO_R := 0.118
const HALO_TUBE := 0.0072
const HALO_CLEAR := 0.07
const HALO_TILT := -0.12
const LIGHTS := 16

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "UptimeHalo"
	var top := -INF
	for p in hull:
		top = maxf(top, p.y)
	var rx := 0.0
	var z0 := INF
	var z1 := -INF
	for p in hull:
		if absf(p.y - (top - 0.06)) < 0.01:
			rx = maxf(rx, absf(p.x))
		if p.y > top - 0.1:
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	if hull.is_empty() or rx == 0.0:
		top = 0.38
		rx = 0.107
	var zc := (z0 + z1) * 0.5 if z1 > z0 else 0.0
	var k := clampf(rx / 0.107, 0.6, 2.5)
	var holder := Node3D.new()
	holder.name = "Halo"
	holder.position = Vector3(0, top + HALO_CLEAR * k, zc)
	holder.rotation.x = HALO_TILT
	holder.scale = Vector3.ONE * k
	n.add_child(holder)
	var mi := MeshInstance3D.new()
	mi.name = "Ring"
	mi.mesh = _mesh()
	mi.material_override = K.material("sysop_halo", SHADER, {"silver_col": Color("#d4d9e0").linear_to_srgb(), "led_col": Color("#46e07a").linear_to_srgb(),
			"head_col": Color("#c8fff0").linear_to_srgb(), "glow_col": Color("#8fe8ff").linear_to_srgb()})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = Color(0.75, 1.0, 0.88)
	l.light_energy = 0.2
	l.omni_range = 0.8 * k
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = holder.position
	n.add_child(l)
	return n


# Part ids (CUSTOM0.w): 0 the silver ring, 1 a light (COLOR.r its place round the ring 0..1), 2 the glowing inner ring.
static func _mesh() -> ArrayMesh:
	if _cache.has("halo"):
		return _cache["halo"]
	var b := K.Bag.new()
	b.use(["head"])
	# the ring: a flattened band, a little wider than deep, lathed round its own section
	b.paint(Color(1, 1, 1, 1), 0.0)
	var n := 56
	var m := 10
	var rows := []
	for i in n + 1:
		var a := TAU * float(i % n) / n
		var d := Vector3(cos(a), 0.0, sin(a))
		var row := []
		for j in m:
			var t := TAU * float(j) / m
			row.append(d * (HALO_R + cos(t) * HALO_TUBE * 1.25) + Vector3.UP * sin(t) * HALO_TUBE * 0.85)
		rows.append(row)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3:
		var dd := Vector3(p.x, 0.0, p.z).normalized()
		return p - dd * HALO_R, true)
	# the glowing inner ring, tucked under the inner edge
	b.paint(Color(1, 1, 1, 1), 2.0)
	var rows2 := []
	for i in n + 1:
		var a := TAU * float(i % n) / n
		var d := Vector3(cos(a), 0.0, sin(a))
		var row := []
		for j in 6:
			var t := TAU * float(j) / 6.0
			row.append(d * (HALO_R - HALO_TUBE * 1.3 + cos(t) * 0.0022) + Vector3.UP * sin(t) * 0.0022)
		rows2.append(row)
	b.group()
	b.grid(rows2, func(p: Vector3) -> Vector3:
		var dd := Vector3(p.x, 0.0, p.z).normalized()
		return p - dd * (HALO_R - HALO_TUBE * 1.3), true)
	# the lights: little domes standing on the ring's top, each in a silver bezel
	for k in LIGHTS:
		var f := float(k) / LIGHTS
		var a := TAU * f
		var d := Vector3(cos(a), 0.0, sin(a))
		var c := d * HALO_R + Vector3.UP * HALO_TUBE * 0.8
		b.paint(Color(1, 1, 1, 1), 0.0)
		b.group()
		_lathe(b, c, Vector3.UP, d, [[0.0, 0.0], [0.0082, 0.0], [0.0082, 0.0024], [0.0066, 0.0028], [0.0, 0.0028]], 8)
		b.paint(Color(f, 0, 0, 1), 1.0)
		b.group()
		_lathe(b, c + Vector3.UP * 0.0026, Vector3.UP, d, [[0.0, 0.0], [0.006, 0.0], [0.0057, 0.0022], [0.0044, 0.0044],
				[0.0022, 0.0056], [0.0, 0.006]], 8)
	_cache["halo"] = b.commit_rigid()
	return _cache["halo"]


static func _lathe(b, c: Vector3, axis: Vector3, x0: Vector3, prof: Array, segs: int) -> void:
	var ax := axis.normalized()
	var xa := (x0 - ax * x0.dot(ax)).normalized()
	var ya := ax.cross(xa)
	var base: int = b.v.size()
	var m := prof.size()
	for i in m:
		for j in segs:
			var a := TAU * j / segs
			b.add(c + ax * float(prof[i][1]) + (xa * cos(a) + ya * sin(a)) * float(prof[i][0]), Vector2(float(j) / segs, float(i) / (m - 1)))
	for i in m - 1:
		var dr := float(prof[i + 1][0]) - float(prof[i][0])
		var dh := float(prof[i + 1][1]) - float(prof[i][1])
		for j in segs:
			var j2 := (j + 1) % segs
			var a := TAU * (j + 0.5) / segs
			var o := (xa * cos(a) + ya * sin(a)) * dh - ax * dr
			b.tri(base + i * segs + j, base + i * segs + j2, base + (i + 1) * segs + j2, o)
			b.tri(base + i * segs + j, base + (i + 1) * segs + j2, base + (i + 1) * segs + j, o)


const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 silver_col; uniform vec3 led_col; uniform vec3 head_col; uniform vec3 glow_col;
varying float part;
varying vec4 vc;
varying vec3 lp;
void vertex() {
	part = CUSTOM0.w;
	vc = COLOR;
	lp = VERTEX;
}
void fragment() {
	vec3 L = vec3(0.0);
	vec3 c;
	vec3 emit = vec3(0.0);
	float rough = 0.3;
	float metal = 0.0;
	// the loading glow's place round the ring (one turn in 4 s) and how far behind it this point is
	float here = fract(atan(lp.z, lp.x) / 6.2831853 + 1.0);
	if (part > 0.5 && part < 1.5) { here = vc.r; }
	float behind = fract(TIME * 0.25 - here);
	float sweep = exp(-behind * 7.0);
	if (part < 0.5) {
		// brushed silver: fine lines round the ring
		float br = 0.5 + 0.5 * sin(here * 2400.0);
		br = mix(br, 0.5, smoothstep(0.3, 1.0, fwidth(here * 2400.0) / 3.0));
		c = silver_col * (0.9 + 0.1 * br);
		rough = 0.28;
		metal = 0.8;
	} else if (part < 1.5) {
		// a light: steady green, lifted toward mint-white as the glow passes
		c = mix(led_col, head_col, sweep * 0.7);
		emit = pow(max(c, vec3(0.0)), vec3(2.2)) * (0.55 + 0.7 * sweep);
		rough = 0.15;
	} else {
		c = glow_col;
		emit = pow(glow_col, vec3(2.2)) * (0.25 + 0.45 * sweep);
		rough = 0.4;
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.5;
	EMISSION = emit;
}
"""
