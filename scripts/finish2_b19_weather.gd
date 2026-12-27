# Finish, second round, batch 19 (Dec 24): what the weather and the years leave on a building.
#   cloister(root, look)   cloister.gd's snowbound look (3): snow that lies thick at the walls, thins and breaks at the eaves so the slates
#                          show, drifts, caps on the wall tops, icicles; its overgrown look (2): ivy up the walls and over them, moss on
#                          the slates, the copings and the walls' feet
# cloister.gd keeps the plan and everything one bumps into; finish2_b14.gd has the beds, the herbs and the single ivy leaves near by.
# All of it lies on what is there: nothing here is solid.
extends RefCounted

const CL = preload("res://scripts/cloister.gd")
const MossGL = preload("res://scripts/moss_glsl.gd")

static var _cache := {}
static var _mats := {}


# ---------------------------------------------------------------- one mesh, gathered

class Heap:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()

	func mesh() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TANGENT] = t
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m

	# Rows of points, smooth: each row the same length. It faces `up` (about).
	func grid(rows: Array, up: Vector3, col := Color.WHITE) -> void:
		var h := rows.size()
		var w: int = (rows[0] as Array).size()
		var first := v.size()
		var mid_n: Vector3 = ((rows[mini(h / 2 + 1, h - 1)][w / 2] as Vector3) - (rows[maxi(h / 2 - 1, 0)][w / 2] as Vector3)).cross((rows[h / 2][mini(w / 2 + 1, w - 1)] as Vector3) - (rows[h / 2][maxi(w / 2 - 1, 0)] as Vector3))
		var turned := mid_n.dot(up) < 0.0
		for i in h:
			for j in w:
				var a: Vector3 = (rows[mini(i + 1, h - 1)][j] as Vector3) - (rows[maxi(i - 1, 0)][j] as Vector3)
				var b: Vector3 = (rows[i][mini(j + 1, w - 1)] as Vector3) - (rows[i][maxi(j - 1, 0)] as Vector3)
				var nn := a.cross(b)
				nn = nn.normalized() if nn.length() > 1e-9 else up
				v.append(rows[i][j])
				n.append(-nn if turned else nn)
				t.append_array([1.0, 0.0, 0.0, 1.0])
				c.append(col)
				uv.append(Vector2.ZERO)
				uv2.append(Vector2.ZERO)
		for i in h - 1:
			for j in w - 1:
				var p := first + i * w + j
				# (Godot's front is clockwise)
				if turned:
					ix.append_array([p, p + w, p + 1, p + 1, p + w, p + w + 1])
				else:
					ix.append_array([p, p + 1, p + w, p + 1, p + w + 1, p + w])

	# An icicle: a slim cone, a little bent, from `p` down.
	func icicle(p: Vector3, long: float, r: float, seed: float) -> void:
		var first := v.size()
		var bend := Vector3(sin(seed * 7.0), 0.0, cos(seed * 11.0)) * long * 0.03
		for k in 2:
			for j in 5:
				var a := TAU * j / 5.0 + seed
				var d := Vector3(cos(a), 0.0, sin(a))
				var rr := r * (1.0 if k == 0 else 0.56)
				v.append(p + d * rr + Vector3.DOWN * long * 0.42 * k + bend * k)
				n.append((d + Vector3.DOWN * 0.1).normalized())
				t.append_array([1.0, 0.0, 0.0, 1.0])
				c.append(Color(1, 1, 1, 0))
				uv.append(Vector2.ZERO)
				uv2.append(Vector2.ZERO)
		v.append(p + Vector3.DOWN * long + bend * 1.4)
		n.append(Vector3.DOWN)
		t.append_array([1.0, 0.0, 0.0, 1.0])
		c.append(Color(1, 1, 1, 0))
		uv.append(Vector2.ZERO)
		uv2.append(Vector2.ZERO)
		for j in 5:
			var q := first + j
			var e := first + (j + 1) % 5
			ix.append_array([q, q + 5, e, e, q + 5, e + 5, q + 5, first + 10, e + 5])

	# A flat piece: corners a (low left), across, up; its own metres in UV from `o`; `own` = two numbers for the whole piece (UV2).
	func sheet(a: Vector3, across: Vector3, up: Vector3, o: Vector2, own: Vector2, col: Color, lean := 0.0, lean1 := 0.0) -> void:
		var first := v.size()
		var x := across.normalized()
		var y := (up - x * up.dot(x)).normalized()
		var nn := x.cross(y)
		var w := across.length()
		var h := up.dot(y)
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			var u := q.x * w + q.y * (lean if q.x == 0.0 else lean1)
			v.append(a + x * u + y * h * q.y)
			n.append(nn)
			t.append_array([x.x, x.y, x.z, 1.0])
			c.append(col)
			uv.append(o + Vector2(u, h * q.y))
			uv2.append(own)
		ix.append_array([first, first + 2, first + 1, first, first + 3, first + 2])


# ---------------------------------------------------------------- noise (the same in the shader: moss_glsl.gd's mz_n)

static func _h(x: float, y: float) -> float:
	var a := fposmod(x * 0.1031, 1.0)
	var b := fposmod(y * 0.1031, 1.0)
	var d := a * (b + 33.33) + b * (a + 33.33) + a * (a + 33.33)
	return fposmod((a + d + b + d) * (a + d), 1.0)


static func _n(x: float, y: float) -> float:
	var ix := floorf(x)
	var iy := floorf(y)
	var fx := x - ix
	var fy := y - iy
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	return lerpf(lerpf(_h(ix, iy), _h(ix + 1.0, iy), fx), lerpf(_h(ix, iy + 1.0), _h(ix + 1.0, iy + 1.0), fx), fy)


# ---------------------------------------------------------------- the materials

# Snow (COLOR.a 1) and ice (0): the colors of snow_caps.gd, so a snowed-in map's roofs match. Bluer where it lies in a hollow.
const SNOW := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
varying vec3 lp;
varying vec3 ln;
""" + MossGL.LIB + """
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	if (COLOR.a > 0.5) {
		float near = 1.0 - smoothstep(8.0, 22.0, -VERTEX.z);
		vec2 p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * lp.xz + lp.y * vec2(0.75, 0.62);
		float lump = mz_n(p * 2.5) * 0.6 + mz_n(p * 9.0) * 0.4;
		// (dents, and the wind's low ripples)
		float a0 = mz_n(p * 3.1 + 5.0);
		vec2 d = vec2(a0 - mz_n(p * 3.1 + vec2(5.35, 5.0)), a0 - mz_n(p * 3.1 + vec2(5.0, 5.35))) * 0.34;
		vec2 r = vec2(p.x * 2.2, p.y * 9.0) + 1.4 * mz_n(p * 1.3 + 3.0);
		float b0 = mz_n(r);
		d += vec2(b0 - mz_n(r + vec2(0.3, 0.0)), b0 - mz_n(r + vec2(0.0, 0.3))) * vec2(0.08, 0.3);
		d += (vec2(mz_n(p * 34.0), mz_n(p * 34.0 + 17.0)) - 0.5) * 0.18 * near;
		vec3 n = normalize(ln + vec3(d.x, 0.0, d.y)) * (FRONT_FACING ? 1.0 : -1.0);   // (a blanket: one sheet, seen from under a lip too)
		NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
		ALBEDO = mix(vec3(0.45, 0.535, 0.70), vec3(0.72, 0.765, 0.84), smoothstep(0.15, 0.95, lump * 0.45 + 0.6 * clamp(n.y, 0.0, 1.0) - 0.05));
		ROUGHNESS = 0.85;
		SPECULAR = 0.3;
		vec2 g = floor(p * 90.0);
		float rr = mz_h(g);
		float tw = fract(rr * 57.0 + dot(VIEW, vec3(3.1, 5.3, 2.7)) * 1.7);
		EMISSION = vec3(0.75, 0.85, 1.0) * step(0.988, rr) * smoothstep(0.86, 1.0, tw) * near * 0.35;
	} else {
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		ALBEDO = mix(vec3(0.50, 0.68, 0.86), vec3(0.93, 0.97, 1.0), rim);
		ROUGHNESS = 0.12;
		SPECULAR = 0.7;
	}
}
"""

# What grows. COLOR.a 1: a sheet of ivy on a wall (UV metres from the plant's foot; UV2 how wide and how high it has grown; COLOR.r its
# number, COLOR.g how far out this layer lies, 0 the one on the wall). 0.5: a card of five leaves (UV -1..1). 0: moss (UV metres, UV2.x how much,
# its lower and its upper corners differ; COLOR.b 1: snow blown onto a wall, the same crumbs in white).
const GROWN := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
varying flat vec2 size;
varying flat vec4 own;
varying vec2 much;
""" + MossGL.LIB + """
void vertex() { size = UV2; own = COLOR; much = UV2; }
// how deep inside the plant's outline a place is (m); finish2_b19_weather.gd `_in_ivy` is the same
float in_ivy(vec2 p, vec2 s, float id) {
	float t = clamp(p.y / s.y, 0.0, 1.0);
	float w = s.x * 0.5 * mix(0.24, 1.0, smoothstep(0.0, 0.5, t)) * sqrt(max(1.0 - t * t * t, 0.0));
	float way = (mz_n(vec2(p.y * 0.6, id * 31.0)) - 0.5) * s.x * 0.34 * smoothstep(0.0, 0.3, t);
	float m = w - abs(p.x - way);
	m += (mz_n(vec2(p.x * 1.7 + id * 40.0, p.y * 0.9)) - 0.5) * s.x * 0.36;
	m += (mz_n(vec2(p.x * 5.5 + id * 70.0, p.y * 1.4)) - 0.55) * 0.75 * smoothstep(0.25, 1.0, t);
	return min(m, (0.93 - t) * s.y * 0.9 + (mz_n(vec2(p.x * 4.0 + id * 9.0, 3.0)) - 0.5) * 0.9) - smoothstep(0.32, 0.18, mz_n(p * 1.6 + id * 17.0)) * 0.5;
}
// an ivy leaf hanging down from its stalk: how far inside (1 middle, 0 rim), and its ribs
vec2 leaf(vec2 d, float len) {
	float a = abs(atan(d.x, -d.y));
	float r = max(max(1.0 - 1.15 * a, 0.82 - 0.95 * abs(a - 1.12)), 0.62 - 0.55 * abs(a - 2.1)) * len;
	r = max(r, 0.4 * len);
	float rib = min(min(abs(sin(a)) + step(1.57, a), abs(sin(a - 1.12)) + step(1.4, abs(a - 1.12))), abs(sin(a - 2.1)) + step(1.4, abs(a - 2.1)));
	return vec2(1.0 - length(d) / r, rib * length(d) / len);
}
void fragment() {
	vec3 col;
	float gone = 1.0;
	vec2 tilt = vec2(0.0);
	float shade = 1.0;
	if (own.a > 0.25) {
		bool card = own.a < 0.75;
		float cell = 0.088;
		float px = max(length(dFdx(UV)), length(dFdy(UV))) * (card ? 0.15 : 1.0);
		float fine = 1.0 - smoothstep(0.03, 0.065, px);
		float best = -1.0;
		vec2 at = vec2(0.0);
		float who = 0.0;
		float rib = 1.0;
		float m = 0.0;
		if (card) {
			for (int i = 0; i < 5; i++) {
				float k = float(i);
				vec2 c = vec2(i == 0 ? -0.42 : (i == 1 ? 0.44 : (i == 2 ? 0.0 : (i == 3 ? -0.48 : 0.42))), i == 0 ? 0.42 : (i == 1 ? 0.34 : (i == 2 ? 0.0 : (i == 3 ? -0.30 : -0.46))));
				float h = mz_h(vec2(k * 3.0 + 1.0, floor(own.r * 255.0 + 0.5)));
				float tr = (h - 0.5) * 1.3;
				vec2 d = UV - c * 0.92 - vec2(0.0, 0.22);
				d = vec2(d.x * cos(tr) - d.y * sin(tr), d.x * sin(tr) + d.y * cos(tr));
				vec2 l = leaf(d, 0.52);
				if (l.x > 0.0 && 0.3 * l.x + fract(h * 7.0) + 0.4 > best) { best = 0.3 * l.x + fract(h * 7.0) + 0.4; at = d / 0.52; who = h; rib = l.y; }
			}
			gone = step(best, 0.0);
			m = 0.4;
		} else {
			vec2 p = UV;
			m = in_ivy(p, size, own.r);
			vec2 g = vec2(p.x / cell + own.g * 5.3, p.y / (cell * 0.8) + own.g * 3.7);
			for (int y = -1; y <= 1; y++) {
				for (int x = -1; x <= 1; x++) {
					vec2 c = floor(g) + vec2(float(x), float(y));
					float h = mz_h(c + own.g * 91.0 + floor(own.r * 255.0 + 0.5));
					float h2 = mz_h(c.yx + 37.0 + own.g * 13.0);
					vec2 mid = (c + 0.5 + 0.55 * (vec2(h, h2) - 0.5));
					vec2 world = (mid - vec2(own.g * 5.3, own.g * 3.7)) * vec2(cell, cell * 0.8);
					if (in_ivy(world, size, own.r) < 0.02 + own.g * 0.16 + 0.12 * h2 * h2 || h2 < own.g * 0.45) { continue; }
					vec2 d = (g - mid) * vec2(cell, cell * 0.8) - vec2(0.0, 0.02);
					float tr = (h2 - 0.5) * 1.5;
					d = vec2(d.x * cos(tr) - d.y * sin(tr), d.x * sin(tr) + d.y * cos(tr));
					float len = 0.072 * mix(0.75, 1.2, h);
					vec2 l = leaf(d, len);
					float z = 0.35 * l.x + fract(h * 13.0);
					if (l.x > 0.0 && z > best) { best = z; at = d / len; who = h; rib = l.y; }
				}
			}
			// (far off: no single leaves, the same mass)
			gone = mix(step(m + (mz_n(UV * 9.0) - 0.5) * 0.12, 0.06 + own.g * 0.2), step(best, 0.0), fine);
			if (own.g < 0.01 && best < 0.0 && m + (mz_n(UV * 17.0) - 0.5) * 0.24 > 0.26) { gone = 0.0; }      // (between the leaves, well inside: stems and shadow)
		}
		float age = mz_n(UV * (card ? 0.4 : 1.1) + own.r * 60.0);
		vec3 young = vec3(0.40, 0.54, 0.20);
		vec3 old = vec3(0.21, 0.35, 0.15);
		col = mix(old, young, clamp(0.12 + 0.55 * who + 0.35 * (age - 0.5) + 0.35 * smoothstep(0.35, 0.0, m), 0.0, 1.0));
		col = mix(col, vec3(0.45, 0.25, 0.14), step(0.982, fract(who * 23.0)) * 0.6);
		float lit = clamp(best / 1.3, 0.0, 1.0);
		vec3 near_col = col * (0.70 + 0.45 * lit) * (1.0 + 0.32 * smoothstep(0.075, 0.02, rib));
		near_col = best < 0.0 ? vec3(0.085, 0.11, 0.05) : near_col;
		float cl = mz_n(UV * (card ? 1.0 : 12.0) + own.r * 9.0);
		col = mix(mix(old, young, 0.42 + 0.35 * (age - 0.5)) * (0.48 + 0.75 * cl), near_col, fine);
		shade = mix(0.85, mix(0.55, 1.0, lit), fine);
		tilt = best < 0.0 ? vec2(0.0) : (vec2(fract(who * 5.0), fract(who * 11.0) - 0.75) - vec2(0.5, 0.0)) * 0.9 * fine + at * 0.35 * fine + vec2(0.0, (cl - 0.5) * 0.6 * (1.0 - fine));
		ROUGHNESS = mix(0.9, 0.55, fine);
		SPECULAR = mix(0.1, 0.32, fine);
		BACKLIGHT = card ? vec3(0.05, 0.09, 0.02) : vec3(0.0);
	} else {
		float px = max(length(dFdx(UV)), length(dFdy(UV)));
		float k1 = 1.0 - smoothstep(0.015, 0.05, px);
		float k2 = 1.0 - smoothstep(0.005, 0.016, px);
		float big = mz_n(UV * 0.8 + own.r * 50.0) * 0.55 + mz_n(UV * 2.7 + own.r * 20.0) * 0.45;
		// (it creeps out in crumbs: every size of lump has its say at the edge)
		float mid = mz_n(UV * 7.0 + 2.0);
		float small = mz_n(UV * 19.0 + 6.0);
		float crumb = mz_n(UV * 58.0 + 1.0);
		float e = much.x + (big - 0.5) * 1.25 + (mid - 0.5) * 0.42 + (small - 0.5) * 0.42 * k1 + (crumb - 0.5) * 0.4 * k2;
		gone = step(e, 0.5);
		float hair = mz_n(UV * vec2(210.0, 150.0));
		float h0 = small * 0.55 * k1 + crumb * 0.3 * k2 + hair * 0.15 * k2;
		float hx = mz_n(UV * 19.0 + 6.0 + vec2(0.22, 0.0)) * 0.55 * k1 + mz_n(UV * 58.0 + 1.0 + vec2(0.3, 0.0)) * 0.3 * k2;
		float hy = mz_n(UV * 19.0 + 6.0 + vec2(0.0, 0.22)) * 0.55 * k1 + mz_n(UV * 58.0 + 1.0 + vec2(0.0, 0.3)) * 0.3 * k2;
		tilt = vec2(h0 - hair * 0.15 * k2 - hx, h0 - hair * 0.15 * k2 - hy) * 1.9;
		float thick = clamp((e - 0.5) * 2.2, 0.0, 1.0);
		vec3 deep = mix(vec3(0.17, 0.215, 0.085), vec3(0.30, 0.345, 0.14), mz_n(UV * 1.7 + 30.0));
		col = mix(vec3(0.315, 0.35, 0.17), deep, smoothstep(0.0, 0.35, thick));
		col = mix(col, vec3(0.36, 0.30, 0.14), smoothstep(0.64, 0.82, mz_n(UV * 2.3 + 71.0)) * 0.42);
		col *= mix(1.0, 0.62 + 0.8 * (small * 0.6 + crumb * 0.4 * k2 + 0.2 * (1.0 - k2)), k1) * (0.86 + 0.28 * mid) * (1.0 + (hair - 0.5) * 0.4 * k2);
		if (own.b > 0.5) {      // (no moss at all: snow the wind has packed onto a wall)
			col = mix(vec3(0.76, 0.81, 0.89), vec3(0.87, 0.895, 0.935), smoothstep(0.0, 0.5, thick) * (0.55 + 0.45 * mid));
			tilt *= 0.6;
		}
		ROUGHNESS = 0.96;
		SPECULAR = 0.12;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	NORMAL_MAP = normalize(vec3(tilt, 1.0)) * 0.5 + 0.5;
	AO = shade;
	AO_LIGHT_AFFECT = 0.4;
	ALPHA = 1.0 - gone;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
"""


static func material(m: String) -> ShaderMaterial:
	if not _mats.has(m):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(SNOW if m == "snow" else GROWN)
		var mat := ShaderMaterial.new()
		mat.shader = sh
		_mats[m] = mat
	return _mats[m]


# (fx_warmup.gd)
static func materials() -> Array:
	return [material("snow"), material("grown")]


static func _add(root: Node3D, mesh: ArrayMesh, m: String, called: String) -> void:
	var mi := MeshInstance3D.new()
	mi.name = called
	mi.mesh = mesh
	mi.material_override = material(m)
	mi.set_meta("no_grime", true)
	mi.set_meta("no_collide", true)
	root.add_child(mi)


# ---------------------------------------------------------------- the cloister

static func cloister(root: Node3D, look: int) -> void:
	if look != 2 and look != 3:
		return
	if not _cache.has(look):
		var k := Heap.new()
		if look == 3:
			_cl_roofs(k)
			_cl_walls(k)
			_cl_room(k)
			_cl_garth(k)
			_cl_ice(k)
		else:
			_cl_ivy(k)
			_cl_moss(k)
		_cache[look] = k.mesh()
	_add(root, _cache[look], "snow" if look == 3 else "grown", "Snow" if look == 3 else "Overgrown")
	if look == 3:
		if not _cache.has("blown"):
			var k := Heap.new()
			_cl_blown(k)
			_cache["blown"] = k.mesh()
		_add(root, _cache["blown"], "grown", "BlownSnow")


# How the snow's edge lies on a slope, from its rim up onto its back: [how far in from the rim, share of its thickness, metres on top of that].
const RIM := [[0.07, 0.0, -0.03], [-0.035, 0.0, 0.004], [-0.06, 0.42, 0.0], [-0.02, 0.8, 0.0], [0.09, 1.0, 0.0]]


# How far the snow has slipped or melted back from an eave, at `u` along it: here and there a tongue of bare slates.
static func _bare(u: float, half: float, seed: float) -> float:
	var a := maxf(_n(u * 0.62 + seed, seed * 3.0) - 0.5, 0.0) * 3.4 + maxf(_n(u * 2.3 + seed, seed + 9.0) - 0.45, 0.0) * 0.5
	return a * smoothstep(0.0, 0.9, half - absf(u))


# The four walks' roofs. They meet on the diagonals, where the snow of two slides together and lies deeper: heights come from the place
# itself, so the two sides agree there.
static func _cl_roofs(k: Heap) -> void:
	const N := 26
	const M := 6
	var tv := CL.RT * sqrt(1.0 + CL.PITCH * CL.PITCH)
	for s in 4:
		var rows := []
		for r in RIM.size() + M:
			var row := []
			for i in N + 1:
				var f := lerpf(-1.0, 1.0, float(i) / N)
				var rim := CL.EAVE_D + _bare(f * CL.EAVE_D, CL.EAVE_D, 3.0 + s * 17.0)
				var d := rim
				var share := 1.0
				var plus := 0.0
				if r < RIM.size():
					d += RIM[r][0]
					share = RIM[r][1]
					plus = RIM[r][2]
				else:
					d = lerpf(rim + 0.09, CL.OI - 0.004, pow(float(r - RIM.size() + 1) / M, 0.9))
				var p := CL.pt(s, f * d, d, 0.0)
				var th := 0.1 + 0.075 * _n(p.x * 0.9 + 7.0, p.z * 0.9 + 3.0) + 0.05 * _n(p.x * 2.6, p.z * 2.6)
				th += 0.2 * pow(smoothstep(6.3, CL.OI, d), 1.6) + 0.1 * exp(-(d - absf(f * d)) / 0.4) * smoothstep(CL.EAVE_D, CL.EAVE_D + 0.6, d)
				p.y = CL._under(d) + tv + 0.01 + th * share + plus
				row.append(p)
			rows.append(row)
		k.grid(rows, Vector3.UP)


# A cap of snow along a ledge: `a` to `b2` the ledge's middle line, `wide` its half width (over the edge a little), `side` across it.
static func _cap(k: Heap, a: Vector3, b2: Vector3, side: Vector3, wide: float, high: float, n: int, seed: float, taper := [true, true], up := Vector3.UP, slump := 0.0) -> void:
	var rows := []
	var long := a.distance_to(b2)
	for i in n + 1:
		var t := float(i) / n
		var e := 1.0
		if taper[0]:
			e *= sqrt(clampf(t * long / 0.16, 0.0, 1.0))
		if taper[1]:
			e *= sqrt(clampf((1.0 - t) * long / 0.16, 0.0, 1.0))
		var p := a.lerp(b2, t)
		var h := high * e * (0.62 + 0.75 * _n(p.x * 1.7 + p.z * 1.7 + seed, seed * 5.0 + p.y))
		var w := wide * lerpf(0.9, 1.0, e) + 0.014 * (_n(t * long * 3.0, seed + 2.0) - 0.4)
		var row := []
		for q: Array in [[-1.0, -0.02], [-1.07, 0.3], [-0.72, 0.86], [slump, 1.0], [0.72, 0.86], [1.07, 0.3], [1.0, -0.02]]:
			var lift: float = q[1] * h if q[1] > 0.0 else -0.012
			row.append(p + side * float(q[0]) * w + up * lift)
		rows.append(row)
	k.grid(rows, up)


static func _cl_walls(k: Heap) -> void:
	# the parapet's coping: corner to corner, mitered, so it runs round without a joint
	var y := CL.OW_TOP + 0.12
	const PROF := [[-1.0, -0.02], [-1.09, 0.3], [-0.7, 0.86], [0.0, 1.0], [0.7, 0.86], [1.09, 0.3], [1.0, -0.02]]
	var mid := (CL.OI - 0.06 + CL.O + 0.06) * 0.5
	var half := (CL.O + 0.06 - CL.OI + 0.06) * 0.5
	for s in 4:
		for part: Array in ([[-1.0, 1.0]] if s != 2 else [[-1.0, -2.36 / mid], [2.36 / mid, 1.0]]):
			var n := 16 if s != 2 else 7
			var rows := []
			for i in n + 1:
				var f := lerpf(part[0], part[1], float(i) / n)
				var e := 1.0 if s != 2 else sqrt(clampf((absf(f) * mid - 2.34) / 0.2, 0.0, 1.0))
				var row := []
				for q: Array in PROF:
					var d := mid + half * float(q[0])
					var p := CL.pt(s, f * d, d, 0.0)
					var at := CL.pt(s, f * mid, mid, 0.0)
					var h := (0.07 + 0.17 * _n(at.x * 0.9 + 4.0, at.z * 0.9 + 2.0)) * e
					p.y = y + (float(q[1]) * h if q[1] > 0.0 else -0.012)
					row.append(p)
				rows.append(row)
			k.grid(rows, Vector3.UP)
	# the low walls round the garth: blown in from the garden's side
	var ue := CL.AC - CL.CP
	var open := CL.span() * 0.5
	for s in 4:
		var out: Vector3 = CL.ax(s)[1]
		for sg: float in [-1.0, 1.0]:
			_cap(k, CL.pt(s, sg * (ue + 0.02), CL.AC, CL.DC), CL.pt(s, sg * (open + 0.05), CL.AC, CL.DC), out, 0.29, 0.085, 8, 11.0 * s + sg, [false, true], Vector3.UP, -0.35)
	# drifts at the walls' feet, outside, and a cap on each pilaster
	for s in 4:
		var stops := [-CL.O + 0.02, CL.O - 0.02]
		if s == 0:
			stops = [-CL.O + 0.02, -1.45, 1.45, CL.O - 0.02]
		elif s == 2:
			stops = [-CL.O + 0.02, -CL.RX - 0.1, CL.RX + 0.1, CL.O - 0.02]
		for j in range(0, stops.size(), 2):
			var a := CL.pt(s, stops[j], CL.O + 0.068, 0.0)
			var b2 := CL.pt(s, stops[j + 1], CL.O + 0.068, 0.0)
			_drift(k, a, b2, CL.ax(s)[1], 0.126, 0.36, 7.0 + s * 13.0)
			_ledge(k, CL.pt(s, stops[j], CL.O, 0.57), CL.pt(s, stops[j + 1], CL.O, 0.57), CL.ax(s)[1], 3.0 + s * 5.0)
		for i in 4:
			var u := CL.support_u(i) * 1.55
			if (s == 0 and absf(u) < 1.9) or (s == 2 and absf(u) < CL.RX + 0.5):
				continue
			var out: Vector3 = CL.ax(s)[1]
			_cap(k, CL.pt(s, u - 0.33, CL.O + 0.1, CL.OW_TOP - 0.13), CL.pt(s, u + 0.33, CL.O + 0.1, CL.OW_TOP - 0.13), out, 0.085, 0.07, 2, u + s * 3.0, [false, false])
	# the bell-cote's two slopes
	var z := CL.CZ + (CL.OI + CL.O) * 0.5
	var sl := atan2(CL.COTE_APEX - CL.COTE_HEAD, CL.COTE_OUT)
	for sx: float in [-1.0, 1.0]:
		var nrm := Vector3(sx * sin(sl), cos(sl), 0.0)
		var e := Vector3(sx * (CL.COTE_OUT + 0.075), CL.COTE_HEAD - 0.075 * tan(sl), z) + nrm * 0.118
		var r := Vector3(sx * 0.03, CL.COTE_APEX - 0.03 * tan(sl), z) + nrm * 0.118
		_cap(k, e, r, Vector3.BACK, (CL.O - CL.OI) * 0.5 + 0.055, 0.1, 4, 31.0 + sx, [true, false], nrm)


# Snow blown against a wall's foot from `a` to `b2`: `wide` how far it may reach, `high` how high. It runs out before the corners (the wind
# sweeps those bare).
static func _drift(k: Heap, a: Vector3, b2: Vector3, out: Vector3, wide: float, high: float, seed: float) -> void:
	var rows := []
	var long := a.distance_to(b2)
	var n := maxi(int(long * 1.5), 3)
	for i in n + 1:
		var u := long * i / n
		var e := smoothstep(0.0, 1.0, minf(u, long - u) / 0.9)
		var h := high * (0.2 + 1.15 * _n(u * 0.75 + seed, 5.0)) * e
		var w := wide * lerpf(0.55, 1.0, _n(u * 1.4 + seed, 8.0)) * lerpf(0.15, 1.0, e)
		var p := a.lerp(b2, float(i) / n)
		rows.append([p - out * 0.01 + Vector3.UP * (h + 0.012), p + out * w * 0.3 + Vector3.UP * h * 0.86, p + out * w * 0.75 + Vector3.UP * h * 0.42, p + out * w + Vector3.DOWN * 0.01])
	k.grid(rows, out + Vector3.UP)


# What stays lying on the plinth's narrow ledge, with gaps.
static func _ledge(k: Heap, a: Vector3, b2: Vector3, out: Vector3, seed: float) -> void:
	var rows := []
	var long := a.distance_to(b2)
	var n := maxi(int(long * 1.4), 3)
	for i in n + 1:
		var u := long * i / n
		var h := 0.16 * (_n(u * 1.1 + seed, 3.0) - 0.28) * smoothstep(0.0, 0.3, minf(u, long - u))
		var p := a.lerp(b2, float(i) / n)
		rows.append([p - out * 0.01 + Vector3.UP * h, p + out * 0.045 + Vector3.UP * h * 0.7, p + out * 0.077 + Vector3.DOWN * 0.006])
	k.grid(rows, out + Vector3.UP)


# The chapter room: its two slopes, the caps on the gables' copings and the ridge, its sills, the drifts round it.
static func _cl_room(k: Heap) -> void:
	const N := 14
	const M := 5
	var sl := sqrt(1.0 + CL.RP * CL.RP)
	var zf := CL.CZ - CL.OI - 0.31
	var zb := CL.CZ + CL.RZ1 + 0.37
	var eave := CL.RX + CL.ROH
	var ridge := CL.RE + CL.RX * CL.RP
	for sg: float in [-1.0, 1.0]:
		var rows := []
		for r in RIM.size() + M:
			var row := []
			for i in N + 1:
				var z := lerpf(zf, zb, float(i) / N)
				var off := _bare(z * 1.2, 99.0, 40.0 + sg * 6.0) * 0.8
				var x := off
				var share := 1.0
				var plus := 0.0
				if r < RIM.size():
					x += RIM[r][0]
					share = RIM[r][1]
					plus = RIM[r][2]
				else:
					x = lerpf(off + 0.09, eave - 0.1, pow(float(r - RIM.size() + 1) / M, 0.9))
				var th := 0.11 + 0.08 * _n(x * 1.1 + 3.0, z * 1.1 + sg * 5.0) + 0.05 * _n(x * 2.9, z * 2.9 + sg)
				var ax := eave - x
				row.append(Vector3(sg * ax, CL.RE + (CL.RX - ax) * CL.RP + 0.2 * sl + 0.01 + th * share + plus, z))
			rows.append(row)
		k.grid(rows, Vector3.UP)
		# the gables' copings, up the slope
		var nrm := Vector3(sg * CL.RP, 1.0, 0.0) / sl
		var off2 := 0.2 * sqrt(1.0 + CL.RP * CL.RP) * cos(atan(CL.RP)) + 0.07 + 0.064
		for gz: Array in [[CL.CZ + CL.RZ1 - 0.08, CL.CZ + CL.RZ1 + 0.38], [CL.CZ - CL.OI + 0.08, CL.CZ - CL.OI - 0.32]]:
			var zm: float = (gz[0] + gz[1]) * 0.5
			var e := Vector3(sg * (CL.RX + 0.06), CL.RE - 0.06 * CL.RP, zm) + nrm * off2
			var r2 := Vector3(sg * 0.1, ridge - 0.1 * CL.RP, zm) + nrm * off2
			_cap(k, e, r2, Vector3.BACK, absf(gz[1] - gz[0]) * 0.5 + 0.004, 0.1, 9, 50.0 + sg + zm, [true, false], nrm)
	var cy := ridge + 0.2 * sl + 0.02 + 0.11
	_cap(k, Vector3(0.0, cy, CL.CZ - CL.OI - 0.02), Vector3(0.0, cy, CL.CZ + CL.RZ1 - CL.ROH - 0.0), Vector3.RIGHT, 0.185, 0.13, 12, 60.0)
	for w: Array in CL.RWIN:
		var sx := float(w[0])
		_cap(k, Vector3(sx * (CL.RX - 0.13), CL.WIN_B, CL.CZ + float(w[1]) - 0.3), Vector3(sx * (CL.RX - 0.13), CL.WIN_B, CL.CZ + float(w[1]) + 0.3), Vector3.RIGHT, 0.12, 0.09, 3, float(w[1]) + sx, [false, false])
	_cap(k, Vector3(-0.39, CL.BWIN[1], CL.CZ + CL.RZ1 + 0.13), Vector3(0.39, CL.BWIN[1], CL.CZ + CL.RZ1 + 0.13), Vector3.BACK, 0.12, 0.09, 3, 71.0, [false, false])
	# round its foot
	var rx := CL.RX + 0.068
	for sg: float in [-1.0, 1.0]:
		_drift(k, Vector3(sg * rx, 0.0, CL.CZ - CL.O - 0.06), Vector3(sg * rx, 0.0, CL.CZ + CL.RZ1), Vector3(sg, 0.0, 0.0), 0.34, 0.5, 21.0 + sg * 4.0)
	_drift(k, Vector3(-rx, 0.0, CL.CZ + CL.RZ1 - 0.068), Vector3(rx, 0.0, CL.CZ + CL.RZ1 - 0.068), Vector3.FORWARD, 0.235, 0.42, 31.0)
	# the gate's step, trodden bare in the middle
	for sg: float in [-1.0, 1.0]:
		_cap(k, Vector3(sg * 0.72, 0.1, CL.CZ + CL.O + 0.29), Vector3(sg * 1.38, 0.1, CL.CZ + CL.O + 0.29), Vector3.BACK, 0.225, 0.09, 4, 80.0 + sg)


# The garth: snow swept up against the low walls and the beds, thin at the cleared paths; caps on the fountain's rim and its bowl.
static func _cl_garth(k: Heap) -> void:
	const N := 13
	var g := CL.AC - CL.AT * 0.5 - 0.004
	for qx: float in [-1.0, 1.0]:
		for qz: float in [-1.0, 1.0]:
			var rows := []
			for i in N + 1:
				var row := []
				for j in N + 1:
					var x := lerpf(0.5, g, float(i) / N)
					var z := lerpf(0.5, g, float(j) / N)
					var w := Vector2(qx * x, qz * z)
					var open := smoothstep(0.0, 0.32, minf(minf(x, z) - 0.6 - 0.12 * (_n(w.x * 1.8 + 3.0, w.y * 1.8) - 0.5), Vector2(x, z).length() - 1.56))
					var h := 0.05 + 0.05 * _n(w.x * 1.1 + 9.0, w.y * 1.1) + 0.02 * _n(w.x * 3.0, w.y * 3.0)
					h += 0.24 * exp(-(g - x) / 0.34) * (0.5 + _n(w.y * 0.9, 2.0 + qx)) + 0.24 * exp(-(g - z) / 0.34) * (0.5 + _n(w.x * 0.9, 5.0 + qz))
					var bed := maxf(absf(x - 3.05), absf(z - 3.05)) - 0.9
					h += 0.1 * exp(-maxf(bed, 0.0) / 0.2)
					if bed < 0.0:
						h = minf(h, 0.12)      # (under the bed's own snow)
					row.append(Vector3(w.x, CL.GY - 0.03 + (h + 0.03) * open, CL.CZ + w.y))
				rows.append(row)
			k.grid(rows, Vector3.UP)
	var c := Vector3(0.0, 0.0, CL.CZ)
	for e: Array in [[1.2, 0.1, 0.622, 0.075, 16, 0.0], [0.532, 0.036, 1.6, 0.05, 16, 0.4]]:
		var rows := []
		for i in int(e[4]) + 1:
			var a := TAU * i / float(e[4])
			var r: float = e[0]
			if e[5] == 0.0:      # (the basin has eight sides)
				r *= cos(TAU / 16.0) / cos(fposmod(a - TAU / 16.0, TAU / 8.0) - TAU / 16.0)
			var d := Vector3(cos(a), 0.0, sin(a))
			var h: float = float(e[3]) * (0.5 + 0.9 * _n(d.x * 2.0 + 5.0, d.z * 2.0 + 5.0))
			var row := []
			for q: Array in [[-1.0, -0.02], [-0.85, 0.75], [0.0, 1.0], [0.85, 0.75], [1.0, -0.02]]:
				row.append(c + d * (r + float(q[0]) * float(e[1])) + Vector3.UP * (float(e[2]) + (float(q[1]) * h if q[1] > 0.0 else -0.01)))
			rows.append(row)
		k.grid(rows, Vector3.UP)


# Snow the wind has packed onto the outer walls: up from the foot, down from under the coping. More on the front and on one side.
static func _cl_blown(k: Heap) -> void:
	var f1 := CL.O - 0.02
	for s in 4:
		var along: Vector3 = CL.ax(s)[0]
		var m: float = [0.06, -0.06, 0.0, 0.08][s]
		for fu: Array in {0: [[-f1, -1.3], [1.3, f1]], 2: [[-f1, -CL.RX - 0.08], [CL.RX + 0.08, f1]]}.get(s, [[-f1, f1]]):
			_strip(k, CL.pt(s, fu[0], CL.O + 0.076, 0.0), along * (fu[1] - fu[0]), Vector3.UP * 0.49, Vector2(fu[0], 0.0), 0.6 + m, 0.42 + m, 0.41 + s * 0.13, 0.0, 1.0)
			_strip(k, CL.pt(s, fu[0], CL.O + 0.007, 0.575), along * (fu[1] - fu[0]), Vector3.UP * 1.9, Vector2(fu[0], 0.6), 0.54 + m, -0.2 + m, 0.41 + s * 0.13, 0.0, 1.0)
		_strip(k, CL.pt(s, -f1, CL.O + 0.007, 4.9), along * f1 * 2.0, Vector3.UP * 1.19, Vector2(-f1, 4.9), -0.25 + m, 0.44 + m, 0.2 + s * 0.1, 0.0, 1.0)
	for sg: float in [-1.0, 1.0]:
		var z0 := CL.CZ - CL.O - 0.08
		var z1 := CL.CZ + CL.RZ1 + 0.02
		var from := Vector3(sg * (CL.RX + 0.007), 0.575, z0 if sg > 0.0 else z1)
		_strip(k, from, Vector3(0.0, 0.0, (z1 - z0) * sg), Vector3.UP * 0.74, Vector2(z0, 3.0), 0.55, 0.0, 0.62 + sg * 0.2, 0.0, 1.0)
	_strip(k, Vector3(CL.RX - 0.02, 0.575, CL.CZ + CL.RZ1 - 0.007), Vector3.LEFT * (CL.RX - 0.02) * 2.0, Vector3.UP * 0.74, Vector2(0.0, 5.0), 0.55, 0.0, 0.27, 0.0, 1.0)


# Icicles, in companies: along the walks' eaves, the chapter room's, under the coping by the gate and the fountain's bowl.
static func _cl_ice(k: Heap) -> void:
	for s in 4:
		for i in 26:
			var u := lerpf(-3.8, 3.8, (i + 0.2 + 0.6 * _h(i, s + 3.0)) / 26.0)
			var many := _n(u * 0.9 + s * 5.0, 14.0)
			if _bare(u, CL.EAVE_D, 3.0 + s * 17.0) > 0.12 or many < 0.33:
				continue
			k.icicle(CL.pt(s, u, CL.EAVE_D - 0.035, CL._under(CL.EAVE_D) + 0.15), 0.12 + 0.62 * many * _h(i + 7.0, s) + 0.08, 0.017 + 0.016 * _h(i, s + 9.0), i + s * 3.0)
	for sg: float in [-1.0, 1.0]:
		for i in 18:
			var z := lerpf(CL.CZ - CL.OI - 0.6, CL.CZ + CL.RZ1 + 0.5, (i + 0.2 + 0.6 * _h(i, sg + 30.0)) / 18.0)
			if _bare(z * 1.2, 99.0, 40.0 + sg * 6.0) > 0.12:
				continue
			k.icicle(Vector3(sg * (CL.RX + CL.ROH + 0.035), CL.RE - CL.ROH * CL.RP + 0.2, z), 0.16 + 0.55 * _h(i + 4.0, sg + 8.0), 0.018 + 0.016 * _h(i, sg + 2.0), i * 1.3)
	for i in 9:
		var a := TAU * (i + 0.5 * _h(i, 60.0)) / 9.0
		k.icicle(Vector3(cos(a) * 0.553, 1.58, CL.CZ + sin(a) * 0.553), 0.06 + 0.12 * _h(i, 61.0), 0.011, i)


# ---- overgrown

# [side (4: the chapter room's back, 5 and 6: its sides), its foot along the wall, how wide, how high (over the top: it hangs over)]
const PLANTS := [
	[0, -6.35, 3.0, 8.0], [0, -2.75, 1.9, 4.6], [0, 6.0, 2.9, 5.0], [0, 2.75, 1.3, 2.6],
	[1, -6.2, 2.9, 6.6], [1, 0.1, 2.6, 7.9], [1, 6.1, 2.6, 4.2],
	[3, -6.4, 2.8, 7.8], [3, 2.8, 2.3, 4.4], [3, -0.4, 1.8, 3.2],
	[2, -6.2, 2.6, 6.4], [2, 6.3, 2.2, 4.0],
	[4, -2.7, 2.6, 5.6], [5, -7.7, 2.0, 4.0], [6, -8.2, 2.4, 4.3]]


# As the shader's in_ivy().
static func _in_ivy(p: Vector2, s: Vector2, id: float) -> float:
	var t := clampf(p.y / s.y, 0.0, 1.0)
	var w := s.x * 0.5 * lerpf(0.24, 1.0, smoothstep(0.0, 0.5, t)) * sqrt(maxf(1.0 - t * t * t, 0.0))
	var way := (_n(p.y * 0.6, id * 31.0) - 0.5) * s.x * 0.34 * smoothstep(0.0, 0.3, t)
	var m := w - absf(p.x - way)
	m += (_n(p.x * 1.7 + id * 40.0, p.y * 0.9) - 0.5) * s.x * 0.36
	m += (_n(p.x * 5.5 + id * 70.0, p.y * 1.4) - 0.55) * 0.75 * smoothstep(0.25, 1.0, t)
	return minf(m, (0.93 - t) * s.y * 0.9 + (_n(p.x * 4.0 + id * 9.0, 3.0) - 0.5) * 0.9) - smoothstep(0.32, 0.18, _n(p.x * 1.6 + id * 17.0, p.y * 1.6 + id * 17.0)) * 0.5


static func _cl_ivy(k: Heap) -> void:
	var frames := []
	for i in PLANTS.size():
		var e: Array = PLANTS[i]
		var s: int = e[0]
		var id := (i * 16.0 + 9.0) / 255.0
		var foot: Vector3
		var along: Vector3
		var out: Vector3
		if s < 4:
			foot = CL.pt(s, e[1], CL.O, 0.0)
			along = CL.ax(s)[0]
			out = CL.ax(s)[1]
		elif s == 4:
			foot = Vector3(e[1], 0.0, CL.CZ + CL.RZ1)
			along = Vector3.LEFT
			out = Vector3.FORWARD
		else:
			out = Vector3.RIGHT if s == 5 else Vector3.LEFT
			along = Vector3.FORWARD if s == 5 else Vector3.BACK
			foot = Vector3(out.x * CL.RX, 0.0, e[1])
		var size := Vector2(e[2], e[3])
		var wide := size.x * 0.82
		var top := CL.OW_TOP + 0.12 if s < 4 else (CL.RE - 0.35)
		for l in 3:
			var g := l * 0.5
			var off := 0.082 + 0.02 * l
			var col := Color(id, g, 0.0, 1.0)
			var u0 := -wide
			var u1 := wide
			if s < 4:      # (not round the corner)
				u0 = maxf(u0, -CL.O - 0.07 - float(e[1]))
				u1 = minf(u1, CL.O + 0.07 - float(e[1]))
			k.sheet(foot + along * u0 + out * off, along * (u1 - u0), Vector3.UP * minf(top + 0.012 * l, size.y), Vector2(u0, 0.0), size, col)
			if s < 4 and size.y > top + 0.5:      # over the coping and down behind it
				var deep := CL.O + off - CL.OI + 0.06 + 0.02
				k.sheet(foot + along * u0 + out * off + Vector3.UP * (top + 0.012 * l + 0.01), along * (u1 - u0), -out * deep, Vector2(u0, top), size, col)
		frames.append([foot, along, out, size, id, top, s, 0, e[1]])
	# leaves in handfuls standing off it, as many as there is room for
	var left := CARDS
	for q in 90:
		for i in PLANTS.size():
			if left <= 0:
				return
			var c: Array = frames[i]
			var size: Vector2 = c[3]
			if q > size.x * size.y * 4.6:
				continue
			var p := Vector2((_h(q * 3.0 + 1.0, i * 7.0) - 0.5) * size.x * 1.25, pow(_h(q * 5.0 + 2.0, i * 11.0 + 3.0), 0.85) * minf(size.y, float(c[5]) - 0.1))
			var m := _in_ivy(p, size, c[4])
			if m < 0.07 or p.y < 0.17 or (int(c[6]) < 4 and absf(float(c[8]) + p.x) > CL.O - 0.12):
				continue
			var a := (_h(q, i + 40.0) - 0.5) * 1.1
			var x := ((c[1] as Vector3) * cos(a) + (c[2] as Vector3) * sin(a) * 0.7).normalized()
			var y := (Vector3.UP - (c[2] as Vector3) * lerpf(0.1, 0.5, _h(q + 9.0, i))).normalized()
			var r := lerpf(0.095, 0.135, _h(q + 5.0, i + 2.0))
			var at: Vector3 = (c[0] as Vector3) + (c[1] as Vector3) * p.x + Vector3.UP * p.y + (c[2] as Vector3) * 0.1
			var first := k.v.size()
			k.sheet(at - x * r - y * r, x * r * 2.0, y * r * 2.0, Vector2.ZERO, Vector2.ONE, Color(_h(q, i + 77.0), 0.0, 0.0, 0.5))
			for j in 4:
				k.uv[first + j] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)][j]
			left -= 1


const CARDS := 470


# Moss: on every course of slates its own strip (so it lies on the slate, not over the steps), on the copings, at the walls' feet and under
# their tops, on the low walls.
static func _cl_moss(k: Heap) -> void:
	var sl := sqrt(1.0 + CL.PITCH * CL.PITCH)
	var tv := CL.RT * sl
	var lip := 0.035
	var row := 0.3
	var tilt := atan(lip / row)
	for s in 4:
		var along: Vector3 = CL.ax(s)[0]
		var out: Vector3 = CL.ax(s)[1]
		var nrm := (Vector3.UP - out * CL.PITCH) / sl
		var dir := (out + Vector3.UP * CL.PITCH) / sl
		var up := nrm * cos(tilt) + dir * sin(tilt)
		var alongs := dir * cos(tilt) - nrm * sin(tilt)
		var e := CL.pt(s, 0.0, CL.EAVE_D, CL._under(CL.EAVE_D)) + Vector3.UP * tv
		var total := (CL.OI + 0.02 - CL.EAVE_D) * sl
		var j := 0
		var sk := -0.03
		while sk < total - 0.05:
			var reach := minf(row, total - sk)
			var low := e + dir * sk + nrm * lip + up * 0.005
			var d0 := CL.EAVE_D + sk / sl
			var wide := maxf(d0 - 0.03, 0.1)
			_strip(k, low + along * wide, along * -2.0 * wide, alongs * (reach - 0.012), Vector2(-wide, sk), 0.42 if s in [0, 3] else 0.3, 0.26 if s in [0, 3] else 0.14, s * 0.21 + 0.1, reach / sl)
			sk += row if j > 0 else row + 0.03
			j += 1
	# the chapter room's slates
	var sr := sqrt(1.0 + CL.RP * CL.RP)
	var zf := CL.CZ - CL.OI - 0.33
	var zb := CL.CZ + CL.RZ1 + 0.39
	for sg: float in [-1.0, 1.0]:
		var dir := Vector3(-sg, CL.RP, 0.0) / sr
		var nrm := Vector3(sg * CL.RP, 1.0, 0.0) / sr
		var alongs := dir * cos(tilt) - nrm * sin(tilt)
		var up := nrm * cos(tilt) + dir * sin(tilt)
		var e := Vector3(sg * (CL.RX + CL.ROH), CL.RE - CL.ROH * CL.RP, 0.0) + nrm * 0.2
		var total := (CL.RX + CL.ROH) * sr
		var sk := -0.03
		var j := 0
		while sk < total - 0.25:
			var low := e + dir * sk + nrm * lip + up * 0.005
			var from := Vector3(low.x, low.y, zb if sg < 0.0 else zf)
			_strip(k, from, Vector3.BACK * (zf - zb) * (1.0 if sg < 0.0 else -1.0), alongs * (row - 0.012), Vector2(0.0, sk), 0.4 if sg < 0.0 else 0.3, 0.2, 0.7 + sg * 0.2)
			sk += row if j > 0 else row + 0.03
			j += 1
	# the wall tops
	for s in 4:
		var along: Vector3 = CL.ax(s)[0]
		var out: Vector3 = CL.ax(s)[1]
		var u1 := CL.O + 0.06 if s % 2 == 0 else CL.OI - 0.06
		for cu: Array in ([[-u1, u1]] if s != 2 else [[-u1, -2.32], [2.32, u1]]):
			_strip(k, CL.pt(s, cu[0], CL.O + 0.06, CL.OW_TOP + 0.126), along * (cu[1] - cu[0]), -out * 0.67, Vector2(cu[0], 0.0), 0.5, 0.36, 0.33 + s * 0.17)
		# the walls: from the foot up, and from under the coping down
		var f1 := CL.O - 0.02
		for fu: Array in {0: [[-f1, -1.3], [1.3, f1]], 2: [[-f1, -CL.RX - 0.08], [CL.RX + 0.08, f1]]}.get(s, [[-f1, f1]]):
			_strip(k, CL.pt(s, fu[0], CL.O + 0.076, 0.0), along * (fu[1] - fu[0]), Vector3.UP * 0.49, Vector2(fu[0], 0.0), 0.62, 0.3, 0.41 + s * 0.13)
			_strip(k, CL.pt(s, fu[0], CL.O + 0.007, 0.575), along * (fu[1] - fu[0]), Vector3.UP * 1.3, Vector2(fu[0], 0.6), 0.5, -0.3, 0.41 + s * 0.13)
		_strip(k, CL.pt(s, -f1, CL.O + 0.007, 5.2), along * f1 * 2.0, Vector3.UP * 0.89, Vector2(-f1, 5.2), -0.3, 0.42, 0.2 + s * 0.1)
		# the low walls' tops round the garth, and their feet
		for sg: float in [-1.0, 1.0]:
			var a := minf(sg * 4.32, sg * 0.66)
			var b2 := maxf(sg * 4.32, sg * 0.66)
			_strip(k, CL.pt(s, a, 4.99, CL.DC + 0.006), along * (b2 - a), -out * 0.58, Vector2(a, s * 2.0), 0.3, 0.52, 0.55 + s * 0.09)
			_strip(k, CL.pt(s, b2, 4.443, CL.GY), -along * (b2 - a), Vector3.UP * 0.6, Vector2(a, s * 3.0), 0.55, -0.1, 0.15 + s * 0.07)


# `much` at its lower edge, `much1` at its upper one; `lean`: its ends run inward on both sides by so much (the valleys).
static func _strip(k: Heap, a: Vector3, across: Vector3, up: Vector3, o: Vector2, much: float, much1: float, id: float, lean := 0.0, white := 0.0) -> void:
	var first := k.v.size()
	k.sheet(a, across, up, o, Vector2(much, 0.0), Color(id, 0.0, white, 0.0), -lean, lean)
	k.uv2[first + 2] = Vector2(much1, 0.0)
	k.uv2[first + 3] = Vector2(much1, 0.0)
