# The Alchemist's crown, "potion_halo" (Dec 9; Ted: "a band with little bottles attached which bubble and let off
# little wisps of smoke/steam occasionally"; his pictures H45_vials_halo.png, vials dangling on fine chains, and
# H48_vials_halo_alt.png, flasks on a ring). A thin gold ring floating over the head, six tiny corked vessels hanging
# from it on short gold chains (test tubes, round flasks and little bottles in turn), each a different glowing potion:
#   - everything moves in its shaders, from TIME (no script): the ring bobs; each vessel swings on its chain a little,
#     out of step with the rest (its own phase and rate); the potion's surface sways, bubbles rise in it;
#   - each vessel has its own clock (a period of 7 to 13 s, its own offset): once a cycle it simmers, bubbling hard for a
#     moment, and a small curl of steam rises from its neck and fades (STEAM_SHADER: one camera-facing quad per vessel,
#     premultiplied alpha, unshaded, fog_disabled, no shadow).
# Built round the holder's origin (the ring's centre) at a size for a head of half width RX; crown() fits it to a hull.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

const RX := 0.125              # the head half width this size is drawn for
const RING_R := 0.128
const RING_TUBE := 0.0042
const CLEAR := 0.1            # the ring this far over the top of the head (and its hair)
const TILT := 0.1
const N := 6
const PIVOT_Y := -0.0052       # where each vessel's hook hangs from (under the ring)
const CHAIN := 4               # links per chain
const VS := 2.0                # the vessels drawn this much bigger than their numbers (read from 10 m away)
const LINK := 0.0034           # a link's half length

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "PotionHalo"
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
	var mi := MeshInstance3D.new()
	mi.name = "Ring"
	mi.mesh = _mesh()
	mi.material_override = material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	var st := MeshInstance3D.new()
	st.name = "Steam"
	st.mesh = _steam_mesh()
	st.material_override = K.material("alchemist_steam", STEAM_SHADER, {})
	st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	st.custom_aabb = AABB(Vector3(-0.2, -0.1, -0.2), Vector3(0.4, 0.3, 0.4))
	holder.add_child(st)
	var l := OmniLight3D.new()
	l.name = "Glow"
	l.light_color = Color(0.85, 0.95, 1.0)
	l.light_energy = 0.2
	l.omni_range = 0.8 * k
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = Vector3(0, top + CLEAR * k - 0.03, zc)
	n.add_child(l)
	return n


static func material() -> ShaderMaterial:
	# (a Color reaches a vec3 uniform darker: linear_to_srgb() undoes that, so the shader's pow 2.2 gets it as written)
	return K.material("alchemist_halo", HALO_SHADER, {"gold_col": Color("#d4a83c").linear_to_srgb(),
			"gold_dark_col": Color("#7a5418").linear_to_srgb(), "gold_hi_col": Color("#fff1c0").linear_to_srgb(),
			"glass_col": Color("#dcecff").linear_to_srgb(), "cork_col": Color("#b08355").linear_to_srgb()})


# A vessel's angle round the ring (0 his front, + his left): none straight in front of his face.
static func ang(i: int) -> float:
	return TAU * (float(i) + 0.5) / N


static func pivot(i: int) -> Vector3:
	var a := ang(i)
	return Vector3(sin(a) * RING_R, PIVOT_Y, cos(a) * RING_R)


# Its shape: 0 a test tube, 1 a round flask, 2 a little bottle.
static func shape(i: int) -> int:
	return i % 3


# A ring round c in the plane facing nrm: radius R, wire r.
static func _torus(b, c: Vector3, nrm: Vector3, R: float, r: float, n := 12, m := 5, uv2 := Vector2.ZERO) -> void:
	var nn := nrm.normalized()
	var xa := nn.cross(Vector3.UP if absf(nn.y) < 0.9 else Vector3.RIGHT).normalized()
	var ya := nn.cross(xa)
	var base: int = b.v.size()
	for i in n:
		var a := TAU * float(i) / n
		var q := c + (xa * cos(a) + ya * sin(a)) * R
		var d := (q - c).normalized()
		for j in m:
			var bb := TAU * float(j) / m
			b.add(q + d * cos(bb) * r + nn * sin(bb) * r, Vector2(float(i) / n, float(j) / m), uv2)
	for i in n:
		var i2 := (i + 1) % n
		for j in m:
			var j2 := (j + 1) % m
			var o := (b.v[base + i * m + j] as Vector3) - (c + ((b.v[base + i * m + j] as Vector3) - c - nn * ((b.v[base + i * m + j] as Vector3) - c).dot(nn)).normalized() * R)
			b.tri(base + i * m + j, base + i2 * m + j, base + i2 * m + j2, o)
			b.tri(base + i * m + j, base + i2 * m + j2, base + i * m + j2, o)


# A lathe up `axis` from c: prof [[r, h], ...]; UV (round 0..1, h / uv_h); UV2 the swing's pivot (x, z).
static func _lathe(b, c: Vector3, axis: Vector3, prof: Array, segs: int, uv_h: float, uv2: Vector2) -> void:
	var ax := axis.normalized()
	var xa := ax.cross(Vector3.FORWARD if absf(ax.z) < 0.9 else Vector3.RIGHT).normalized()
	var ya := ax.cross(xa)
	var base: int = b.v.size()
	var m := prof.size()
	for i in m:
		for j in segs:
			var a := TAU * j / segs
			b.add(c + ax * float(prof[i][1]) + (xa * cos(a) + ya * sin(a)) * float(prof[i][0]),
					Vector2(float(j) / segs, float(prof[i][1]) / uv_h), uv2)
	for i in m - 1:
		var dr := float(prof[i + 1][0]) - float(prof[i][0])
		var dh := float(prof[i + 1][1]) - float(prof[i][1])
		for j in segs:
			var j2 := (j + 1) % segs
			var a := TAU * (j + 0.5) / segs
			var o := (xa * cos(a) + ya * sin(a)) * dh - ax * dr
			b.tri(base + i * segs + j, base + i * segs + j2, base + (i + 1) * segs + j2, o)
			b.tri(base + i * segs + j, base + (i + 1) * segs + j2, base + (i + 1) * segs + j, o)


# [glass profile (from its bottom up), its glass's top height, total height to the cork's top]
static func _vessel(s: int) -> Array:
	var v := _vessel0(s)
	return [_scaled(v[0]), float(v[1]) * VS]


static func _scaled(prof: Array) -> Array:
	return prof.map(func(r): return [float(r[0]) * VS, float(r[1]) * VS])


static func _vessel0(s: int) -> Array:
	match s:
		0:
			# a test tube: round bottom, straight sides, a flared lip
			var r := 0.0064
			return [[[0.0, 0.0], [r * 0.6, r * 0.2], [r * 0.92, r * 0.6], [r, r * 1.1], [r, 0.03], [r * 1.12, 0.0315]], 0.0315]
		1:
			# a round flask: a bulb and a slender neck
			var r := 0.0115
			return [[[0.0, 0.0], [r * 0.55, r * 0.15], [r * 0.9, r * 0.5], [r, r * 1.0], [r * 0.9, r * 1.5], [r * 0.55, r * 1.85],
					[0.0042, r * 2.0], [0.0042, 0.03], [0.0052, 0.0315]], 0.0315]
		_:
			# a little bottle: flat-shouldered, a short neck
			var r := 0.0085
			return [[[0.0, 0.0], [r * 0.85, 0.0], [r, r * 0.25], [r, 0.019], [r * 0.85, 0.0225], [0.0042, 0.025], [0.0042, 0.03],
					[0.0052, 0.0315]], 0.0315]


static func _mesh() -> ArrayMesh:
	if _cache.has("mesh"):
		return _cache["mesh"]
	var b := K.Bag.new()
	b.use(["head"])
	# ---- the ring: a fine gold band, a twisted wire laid round its top (COLOR.g 0: it doesn't swing)
	b.paint(Color(0, 0, 0, 1), 0.0)
	b.group()
	_torus(b, Vector3.ZERO, Vector3.UP, RING_R, RING_TUBE, 60, 6)
	var tw := []
	for i in 73:
		var a := TAU * float(i % 72) / 72.0
		var rr := RING_R + 0.0026 * cos(a * 12.0)
		tw.append(Vector3(sin(a) * rr, RING_TUBE * 0.75 + 0.0012 * sin(a * 12.0), cos(a) * rr))
	b.group()
	b.round_tube(tw, Vector3.UP, 3, func(_t: float) -> float: return 0.0011, false)
	for i in N:
		var pv := pivot(i)
		var a := ang(i)
		var tang := Vector3(cos(a), 0.0, -sin(a))
		var piv2 := Vector2(pv.x, pv.z)
		# a little gold boss on the ring over each hanger (still), and the hook under it (swinging)
		b.paint(Color(0, 0, 0, 1), 0.0)
		b.group()
		b.blob(Vector3(pv.x, 0.0, pv.z), 4, 8, func(d: Vector3) -> Vector3: return d * Vector3(0.0062, 0.0058, 0.0062))
		b.paint(Color(float(i) / 10.0 + 0.001, 1, 0, 1), 1.0)
		b.group()
		_torus(b, pv + Vector3(0, -0.0006, 0), tang, 0.0026, 0.0008, 8, 4, piv2)
		# ---- the chain: links turned alternately
		var y := PIVOT_Y - 0.0026
		for c in CHAIN:
			var nrm := tang if c % 2 == 1 else Vector3(pv.x, 0.0, pv.z).normalized()
			var lc := Vector3(pv.x, y - LINK * 0.8, pv.z)
			b.group()
			# (an oval: a ring squashed along its plane's up, drawn as two half rings and straights by scaling y)
			var base: int = b.v.size()
			_torus(b, Vector3.ZERO, nrm, 0.0022, 0.0007, 6, 3, piv2)
			for q in range(base, b.v.size()):
				var p: Vector3 = b.v[q]
				b.v[q] = lc + Vector3(p.x, p.y * 1.55, p.z)
			y -= LINK * 1.6
		# ---- the vessel: a gold cap with a loop, a cork, the glass (UV.y up its glass 0..1)
		var vs := _vessel(shape(i))
		var prof: Array = vs[0]
		var gh: float = vs[1]
		var top := y - 0.0012
		var foot := top - 0.006 * VS - gh
		b.paint(Color(float(i) / 10.0 + 0.001, 1, 0, 1), 1.0)
		b.group()
		_lathe(b, Vector3(pv.x, top - 0.006 * VS, pv.z), Vector3.UP, _scaled([[0.0035, 0.0], [0.0058, 0.0004], [0.0058, 0.0042], [0.0035, 0.006],
				[0.0, 0.0062]]), 10, 1.0, piv2)
		b.paint(Color(float(i) / 10.0 + 0.001, 1, 0, 1), 3.0)
		b.group()
		_lathe(b, Vector3(pv.x, top - 0.0095 * VS, pv.z), Vector3.UP, _scaled([[0.0034, 0.0], [0.0042, 0.0035]]), 8, 1.0, piv2)
		b.paint(Color(float(i) / 10.0 + 0.001, 1, 0, 1), 2.0)
		b.group()
		_lathe(b, Vector3(pv.x, foot, pv.z), Vector3.UP, prof, 10, gh, piv2)
	_cache["mesh"] = b.commit_rigid()
	return _cache["mesh"]


# One quad per vessel for its steam: four corners at the vessel's neck (UV the corner, UV2 its pivot): the shader turns
# it to face the camera and sizes it.
static func _steam_mesh() -> ArrayMesh:
	if _cache.has("steam"):
		return _cache["steam"]
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for i in N:
		var pv := pivot(i)
		# the neck of the vessel (under its chain)
		var y := PIVOT_Y - 0.0026 - LINK * 1.6 * CHAIN - 0.0012 - 0.004 * VS
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(Vector3(pv.x, y, pv.z))
			uv.append(c)
			uv2.append(Vector2(pv.x, pv.z))
			col.append(Color(float(i) / 10.0 + 0.001, 0, 0, 1))
		var b := i * 4
		idx.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_cache["steam"] = m
	return m


# (The swing and the simmer clock are the same sums in both shaders.)
const CLOCK := """
float h1(float n) { n = fract(n * 0.1031); n *= n + 33.33; n *= n + n; return fract(n); }
// vessel k's simmer: 0..1 through its cycle (7 to 13 s), the steam and the hard bubbling in the first 30 per cent
float simmer(float k) { float per = 7.0 + 6.0 * h1(k * 3.7 + 1.0); return fract(TIME / per + h1(k * 5.3 + 2.0)); }
// its swing on the chain: radians out from the ring (about the ring's tangent) and along it
vec2 swing(float k) {
	return vec2(0.16 * sin(TIME * (1.1 + 0.23 * h1(k * 2.1)) + k * 1.9) + 0.05 * sin(TIME * 2.6 + k * 4.0),
			0.1 * sin(TIME * (0.8 + 0.2 * h1(k * 6.3)) + k * 2.7));
}
vec3 rot(vec3 p, vec3 ax, float a) { return p * cos(a) + cross(ax, p) * sin(a) + ax * dot(ax, p) * (1.0 - cos(a)); }
// a point of vessel k (pivot pv, its x and z) swung on its chain
vec3 swung(vec3 p, vec2 pv, float k) {
	vec3 piv = vec3(pv.x, -0.0052, pv.y);
	vec3 radial = normalize(vec3(pv.x, 0.0, pv.y));
	vec3 tang = vec3(radial.z, 0.0, -radial.x);
	vec2 s = swing(k);
	vec3 q = p - piv;
	q = rot(q, tang, s.x);
	q = rot(q, radial, s.y);
	return piv + q;
}
float bob() { return 0.0035 * sin(TIME * 1.3) + 0.0012 * sin(TIME * 3.1); }
"""

const HALO_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col; uniform vec3 glass_col; uniform vec3 cork_col;
varying vec3 rp;
varying float part;
varying float vk;

const vec3 POTION[6] = vec3[6](vec3(0.22, 1.0, 0.45), vec3(1.0, 0.3, 0.82), vec3(1.0, 0.55, 0.16), vec3(0.2, 0.86, 1.0),
		vec3(0.66, 0.42, 1.0), vec3(1.0, 0.88, 0.25));
""" + CLOCK + """
void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vk = floor(COLOR.r * 10.0 + 0.5);
	if (COLOR.g > 0.5) {
		VERTEX = swung(VERTEX, UV2, vk);
		NORMAL = normalize(swung(NORMAL + vec3(UV2.x, -0.0052, UV2.y), UV2, vk) - swung(vec3(UV2.x, -0.0052, UV2.y), UV2, vk));
	}
	VERTEX.y += bob();
}

float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	float sky = smoothstep(-0.3, 0.8, rv.y);
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	float fres = pow(1.0 - facing, 3.0);
	vec3 c;
	vec3 emit = vec3(0.0);
	float rough = 0.26;
	float metal = 0.55;
	float spec = 0.65;
	if (part < 1.5) {
		// gold: warm, polished, a slow glint running round the ring, a touch of its own light
		float ang = atan(rp.x, rp.z);
		float run = pow(0.5 + 0.5 * cos(ang * 2.0 - TIME * 0.9), 12.0) * (part < 0.5 ? 1.0 : 0.0);
		c = mix(gold_dark_col, gold_col, 0.45 + 0.55 * sky);
		c = mix(c, gold_hi_col, fres * 0.45 + run * 0.35);
		emit = gold_col * (0.14 + 0.25 * run);
	} else if (part < 2.5) {
		// the potion below its swaying surface, glowing, bubbling (hard while it simmers); clear glass above it
		int pidx = int(clamp(vk, 0.0, 5.0));
		vec3 pc = POTION[pidx];
		float sm = simmer(vk);
		float boil = 1.0 - smoothstep(0.0, 0.3, sm);
		float h = UV.y;
		float ar = UV.x * 6.2832;
		vec2 s = swing(vk);
		float lvl = 0.6 + 0.03 * sin(TIME * (1.4 + 0.2 * vk) + vk * 1.7) + 0.06 * s.x * cos(ar) + 0.04 * boil * sin(TIME * 13.0 + ar * 2.0);
		float liq = 1.0 - smoothstep(lvl - 0.02, lvl + 0.02, h);
		float bub = 0.0;
		for (int k = 0; k < 5; k++) {
			float fk = float(k);
			float u0 = h1(vk * 7.1 + fk * 3.3);
			float sp = (0.35 + 0.3 * h1(vk * 1.9 + fk * 5.7)) * (1.0 + 2.5 * boil);
			float yb = fract(TIME * sp + h1(vk * 2.3 + fk * 1.1)) * lvl;
			float du = (fract(UV.x - u0 + 0.5) - 0.5) * 0.08;
			float d = length(vec2(du, (h - yb) * 0.052)) - (0.0011 + 0.0006 * boil);
			bub = max(bub, band(d, 0.00035) + 0.45 * inside(d));
		}
		vec3 lc = mix(pc * 0.5, pc, smoothstep(0.0, 0.6, h));
		lc = mix(lc, mix(pc, vec3(1.0), 0.7), clamp(bub, 0.0, 1.0));
		vec3 gc = mix(glass_col * 0.3 + pc * 0.12, vec3(0.95, 0.98, 1.0), pow(1.0 - facing, 2.5) * 0.7);
		c = mix(gc, lc, liq);
		float men = band(h - lvl, 0.02);
		c = mix(c, pc * 1.2 + 0.2, men * 0.6);
		emit = pc * ((0.7 + 0.35 * boil) * liq + 0.25 * men) + pc * 0.12 * (1.0 - liq);
		rough = 0.05;
		metal = 0.0;
		spec = 0.8;
	} else {
		c = cork_col;
		rough = 0.9;
		metal = 0.0;
		spec = 0.15;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
}
"""

# A curl of steam: a soft ribbon winding up from the vessel's neck, rising and fading while it simmers, gone between.
const STEAM_SHADER := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
varying float vk;
varying float life;
""" + CLOCK + """
void vertex() {
	vk = floor(COLOR.r * 10.0 + 0.5);
	float sm = simmer(vk);
	life = sm / 0.3;
	vec3 at = swung(VERTEX, UV2, vk);
	at.y += bob();
	vec4 pv = MODELVIEW_MATRIX * vec4(at, 1.0);
	// (sized in the model's own scale: the halo's holder is scaled to the head)
	float sc = length(MODEL_MATRIX[0].xyz);
	vec2 corner = (UV - vec2(0.5, 0.0)) * vec2(0.06, 0.11) * sc;
	pv.xy += corner;
	pv.y += 0.012 * life * sc;
	POSITION = PROJECTION_MATRIX * pv;
}

void fragment() {
	if (life > 1.0) { discard; }
	vec2 q = UV;
	float k = vk;
	// the ribbon's middle winds as it rises, wider and fainter toward the top
	float y = q.y;
	float x = 0.5 + 0.17 * sin(y * 7.0 - TIME * 2.4 + k * 2.0) * smoothstep(0.0, 0.6, y) + 0.05 * sin(y * 15.0 + TIME * 3.1 + k);
	float w = mix(0.05, 0.2, y);
	float d = abs(q.x - x) / w;
	float a = exp(-d * d * 2.2);
	// a second, thinner curl beside it
	float x2 = 0.5 - 0.12 * sin(y * 9.0 - TIME * 3.0 + k * 3.0) * smoothstep(0.1, 0.8, y);
	a = max(a, 0.6 * exp(-pow(abs(abs(q.x - x2) / (w * 0.6)), 2.0) * 2.2) * smoothstep(0.3, 0.6, y));
	// it climbs as its life runs: the lower part fades first, the whole of it fades out at the end
	float head = mix(0.35, 1.05, life);
	a *= smoothstep(head, head - 0.35, y) * smoothstep(life * 0.8 - 0.1, life * 0.8 + 0.25, y);
	a *= smoothstep(0.0, 0.08, y) * (1.0 - smoothstep(0.75, 1.0, life)) * smoothstep(0.0, 0.08, life);
	a *= 0.5;
	vec3 col = vec3(0.92, 0.95, 1.0);
	ALBEDO = col * a;
	ALPHA = a;
}
"""
