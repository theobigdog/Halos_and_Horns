# The Equalizer halo (crown id "eq_halo", "Equalizer": DJ Sqrltail_'s own crown since Dec 13, from his note's
# picture: "change his halo to be a music equalizer. The bars should fluctuate as if music were playing and it should
# slowly spin around his head"). Any angel may wear it: it is fitted over whatever head the hull describes (scaled to its
# width), as the acorn halo is.
#   - a thin gold ring, BARS thin bars standing on it (since Dec 15 each bar its own colour of a spectrum, red on the
#     bass to violet on the treble, deep at the foot to a softly glowing pale top) and a faint
#     reflection of them hanging under it (MIRROR), like a music visualiser's spectrum turned into a circle; bars and
#     ring widen in the vertex shader so they never draw thinner than ~1.5 pixels (no shimmer at a distance);
#   - every bar's height comes from the shader: smooth value noise per bar (an integer hash on a lattice, quintic eased,
#     so a bar only ever rises and falls: none flashes on or off, none drops below BAR_MIN), a soft beat on the bass bars
#     (a raised cosine at 2 Hz, subtle) and a slow swell of the "song" (0.15 Hz); its brightness never pulses (each bar
#     is shaded along its own length, whatever its height; emission modest, well under the glow threshold);
#   - the whole ring turns once every SPIN seconds;
#   - each halo keeps its own clock (EqClock: a copy of the material with its own `seed`), so no two DJs bob together.
#     Looks only and local (from the node's id: nothing to match between screens). No particles, no instance uniforms.
# The mesh is built with every bar at its full height (so its bounds are right) and the shader lowers each top.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const SH = preload("res://scripts/tall/squirrel_angel_head.gd")

const ID := "eq_halo"
const LABEL := "Equalizer halo"

const BARS := 44
const R := 0.17            # the ring's radius (head-bone units, on DJ Sqrltail_'s own head; scaled to any other)
const TUBE := 0.005        # the ring's thickness
const BAR_W := 0.0078      # a bar across (along the ring); the shader never lets it draw thinner than ~1.5 pixels
const BAR_D := 0.006       # a bar's depth (out from the ring)
const BAR_MIN := 0.026     # the lowest a bar gets, above the ring's middle
const BAR_MAX := 0.086     # the highest (a bar ranges over ~3x)
const MIRROR := 0.4        # the faint reflection hanging under the ring: this share of a bar's height
const SPIN := 16.0         # seconds a turn
const CLEAR := 0.125       # the ring's height over the top of the head
const TILT := 0.1          # leaning back a little, as the acorn halo does

static var _cache := {}


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "EqHalo"
	var own := _hull_size(SH.hull())
	var hs := _hull_size(hull_pts)
	if hull_pts.is_empty() or hs[1] <= 0.0:
		hs = own
	# (sized against the head it was made for, SH.OWN_HULL_W: his head was reshaped on Dec 15)
	var k := clampf(hs[1] / SH.OWN_HULL_W, 0.6, 2.5)
	var holder := Node3D.new()
	holder.name = "Halo"
	holder.position = Vector3(0, hs[0] + CLEAR * k, hs[2])
	holder.rotation.x = TILT
	holder.scale = Vector3.ONE * k
	n.add_child(holder)
	var mi := EqClock.new()
	mi.name = "Ring"
	mi.mesh = mesh()
	mi.material_override = material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	# (a steady warm light: it never pulses with the bars)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.84, 0.5)
	l.light_energy = 0.22
	l.omni_range = 0.9 * k
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = holder.position + Vector3(0, 0.03 * k, 0)
	n.add_child(l)
	return n


# [top, half-width a little under the top, middle front to back] of a head's hull (the acorn halo's measure).
static func _hull_size(pts: PackedVector3Array) -> Array:
	var top := -INF
	for p in pts:
		top = maxf(top, p.y)
	var rx := 0.0
	var z0 := INF
	var z1 := -INF
	for p in pts:
		if absf(p.y - (top - 0.06)) < 0.012:
			rx = maxf(rx, absf(p.x))
		if p.y > top - 0.1:
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	return [top if top > -INF else 0.38, rx, (z0 + z1) * 0.5 if z1 > z0 else 0.0]


# Round the origin in the holder's space (rigid). UV2.y: 0 the ring, 1 a bar (UV2.x its number); UV.y 1 a bar's top
# corners (the shader lowers them), UV.x across a bar's face.
static func mesh() -> ArrayMesh:
	if _cache.has("mesh"):
		return _cache["mesh"]
	var b := K.Bag.new()
	b.use(["head"])
	b.paint(Color(1, 1, 1, 1), 0.0)
	var rings := []
	var u2 := []
	for i in 65:
		var a := TAU * i / 64.0
		var o := Vector3(sin(a), 0.0, cos(a))
		var ring := []
		for j in 8:
			var bq := TAU * j / 8.0
			ring.append(o * (R + cos(bq) * TUBE) + Vector3.UP * sin(bq) * TUBE * 0.8)
		rings.append(ring)
		u2.append(Vector2(0.0, 0.0))
	b.group()
	b.tube(rings, false, u2)
	# the bars: four sides and an end each (their feet inside the ring), every face its own smoothing group (flat).
	# UV2.y 1 a bar standing up, 2 its faint reflection hanging under the ring; UV.y 1 at the far end (which the shader
	# moves), UV2.x the bar's number.
	b.paint(Color(1, 1, 1, 1), 1.0)
	for kind: int in [1, 2]:
		var dn := 1.0 if kind == 1 else -1.0
		for i in BARS:
			var a := TAU * (i + 0.5) / BARS
			var o := Vector3(sin(a), 0.0, cos(a))
			var t := Vector3(cos(a), 0.0, -sin(a))
			var c := o * (R + 0.0005)
			var y0 := -TUBE * 0.4 * dn
			var y1 := BAR_MAX * dn * (1.0 if kind == 1 else MIRROR)
			var hw := BAR_W * 0.5
			var hd := BAR_D * 0.5
			var corners := [c - t * hw - o * hd, c + t * hw - o * hd, c + t * hw + o * hd, c - t * hw + o * hd]
			for f in 4:
				var p0: Vector3 = corners[f]
				var p1: Vector3 = corners[(f + 1) % 4]
				var mid := (p0 + p1) * 0.5 - c
				b.group()
				var q0 := b.add(p0 + Vector3.UP * y0, Vector2(0, 0), Vector2(i, kind))
				var q1 := b.add(p1 + Vector3.UP * y0, Vector2(1, 0), Vector2(i, kind))
				var q2 := b.add(p1 + Vector3.UP * y1, Vector2(1, 1), Vector2(i, kind))
				var q3 := b.add(p0 + Vector3.UP * y1, Vector2(0, 1), Vector2(i, kind))
				b.tri(q0, q1, q2, mid)
				b.tri(q0, q2, q3, mid)
			b.group()
			var tq := []
			for f in 4:
				tq.append(b.add((corners[f] as Vector3) + Vector3.UP * y1, Vector2(0.5, 1), Vector2(i, kind)))
			b.tri(tq[0], tq[1], tq[2], Vector3.UP * dn)
			b.tri(tq[0], tq[2], tq[3], Vector3.UP * dn)
	_cache["mesh"] = b.commit_rigid()
	return _cache["mesh"]


static func material() -> ShaderMaterial:
	var code := SHADER.replace("$BARS", "%d.0" % BARS).replace("$MIN", "%.4f" % BAR_MIN).replace("$MAX", "%.4f" % BAR_MAX)
	code = code.replace("$SPIN", "%.2f" % SPIN).replace("$MIRROR", "%.3f" % MIRROR).replace("$R", "%.4f" % R)
	code = code.replace("$BW", "%.4f" % BAR_W)
	# (colours as seen, sent as Vector3s: a Color given to a vec3 uniform is lost when the material is duplicated (EqClock)
	# or saved, and arrives linearised; the shader converts once)
	return K.material("eq_halo", code, {"gold_col": _v("#f4c55a"), "deep_col": _v("#c46f16"), "hi_col": _v("#ffe9a6")})


static func _v(hex: String) -> Vector3:
	var c := Color(hex)
	return Vector3(c.r, c.g, c.b)


# The halo's node: its own copy of the material with its own clock (`seed`). Looks only and local.
class EqClock extends MeshInstance3D:
	func _ready() -> void:
		if material_override is ShaderMaterial and not has_meta("eq_own"):
			var m: ShaderMaterial = material_override.duplicate()
			m.set_shader_parameter("seed", float(absi(hash(get_instance_id())) % 100000) * 0.013)
			material_override = m
			set_meta("eq_own", true)


const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 gold_col; uniform vec3 deep_col; uniform vec3 hi_col;
uniform float seed = 0.0;
uniform float preview = -1.0;   // (a preview tool's frozen moment; -1 the clock)
const float BARS = $BARS;
const float BAR_MIN = $MIN;
const float BAR_MAX = $MAX;
const float MIRROR = $MIRROR;
const float SPIN = $SPIN;
const float R = $R;
const float BAR_W = $BW;
varying float bar;
varying float along;
varying float band;

uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h1(float i, float k) { return float(ih(uint(int(i) + 4096) ^ ih(uint(int(k) + 977))) & 16777215u) / 16777215.0; }
// The Prismatic pair's rainbow (CLAUDE.md): spectrum(t) runs red (0) to violet (1).
vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
vec3 spectrum(float t) { return hue(t * 0.8); }
// Smooth 1D value noise (lattice from the integer hash, quintic easing: no jumps, no kinks).
float vn(float t, float k) {
	float i = floor(t);
	float f = t - i;
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(h1(i, k), h1(i + 1.0, k), f);
}

// How high bar i stands at time t (BAR_MIN .. BAR_MAX), as a spectrum mirrored round the ring: the bass bars tallest,
// bobbing a little to a soft beat, the treble shorter and quicker, all of it swelling and settling with the "song".
float bar_h(float i, float t) {
	float pos = abs(fract((i + 0.5) / BARS + 0.25) * 2.0 - 1.0);    // 0 the bass, 1 the treble (twice round the ring)
	float beat = pow(0.5 + 0.5 * cos(6.2832 * 2.0 * t + i * 0.05), 3.0);
	float rate = mix(0.9, 2.2, pos);
	float n = vn(t * rate + i * 7.31, i) * 0.7 + vn(t * rate * 1.7 + 3.7, i + 40.0) * 0.3;
	float song = 0.7 + 0.3 * vn(t * 0.15, 900.0);
	float v = (0.05 + 0.8 * n * mix(1.0, 0.7, pos) + 0.15 * beat * (1.0 - pos)) * song;
	v = smoothstep(0.0, 1.0, clamp((v - 0.12) / 0.7, 0.0, 1.0));    // (spread over the whole range: short to tall)
	return mix(BAR_MIN, BAR_MAX, v);
}

void vertex() {
	float t = (preview >= 0.0 ? preview : TIME) + seed;
	bar = UV2.y;
	along = UV.y;
	band = abs(fract((UV2.x + 0.5) / BARS + 0.25) * 2.0 - 1.0);    // 0 the bass .. 1 the treble, as in bar_h
	if (UV2.y > 0.5) {
		float h = bar_h(UV2.x, t);
		if (UV2.y < 1.5) {
			VERTEX.y -= UV.y * (BAR_MAX - h);
		} else {
			VERTEX.y += UV.y * (BAR_MAX - h) * MIRROR;
		}
	}
	// never thinner than ~1.5 pixels (a thin bright bar slipping between pixels shimmers): bars widen round their own
	// middle line, the ring round its own core
	float dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float px = 2.0 * dist / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	float sc = length(MODEL_MATRIX[0].xyz);
	float grow = clamp(1.5 * px / (BAR_W * sc), 1.0, 2.6);
	vec2 dir = normalize(VERTEX.xz + vec2(1e-6));
	if (UV2.y > 0.5) {
		float a = 6.2832 * (UV2.x + 0.5) / BARS;
		vec2 c = vec2(sin(a), cos(a)) * (R + 0.0005);
		VERTEX.xz = c + (VERTEX.xz - c) * grow;
	} else {
		vec3 c = vec3(dir.x * R, 0.0, dir.y * R);
		VERTEX = c + (VERTEX - c) * grow;
	}
	float a = 6.2832 * fract((t + seed * 3.0) / SPIN);
	float ca = cos(a);
	float sa = sin(a);
	VERTEX.xz = vec2(ca * VERTEX.x + sa * VERTEX.z, -sa * VERTEX.x + ca * VERTEX.z);
	NORMAL.xz = vec2(ca * NORMAL.x + sa * NORMAL.z, -sa * NORMAL.x + ca * NORMAL.z);
}

void fragment() {
	vec3 c = gold_col;
	vec3 e = gold_col * 0.45;
	float metal = 0.55;
	if (bar > 0.5) {
		// (Dec 15, Ted: "it would be more identifiable if the spiking sound bars were colors, not just golden") each bar
		// its own colour, as on a spectrum analyser: red on the bass through orange, yellow, green and blue to violet on
		// the treble (twice round the ring, mirrored, as the heights are). Along each bar from its foot: the colour deep,
		// then full, then a paler glowing top (by the place along the bar, so a bar glows the same whatever its height:
		// nothing pulses)
		float u = clamp(along, 0.0, 1.0);
		vec3 hue_c = spectrum(band);
		c = mix(hue_c * 0.45, hue_c, smoothstep(0.0, 0.55, u));
		c = mix(c, mix(hue_c, vec3(1.0), 0.4), smoothstep(0.75, 1.0, u));
		e = c * mix(0.35, 0.8, smoothstep(0.6, 1.0, u));
		metal = 0.1;
		if (bar > 1.5) {
			// the reflection: dimmer, fading away from the ring
			c = hue_c * mix(0.55, 0.3, u);
			e = c * 0.3 * (1.0 - u);    // (u clamped: a hair past 1 made e negative and pow() NaN, which glowed white)
		}
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	EMISSION = pow(max(e, vec3(0.0)), vec3(2.2)) * 0.55;
	METALLIC = metal;
	ROUGHNESS = 0.38;
	SPECULAR = 0.45;
}
"""
