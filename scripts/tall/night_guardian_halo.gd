# The Night-shift Guardian's crown (night_guardian.gd's CROWN "sleepy_halo", "Crooked halo"; Dec 22): a plain soft-gold halo
# hung askew over his bed-hair and left on all night like a bedside lamp. It is a fat frosted tube of warm light in a thin
# brass channel, dimmed, breathing very slowly (a ten-second breath, a few percent), and from its low side hangs a bead
# pull-chain with a little star on the end, swaying gently. Placed from the hull like the other halos.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

const R := 0.15                # the ring's radius (head-bone units, before the holder's scale)
const CLEAR := 0.034            # its low side over the top of the hair
const TIP := 0.32              # how far it has slipped over (radians, down toward his left)
const TILT := -0.16

static var _cache := {}


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "SleepyHalo"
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
	var k := clampf(rx / 0.13, 0.75, 1.3)
	# (the hair's top under the slipped side sets its height: the ring must clear the highest tuft it passes over)
	var c := Vector3(0.012 * k, top + CLEAR * k, (z0 + z1) * 0.5 - 0.01)
	var b := Basis(Vector3.BACK, -TIP) * Basis(Vector3.RIGHT, TILT)
	var up := b * Vector3.UP
	var need := 0.0
	for p in hull_pts:
		var q := p - c
		var along := q.dot(up)
		var out := (q - up * along).length()
		if absf(out - R * k) < 0.03 * k:
			need = maxf(need, along + 0.022 * k)
	c.y += need
	var holder := Node3D.new()
	holder.name = "Ring"
	holder.transform = Transform3D(b.scaled(Vector3.ONE * k), c)
	n.add_child(holder)
	var mat := K.material("night_guardian_halo", SHADER, {"gold_col": Color("#d9ab55").linear_to_srgb(),
			"dark_col": Color("#7d5a26").linear_to_srgb(), "light_col": Color("#ffe2a4").linear_to_srgb()})
	var mi := MeshInstance3D.new()
	mi.name = "Halo"
	mi.mesh = _ring_mesh()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	# the pull-chain hangs plumb from the low side
	var hang := MeshInstance3D.new()
	hang.name = "PullChain"
	hang.mesh = _chain_mesh()
	hang.material_override = mat
	hang.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hang.transform = Transform3D(Basis().scaled(Vector3.ONE * k), c + b * Vector3(cos(CHAIN_A), 0.0, sin(CHAIN_A)) * (R + 0.004) * k)
	n.add_child(hang)
	return n


const CHAIN_A := 0.45          # where round the ring the chain hangs (0 his left, + his front)


static func _ring(b, prof: Array, segs: int, part: float) -> void:
	var rows := []
	for q: Vector2 in prof:
		var row := []
		for j in segs:
			var a := TAU * j / segs
			row.append(Vector3(cos(a) * (R + q.x), q.y, sin(a) * (R + q.x)))
		rows.append(row)
	rows.append(rows[0].duplicate())
	b.group()
	b.paint(Color(1, 1, 1), part)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - Vector3(p.x, 0.0, p.z).normalized() * R, true)


# Parts: 0 the glowing tube, 1 brass, 2 the star.
static func _ring_mesh() -> ArrayMesh:
	if _cache.has("ring"):
		return _cache["ring"]
	var b := K.Bag.new()
	b.use(["head"])
	var tube := []
	for i in 10:
		var a := TAU * i / 10
		tube.append(Vector2(cos(a) * 0.0125, sin(a) * 0.0125))
	_ring(b, tube, 44, 0.0)
	# the brass channel it sits in, over its top half
	var ch := []
	for i in 7:
		var a := lerpf(-0.15, PI + 0.15, float(i) / 6.0)
		ch.append(Vector2(cos(a), sin(a)) * 0.0152)
	for i in 7:
		var a := lerpf(PI + 0.15, -0.15, float(i) / 6.0)
		ch.append(Vector2(cos(a), sin(a)) * 0.0128)
	_ring(b, ch, 44, 1.0)
	_cache["ring"] = b.commit_rigid()
	return _cache["ring"]


static func _chain_mesh() -> ArrayMesh:
	if _cache.has("chain"):
		return _cache["chain"]
	var b := K.Bag.new()
	b.use(["head"])
	b.paint(Color(1, 1, 1), 1.0)
	for i in 9:
		b.group()
		b.blob(Vector3(0, -0.013 - 0.0098 * i, 0), 5, 7, func(d: Vector3) -> Vector3: return d * 0.0046)
	# the star: five soft points, a pillow
	var c := Vector3(0, -0.122, 0)
	b.group()
	b.paint(Color(1, 1, 1), 2.0)
	var front := b.add(c + Vector3(0, 0, 0.0095))
	var back := b.add(c - Vector3(0, 0, 0.0095))
	var rim := []
	for i in 20:
		var a := TAU * i / 20.0 + PI * 0.5
		var s := 0.5 + 0.5 * cos(5.0 * (a - PI * 0.5))
		rim.append(c + Vector3(cos(a), sin(a), 0) * lerpf(0.0115, 0.0235, pow(s, 1.4)))
	for sgn: float in [1.0, -1.0]:
		var mid := []
		var edge := []
		for p: Vector3 in rim:
			mid.append(b.add(c + (p - c) * 0.6 + Vector3(0, 0, 0.0066 * sgn)))
			edge.append(b.add(p))
		for i in 20:
			var j := (i + 1) % 20
			var o := Vector3(0, 0, sgn)
			b.tri(front if sgn > 0.0 else back, mid[i], mid[j], o)
			b.tri(mid[i], edge[i], edge[j], o)
			b.tri(mid[i], edge[j], mid[j], o)
	_cache["chain"] = b.commit_rigid()
	return _cache["chain"]


const SHADER := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform vec3 gold_col; uniform vec3 dark_col; uniform vec3 light_col;
varying float pt;
varying vec3 lp;
void vertex() {
	pt = CUSTOM0.w;
	lp = CUSTOM0.xyz;
	if (pt > 1.5 || lp.y < -0.03) {
		// the chain swinging a little from its top
		float d = -lp.y;
		VERTEX.x += d * 0.1 * sin(TIME * 1.1);
		VERTEX.z += d * 0.08 * sin(TIME * 0.83 + 1.0);
	}
}
void fragment() {
	vec3 rr = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float sky = smoothstep(-0.2, 0.7, rr.y);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float breath = 0.94 + 0.06 * sin(TIME * 0.62);
	if (pt < 0.5) {
		// frosted warm glass, lit from inside, dimmed
		vec3 c = mix(gold_col, light_col, 0.35 + 0.65 * facing);
		ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2)) * 0.45;
		EMISSION = pow(max(c, vec3(0.0)), vec3(2.2)) * 0.5 * breath;
		ROUGHNESS = 0.6;
		SPECULAR = 0.2;
	} else {
		vec3 c = mix(dark_col, gold_col, 0.35 + 0.65 * sky);
		if (pt > 1.5) { c = mix(gold_col, light_col, 0.25 + 0.4 * facing); }
		ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
		METALLIC = pt > 1.5 ? 0.3 : 0.5;
		ROUGHNESS = 0.38;
		SPECULAR = 0.4;
		EMISSION = pow(max(c, vec3(0.0)), vec3(2.2)) * 0.12;
	}
}
"""
