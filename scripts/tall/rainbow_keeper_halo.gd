# The Rainbow Keeper's crown (Dec 13; rainbow_keeper.gd's CROWN "rainbow_halo", "Rainbow Crown"): a halo made of a
# rainbow. A soft round band floating over her head, striped in her six rainbow colours across its width (red round
# the outside, through tangerine, sunshine, grass and azure, to violet round the inside, as a rainbow is; bright since
# Dec 15), glowing a little; two puffy white clouds resting on it at her sides, and a little butterfly sitting on its front, slowly opening and closing its
# wings (rainbow wings, white spots, a soft dark edge). ORIGINAL; kept apart from Friskers' paw-print halo and bluebird
# and from the Prismatic Seraph's orbits (pure-hue rings). Built in the head bone's space over the hull's top, as
# friskers_halo.gd sizes its ring. No particles, no instance uniforms; nothing pulses faster than a slow breath.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const H = preload("res://scripts/tall/rainbow_keeper_head.gd")

const RX := 0.125              # the head half width this size is drawn for
const RING_R := 0.132
const BAND_W := 0.021          # the band's half width (radially) ...
const BAND_H := 0.0085         # ... and half height
const CLEAR := 0.075           # the ring this far over the top of the head (and its hair)
const TILT := 0.12
const CLOUDS := [1.85, -1.85]  # their angles round the ring (0 her front, + her left)
const FLY_TH := 0.55           # where the butterfly sits
const CLOUD_K := 1.45
const FLY_SIZE := 1.7

# Part ids (CUSTOM0.w)
const P_BAND := 0.0
const P_CLOUD := 1.0
const P_FLY_BODY := 2.0
const P_FLY_WING := 3.0        # COLOR.r its side (0 its left, 1 right), COLOR.g 0 the forewing, 1 the hind; UV its shape

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "RainbowHalo"
	var top := -INF
	for p in hull:
		top = maxf(top, p.y)
	var rx := 0.0
	var z0 := INF
	var z1 := -INF
	for p in hull:
		if p.y > top - 0.17:
			rx = maxf(rx, absf(p.x))
		if p.y > top - 0.1:
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	if hull.is_empty() or rx == 0.0:
		top = 0.38
		rx = RX
	var zc := clampf((z0 + z1) * 0.5, -0.05, 0.05) if z1 > z0 else 0.0
	var k := clampf(rx / RX, 0.7, 2.2)
	var holder := Node3D.new()
	holder.name = "Halo"
	holder.position = Vector3(0, top + CLEAR * k, zc)
	holder.rotation.x = TILT
	holder.scale = Vector3.ONE * k
	n.add_child(holder)
	var mat := K.material("rainbow_keeper_halo", SHADER.replace("$RAINBOW", H.RAINBOW_CODE),
			{"ring_r": RING_R, "band_w": BAND_W})
	var mi := MeshInstance3D.new()
	mi.name = "Ring"
	mi.mesh = _mesh()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	# the butterfly: its own little frame on the band's top (body along the ring, heading round toward her right)
	var fly := MeshInstance3D.new()
	fly.name = "Butterfly"
	fly.mesh = _fly_mesh()
	fly.material_override = mat
	fly.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var out := Vector3(sin(FLY_TH), 0.0, cos(FLY_TH))
	var tg := Vector3(-cos(FLY_TH), 0.0, sin(FLY_TH))
	var bx := Vector3.UP.cross(tg).normalized()
	fly.transform = Transform3D(Basis(bx, Vector3.UP, tg).scaled(Vector3.ONE * FLY_SIZE), out * RING_R + Vector3.UP * (BAND_H + 0.0012))
	holder.add_child(fly)
	return n


static func _mesh() -> ArrayMesh:
	if _cache.has("mesh"):
		return _cache["mesh"]
	var b := K.Bag.new()
	b.use(["head"])
	# the band: a soft oval section carried round
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BAND)
	var rings := []
	var m := 64
	for i in m + 1:
		var th := TAU * float(i % m) / m
		var o := Vector3(sin(th), 0.0, cos(th))
		var ring := []
		for j in 8:
			var a := TAU * j / 8.0
			# (a rounded-rectangle section: flatter top and bottom)
			var cx := cos(a)
			var sy := sin(a)
			var px := signf(cx) * pow(absf(cx), 0.6) * BAND_W
			var py := signf(sy) * pow(absf(sy), 0.75) * BAND_H
			ring.append(o * (RING_R + px) + Vector3.UP * py)
		rings.append(ring)
	b.tube(rings, false)
	# the clouds: a few round puffs melted together, resting on the band
	for th: float in CLOUDS:
		var o := Vector3(sin(th), 0.0, cos(th))
		var tg := Vector3(cos(th), 0.0, -sin(th))
		var c := o * RING_R + Vector3.UP * 0.004
		var puffs := [[Vector3(0, 0.002, 0), 0.016], [tg * 0.016 + Vector3(0, -0.001, 0), 0.012], [-tg * 0.017 + Vector3(0, -0.0015, 0), 0.0115],
				[tg * 0.006 + Vector3(0, 0.011, 0), 0.0115], [-tg * 0.008 + Vector3(0, 0.008, 0) + o * 0.004, 0.01],
				[o * 0.009 + Vector3(0, 0.0, 0), 0.011], [-o * 0.008 + Vector3(0, 0.001, 0), 0.0105]]
		var sdf := func(p: Vector3) -> float:
			var d := 9.0
			for e: Array in puffs:
				var q := (p - c - (e[0] as Vector3) * CLOUD_K)
				var dd := Vector3(q.x, q.y * 1.15, q.z).length() - float(e[1]) * CLOUD_K
				var h := clampf(0.5 + 0.5 * (dd - d) / 0.006, 0.0, 1.0)
				d = lerpf(dd, d, h) - 0.006 * h * (1.0 - h)
			# (flat underneath, sitting on the band)
			return maxf(d, (c.y - 0.009 * CLOUD_K) - p.y)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_CLOUD)
		b.blob(c + Vector3.UP * 0.004, 8, 14, func(d: Vector3) -> Vector3:
			var lo := 0.0
			var hi := 0.1
			for k in 20:
				var mid := (lo + hi) * 0.5
				if float(sdf.call(c + Vector3.UP * 0.004 + d * mid)) < 0.0:
					lo = mid
				else:
					hi = mid
			return d * (lo + hi) * 0.5)
	_cache["mesh"] = b.commit_rigid()
	return _cache["mesh"]


# The butterfly in its own frame: its body along +z (head forward), +y up, wings out along +-x from hinges beside the
# body (the shader turns them about those hinges). Each wing a fan of triangles from its root round its outline.
static func _fly_mesh() -> ArrayMesh:
	if _cache.has("fly"):
		return _cache["fly"]
	var b := K.Bag.new()
	b.use(["head"])
	b.group()
	b.paint(Color(1, 1, 1, 1), P_FLY_BODY)
	b.blob(Vector3(0, 0.0022, 0.0), 5, 8, func(d: Vector3) -> Vector3: return d * Vector3(0.0022, 0.0022, 0.0105))
	b.group()
	b.blob(Vector3(0, 0.0028, 0.0115), 5, 8, func(d: Vector3) -> Vector3: return d * 0.0028)
	# antennae: two fine curls forward
	for s: float in [-1.0, 1.0]:
		b.group()
		var path := K.spline([Vector3(0.0012 * s, 0.004, 0.0135), Vector3(0.0035 * s, 0.008, 0.019), Vector3(0.0055 * s, 0.0105, 0.0225)], 5)
		b.round_tube(path, Vector3.UP, 4, func(_t: float) -> float: return 0.0005, true)
	# the wings: fore (bigger, forward) and hind (rounder, behind), each side
	for s: float in [-1.0, 1.0]:
		for hind in 2:
			b.group()
			b.paint(Color(0.0 if s > 0.0 else 1.0, float(hind), 1, 1), P_FLY_WING)
			var root := Vector3(0.0016 * s, 0.003, 0.003 if hind == 0 else -0.003)
			var outline := []
			var nseg := 12
			for i in nseg + 1:
				var f := float(i) / nseg
				var a: float
				var r: float
				if hind == 0:
					# from the leading edge (forward) round to the trailing edge
					a = lerpf(0.25, -0.55, f)
					r = 0.0255 * (0.55 + 0.45 * sin(PI * pow(f, 0.8))) * (1.0 + 0.12 * f)
				else:
					a = lerpf(-0.35, -1.45, f)
					r = 0.019 * (0.6 + 0.4 * sin(PI * f))
				outline.append(root + Vector3(cos(a) * s, 0.0, sin(a)) * r)
			var ri: int = b.add(root, Vector2.ZERO)
			var ids := []
			for p: Vector3 in outline:
				var q: Vector3 = p - root
				ids.append(b.add(p, Vector2(absf(q.x), q.z) / 0.026))
			for i in nseg:
				b.tri(ri, ids[i], ids[i + 1], Vector3.UP)
	_cache["fly"] = b.commit_rigid()
	return _cache["fly"]


const SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform float ring_r;
uniform float band_w;
varying vec3 lp;
varying float part;
varying vec4 vc;

$RAINBOW

void vertex() {
	part = CUSTOM0.w;
	vc = COLOR;
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	// (it floats: the gentlest bob, the whole crown together)
	float bob = 0.0025 * sin(TIME * 1.1);
	if (part > 2.5) {
		// the wings: open and close slowly about their hinges (resting, now and then nearly flat, mostly half up)
		float side = vc.r > 0.5 ? -1.0 : 1.0;
		float t = TIME * 1.7 + 0.8;
		float a = 0.55 + 0.42 * sin(t) + 0.12 * sin(t * 0.37 + 1.0);
		float c = cos(a);
		float s = sin(a);
		vec3 hp = vec3(0.0016 * side, 0.003, 0.0);
		vec3 q = v - hp;
		// (about the z axis: the outward x lifts toward up)
		q = vec3(q.x * c - q.y * s * side, q.x * s * side + q.y * c, q.z);
		v = hp + q;
		n = vec3(n.x * c - n.y * s * side, n.x * s * side + n.y * c, n.z);
	}
	lp = VERTEX;
	VERTEX = v + vec3(0.0, bob, 0.0);
	NORMAL = n;
}

void fragment() {
	vec3 c;
	vec3 emit = vec3(0.0);
	float rough = 0.4;
	float spec = 0.4;
	float rim = 0.2;
	if (part < 0.5) {
		// the band: six pastel stripes across it, pink outside to lilac inside, softly glowing
		float r = length(lp.xz);
		float t = clamp((ring_r + band_w - r) / (2.0 * band_w), 0.0, 1.0);
		c = rainbow(t);
		// (a pearly sheen along it)
		float ndv = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
		c = mix(c, vec3(1.0), pow(1.0 - ndv, 3.0) * 0.35);
		emit = pow(rainbow(t), vec3(2.2)) * 0.28;
		rough = 0.3;
		spec = 0.5;
		rim = 0.35;
	} else if (part < 1.5) {
		// the clouds: soft white, a cool lilac shade underneath, a faint glow
		c = mix(vec3(0.82, 0.8, 0.92), vec3(1.0), smoothstep(-0.6, 0.6, normalize(NORMAL).y * 0.5 + 0.2));
		emit = vec3(0.12);
		rough = 0.9;
		spec = 0.15;
		rim = 0.6;
	} else if (part < 2.5) {
		c = vec3(0.22, 0.17, 0.26);
		rough = 0.6;
	} else {
		// a wing: lilac at its root blushing to pink at its edge (the hind wings butter to peach), white spots, a soft
		// plum edge
		vec2 q = UV;
		float r = length(q);
		bool hind = vc.g > 0.5;
		c = hind ? mix(rainbow(0.42), rainbow(0.2), smoothstep(0.1, 0.7, r)) : mix(rainbow(1.0), rainbow(0.0), smoothstep(0.15, 0.85, r));
		float edge = smoothstep(hind ? 0.55 : 0.75, hind ? 0.72 : 0.98, r);
		c = mix(c, vec3(0.42, 0.28, 0.48), edge * 0.85);
		vec2 sp = hind ? vec2(0.36, -0.36) : vec2(0.62, 0.12);
		float spot = 1.0 - smoothstep(0.06, 0.09, length(q - sp));
		spot = max(spot, 1.0 - smoothstep(0.035, 0.055, length(q - (hind ? vec2(0.22, -0.52) : vec2(0.78, -0.18)))));
		c = mix(c, vec3(1.0), spot);
		emit = pow(max(c, vec3(0.0)), vec3(2.2)) * 0.08;
		rough = 0.5;
		spec = 0.3;
		rim = 0.3;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	RIM = rim;
	RIM_TINT = 0.4;
	EMISSION = emit;
}
"""
