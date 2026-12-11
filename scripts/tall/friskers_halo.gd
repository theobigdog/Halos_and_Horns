# Friskers' crown, "pawprint_halo" ("Paw-print halo"; Dec 10, Ted's note: an animal-keeper angel). A thin gold halo
# floating over the head, set round with five little paw prints in rose-pink enamel on gold discs (none straight in
# front of his face), sprigs of green enamel leaves twining between them, and a bluebird perched on its left side.
#   - Everything moves in its shader from TIME (no script): the halo bobs gently; the bird (on its own clock) looks
#     about in quick turns and holds, cocks its head, flicks its tail, now and then flutters its wings and gives a
#     little hop on the ring. Every move is a rotation of a part about its own pivot, so nothing comes apart.
# Built round the holder's origin (the ring's centre) at a size for a head of half width RX; crown() fits it to a hull
# (alchemist_halo.gd's fit). No particles, no instance uniforms.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

const RX := 0.125              # the head half width this size is drawn for
const RING_R := 0.13
const RING_TUBE := 0.0048
const CLEAR := 0.095           # the ring this far over the top of the head (and its hair)
const TILT := 0.1
const PAWS := [0.75, 1.65, 2.6, -2.6, -1.65, -0.75]   # their angles round the ring (0 his front, + his left)
const BIRD_TH := 1.25          # where the bird perches
const BIRD_SIZE := 1.25

# Part ids (CUSTOM0.w)
const P_GOLD := 0.0
const P_PAW := 1.0
const P_LEAF := 2.0
const P_BODY := 20.0           # the bird: its body
const P_HEAD := 21.0
const P_TAIL := 22.0
const P_WING := 23.0           # COLOR.r its side (0 its left, 1 right)
const P_BEAK := 24.0
const P_EYE := 25.0
const P_LEGS := 26.0

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "PawprintHalo"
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
	var fr := bird_frame()
	mi.material_override = K.material("friskers_halo", SHADER, {"bx": fr.basis.x, "by": fr.basis.y, "bz": fr.basis.z, "bo": fr.origin})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	return n


# A point on the ring's circle at angle th (0 his front, + his left), its outward direction.
static func ring_pt(th: float) -> Vector3:
	return Vector3(sin(th), 0.0, cos(th)) * RING_R


static func _mesh() -> ArrayMesh:
	if _cache.has("mesh"):
		return _cache["mesh"]
	var b := K.Bag.new()
	b.use(["head"])
	# the ring
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	var rows := []
	for i in 73:
		var th := TAU * i / 72.0
		var out := Vector3(sin(th), 0.0, cos(th))
		var row := []
		for j in 8:
			var a := TAU * j / 8.0
			row.append(out * (RING_R + cos(a) * RING_TUBE) + Vector3.UP * sin(a) * RING_TUBE)
		rows.append(row)
	var rings := []
	for i in 72:
		rings.append(rows[i])
	rings.append(rows[0])
	b.tube(rings, false)
	# the paw prints: a gold disc on the ring's outside, a rose enamel print on it
	for th: float in PAWS:
		var out := Vector3(sin(th), 0.0, cos(th))
		var c := out * (RING_R + RING_TUBE * 0.6)
		var side := Vector3.UP.cross(out).normalized()
		b.group()
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		var disc := []
		for j in 12:
			var a := TAU * j / 12.0
			disc.append(c + (side * cos(a) + Vector3.UP * sin(a)) * 0.021)
		var ci: int = b.add(c + out * 0.004)
		var back: int = b.add(c - out * 0.003)
		var ids := []
		for p: Vector3 in disc:
			ids.append(b.add(p))
		for j in 12:
			b.tri(ci, ids[j], ids[(j + 1) % 12], out)
			b.tri(back, ids[(j + 1) % 12], ids[j], -out)
		b.paint(Color(1, 1, 1, 1), P_PAW)
		var bs := Basis(side, Vector3.UP, out)
		b.group()
		b.blob(c + out * 0.0045 + Vector3.UP * -0.0042, 4, 8, func(d: Vector3) -> Vector3: return bs * (d * Vector3(0.0086, 0.007, 0.0032)))
		for t in 4:
			var a := -0.95 + 0.633 * t
			var tc := c + out * 0.0045 + side * sin(a) * 0.0122 + Vector3.UP * (0.0034 + cos(a) * 0.005)
			b.group()
			b.blob(tc, 3, 6, func(d: Vector3) -> Vector3: return bs * (d * Vector3(0.0035, 0.0041, 0.0026)))
	# leaves twining round between the paws: pairs of little blades off the ring
	b.paint(Color(1, 1, 1, 1), P_LEAF)
	for i in 12:
		var th := TAU * (i + 0.5) / 12.0 + 0.13
		var near := false
		for pt: float in PAWS:
			if absf(wrapf(th - pt, -PI, PI)) < 0.2:
				near = true
		if near or absf(wrapf(th - BIRD_TH, -PI, PI)) < 0.22:
			continue
		for s: float in [-1.0, 1.0]:
			var out := Vector3(sin(th), 0.0, cos(th))
			var tan := Vector3(cos(th), 0.0, -sin(th))
			var root := out * RING_R + Vector3.UP * RING_TUBE * 0.6 * s
			var dir := (tan * 0.8 + Vector3.UP * 0.6 * s + out * 0.25).normalized()
			var across := dir.cross(out).normalized()
			b.group()
			var lrows := []
			for k in 6:
				var t := float(k) / 5.0
				var w := 0.0055 * sin(PI * minf(t * 1.05, 1.0))
				var p := root + dir * 0.022 * t + out * 0.003 * sin(PI * t)
				lrows.append([p - across * w, p + out * 0.0012, p + across * w])
			b.grid(lrows, func(_p: Vector3) -> Vector3: return out, false)
	_bird(b)
	_cache["mesh"] = b.commit_rigid()
	return _cache["mesh"]


# ================================================================ the bluebird (its own frame: feet on the ring at the origin)

static func _ell(p: Vector3, c: Vector3, r: Vector3) -> float:
	var q := (p - c) / r
	return (q.length() - 1.0) * minf(r.x, minf(r.y, r.z))


static func _smin(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return lerpf(b, a, h) - k * h * (1.0 - h)


static func _sdf_blob(b, c: Vector3, lat: int, lon: int, sdf: Callable, far := 0.06) -> void:
	b.blob(c, lat, lon, func(d: Vector3) -> Vector3:
		var lo := 0.0
		var hi := far
		for k in 20:
			var mid := (lo + hi) * 0.5
			if float(sdf.call(c + d * mid)) < 0.0:
				lo = mid
			else:
				hi = mid
		return d * (lo + hi) * 0.5)


# The bird's frame in the holder's: at BIRD_TH on the ring's top, facing out and a little forward.
static func bird_frame() -> Transform3D:
	var out := Vector3(sin(BIRD_TH), 0.0, cos(BIRD_TH))
	var fwd := (out + Vector3(0, 0, 0.7)).normalized()
	var x := Vector3.UP.cross(fwd).normalized()
	return Transform3D(Basis(x, Vector3.UP, fwd).scaled(Vector3.ONE * BIRD_SIZE), ring_pt(BIRD_TH) + Vector3.UP * RING_TUBE * 0.8)


static func _bird(b) -> void:
	var fr := bird_frame()
	var bag := K.Bag.new()
	bag.use(["head"])
	bag.group()
	bag.paint(Color(1, 1, 1, 1), P_BODY)
	_sdf_blob(bag, Vector3(0, 0.017, -0.002), 12, 18, func(p: Vector3) -> float:
		var d := _ell(p, Vector3(0, 0.016, -0.003), Vector3(0.0125, 0.0135, 0.018))
		return _smin(d, _ell(p, Vector3(0, 0.02, 0.007), Vector3(0.0115, 0.012, 0.011)), 0.006))
	bag.group()
	bag.paint(Color(1, 1, 1, 1), P_HEAD)
	_sdf_blob(bag, Vector3(0, 0.034, 0.01), 12, 18, func(p: Vector3) -> float:
		return _ell(p, Vector3(0, 0.034, 0.01), Vector3(0.0102, 0.0098, 0.0105)))
	bag.group()
	bag.paint(Color(1, 1, 1, 1), P_BEAK)
	var bt := Vector3(0, 0.0325, 0.0262)
	var bring := []
	for j in 6:
		var a := TAU * j / 6.0
		bring.append(Vector3(cos(a) * 0.0032, 0.0335 + sin(a) * 0.0024, 0.018))
	var ti: int = bag.add(bt)
	var ids := []
	for p: Vector3 in bring:
		ids.append(bag.add(p))
	for j in 6:
		bag.tri(ids[j], ids[(j + 1) % 6], ti, (bring[j] as Vector3) - Vector3(0, 0.0335, 0.018))
	for s: float in [-1.0, 1.0]:
		bag.group()
		bag.paint(Color(0.0 if s > 0.0 else 1.0, 1, 1, 1), P_EYE)
		bag.blob(Vector3(0.0082 * s, 0.0365, 0.0158), 5, 8, func(d: Vector3) -> Vector3: return d * Vector3(0.0022, 0.0026, 0.0026))
		# a folded wing along its side
		bag.group()
		bag.paint(Color(0.0 if s > 0.0 else 1.0, 1, 1, 1), P_WING)
		var wrows := []
		for i in 7:
			var t := float(i) / 6.0
			var z := lerpf(0.012, -0.03, t)
			var y := lerpf(0.026, 0.012, t) - 0.004 * t * t
			var w := 0.009 * sin(PI * minf(0.15 + t * 0.9, 1.0)) + 0.001
			var xo := (0.0118 - 0.004 * t) * s
			wrows.append([Vector3(xo, y + w, z), Vector3(xo + 0.0022 * s, y, z), Vector3(xo, y - w, z)])
		bag.grid(wrows, func(_p: Vector3) -> Vector3: return Vector3(s, 0, 0), false)
	# the tail: a fan of feathers out behind, cocked a little up
	bag.group()
	bag.paint(Color(1, 1, 1, 1), P_TAIL)
	var trows := []
	for i in 6:
		var t := float(i) / 5.0
		var p := Vector3(0, 0.014 + 0.004 * t, -0.016 - 0.024 * t)
		var w := lerpf(0.004, 0.0085, t)
		trows.append([p + Vector3(-w, 0, 0), p + Vector3(0, 0.0012, 0), p + Vector3(w, 0, 0)])
	bag.grid(trows, func(_p: Vector3) -> Vector3: return Vector3.UP, false)
	# little legs down to the ring, toes round it
	bag.paint(Color(1, 1, 1, 1), P_LEGS)
	for s: float in [-1.0, 1.0]:
		bag.group()
		bag.round_tube([Vector3(0.0045 * s, 0.008, 0.001), Vector3(0.0045 * s, 0.0, 0.002)], Vector3(0, 0, 1), 5, func(_t: float) -> float: return 0.0011)
		bag.group()
		bag.round_tube([Vector3(0.0045 * s, 0.0, -0.004), Vector3(0.0045 * s, 0.0005, 0.002), Vector3(0.0045 * s, -0.0025, 0.0075)], Vector3.UP, 5, func(_t: float) -> float: return 0.0009)
	# into the halo's bag, moved onto the ring (the shader takes each point back into the bird's own frame with
	# bird_frame(), sent as its uniforms bx, by, bz, bo, to move it about its own pivots)
	for i in bag.v.size():
		bag.v[i] = fr * bag.v[i]
	var base: int = b.v.size()
	b.v.append_array(bag.v)
	b.col.append_array(bag.col)
	b.uv.append_array(bag.uv)
	b.uv2.append_array(bag.uv2)
	b.part.append_array(bag.part)
	for g in bag.grp:
		b.grp.append(g + 10000)
	for w in bag.wfn:
		b.wfn.append(b.cur_rule)
	for i in bag.idx:
		b.idx.append(i + base)


const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
varying float part;
varying vec4 vc;

// the bird's frame in the holder (bird_frame()): its basis columns and origin, and its size
uniform vec3 bx = vec3(1.0, 0.0, 0.0);
uniform vec3 by = vec3(0.0, 1.0, 0.0);
uniform vec3 bz = vec3(0.0, 0.0, 1.0);
uniform vec3 bo = vec3(0.0);

const vec3 GOLD = vec3(0.86, 0.66, 0.26);
const vec3 GOLD_DARK = vec3(0.5, 0.33, 0.1);
const vec3 GOLD_HI = vec3(1.0, 0.94, 0.72);
const vec3 ROSE = vec3(0.96, 0.58, 0.63);
const vec3 LEAF = vec3(0.36, 0.66, 0.26);
const vec3 BLUE = vec3(0.24, 0.52, 0.88);
const vec3 BLUE_DARK = vec3(0.12, 0.27, 0.55);
const vec3 RUST = vec3(0.93, 0.52, 0.22);
const vec3 BELLY = vec3(0.97, 0.94, 0.88);
const vec3 DARK = vec3(0.08, 0.07, 0.07);

uint hu(uint x) { x ^= x >> 16u; x *= 0x7feb352du; x ^= x >> 15u; x *= 0x846ca68bu; x ^= x >> 16u; return x; }
float hf(float n) { return float(hu(uint(int(floor(n)) + 100000))) / 4294967295.0; }
vec3 rot_x(vec3 v, float a) { float c = cos(a); float s = sin(a); return vec3(v.x, v.y * c - v.z * s, v.y * s + v.z * c); }
vec3 rot_y(vec3 v, float a) { float c = cos(a); float s = sin(a); return vec3(v.x * c + v.z * s, v.y, -v.x * s + v.z * c); }
vec3 rot_z(vec3 v, float a) { float c = cos(a); float s = sin(a); return vec3(v.x * c - v.y * s, v.x * s + v.y * c, v.z); }
float look(float t, float per, float seed) {
	float k = floor(t / per);
	float f = fract(t / per);
	return mix(hf(k * 7.0 + seed) * 2.0 - 1.0, hf((k + 1.0) * 7.0 + seed) * 2.0 - 1.0, smoothstep(0.88, 0.95, f));
}
float flick(float t, float per, float seed) {
	float k = floor(t / per);
	float f = t - k * per - hf(k * 3.0 + seed) * (per - 0.8);
	return smoothstep(0.0, 0.05, f) * (1.0 - smoothstep(0.08, 0.3, f));
}

void vertex() {
	float t = TIME;
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	part = CUSTOM0.w;
	vc = COLOR;
	mat3 bf = mat3(bx, by, bz);
	mat3 bi = inverse(bf);
	if (part > 19.5) {
		// the bird, in its own frame (q), then back
		vec3 q = bi * (v - bo);
		vec3 qn = normalize(bi * n);
		lp = q;
		float tb = t + 3.7;
		float hop = flick(tb, 7.3, 2.0);
		if (part > 20.5 && part < 21.5 || part > 23.5 && part < 25.5) {
			float yaw = 0.7 * look(tb, 2.3, 5.0);
			float ck = look(tb + 0.8, 3.1, 9.0);
			float cock = 0.35 * sign(ck) * ck * ck;
			vec3 pv = vec3(0.0, 0.028, 0.008);
			q = pv + rot_y(rot_z(q - pv, cock), yaw);
			qn = rot_y(rot_z(qn, cock), yaw);
		}
		if (part > 21.5 && part < 22.5) {
			float fl = flick(tb + 1.3, 2.9, 7.0);
			vec3 pv = vec3(0.0, 0.014, -0.016);
			q = pv + rot_x(q - pv, -0.5 * fl);
			qn = rot_x(qn, -0.5 * fl);
		}
		if (part > 22.5 && part < 23.5) {
			// now and then the wings flutter open a little (with the hop)
			float side = vc.r > 0.5 ? -1.0 : 1.0;
			float fw = hop * (0.6 + 0.4 * sin(tb * 40.0));
			vec3 pv = vec3(0.01 * side, 0.024, 0.008);
			q = pv + rot_z(q - pv, 0.9 * fw * side);
			qn = rot_z(qn, 0.9 * fw * side);
		}
		if (part < 25.5) {
			q.y += 0.006 * sin(min(hop * 3.0, 1.0) * 3.1416) * step(0.01, hop);
		}
		v = bo + bf * q;
		n = normalize(bf * qn);
	} else {
		lp = v;
	}
	// the halo bobs gently
	v.y += 0.004 * sin(t * 1.3);
	VERTEX = v;
	NORMAL = n;
}

vec3 goldc(vec3 n, vec3 view, mat4 ivm) {
	vec3 rv = (ivm * vec4(reflect(-view, n), 0.0)).xyz;
	float sky = smoothstep(-0.3, 0.8, rv.y);
	float fres = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	vec3 c = mix(GOLD_DARK, GOLD, 0.45 + 0.55 * sky);
	return mix(c, GOLD_HI, fres * 0.45 + 0.25 * pow(sky, 6.0));
}

void fragment() {
	vec3 nv = normalize(NORMAL);
	vec3 c = GOLD;
	float rough = 0.3;
	float metal = 0.0;
	float spec = 0.5;
	vec3 emit = vec3(0.0);
	if (part < 0.5) {
		c = goldc(nv, VIEW, INV_VIEW_MATRIX);
		metal = 0.65;
		rough = 0.26;
		emit = GOLD * 0.12;
	} else if (part < 1.5) {
		// rose enamel: glossy, a soft glow
		float facing = clamp(dot(nv, VIEW), 0.0, 1.0);
		c = mix(ROSE * 0.75, ROSE * 1.08, facing);
		rough = 0.15;
		spec = 0.7;
		emit = ROSE * 0.12;
	} else if (part < 2.5) {
		float facing = abs(dot(nv, VIEW));
		c = mix(LEAF * 0.7, LEAF * 1.1, facing);
		rough = 0.25;
		spec = 0.6;
		emit = LEAF * 0.06;
	} else {
		vec3 q = lp;
		rough = 0.8;
		spec = 0.3;
		if (part < 20.5) {
			// blue back, a rust-orange breast, a white belly
			float breast = smoothstep(0.004, 0.0, q.y - 0.025 + 0.4 * max(q.z, 0.0)) * smoothstep(-0.004, 0.006, q.z);
			float belly = smoothstep(0.012, 0.004, q.y) * smoothstep(-0.012, 0.0, q.z);
			float top = smoothstep(0.0, 0.01, q.y - 0.012 - 0.3 * q.z);
			c = mix(RUST, BLUE, top);
			c = mix(c, RUST * 1.05, breast * (1.0 - top * 0.5));
			c = mix(c, BELLY, belly);
		} else if (part < 21.5) {
			c = mix(BLUE * 1.05, BLUE_DARK, smoothstep(0.03, 0.045, q.y) * 0.3);
			c = mix(c, RUST, smoothstep(0.03, 0.026, q.y) * smoothstep(0.012, 0.02, q.z));
		} else if (part < 22.5) {
			c = BLUE_DARK * 1.1;
		} else if (part < 23.5) {
			c = mix(BLUE, BLUE_DARK, smoothstep(0.0, -0.02, q.z));
		} else if (part < 24.5) {
			c = DARK * 1.6;
			rough = 0.4;
		} else if (part < 25.5) {
			c = DARK;
			rough = 0.1;
			spec = 0.8;
		} else {
			c = vec3(0.35, 0.28, 0.24);
		}
		c *= 0.94 + 0.08 * hf(floor(q.x * 3000.0) + floor(q.y * 3000.0) * 7.0);
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = pow(clamp(emit, 0.0, 2.0), vec3(2.2));
}
"""
