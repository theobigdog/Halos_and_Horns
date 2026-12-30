# Foam you can stretch to any length and width (Ground kinds "foam_falls" and "foam_suds": ground_block.gd's edgings), and
# the foam at the foot of a waterfall (waterfall.gd). Walked through, never stood on.
# Two looks: waterfall foam (white, fine, drifting) and soapsuds (glossy bubbles with a faint rainbow).
#
# Two meshes:
#   the solid part: a low lumpy mound whose fragment shader packs it with small bubbles, thinning at its rim to lace
#     and then to nothing; and on it a few hundred beads (a square each that the shader turns into a round bubble,
#     writing its true depth, so beads that touch meet along a wall as real bubbles do);
#   the big clear films (a square each, blended): a bright rim, a faint rainbow, almost nothing in the middle.
# Everything moves in the vertex shader from TIME (each bubble swells, pops and starts again on its own clock). Placed
# from a seed of look and size: the same on every machine. On Low it is the SAME mound and the same beads standing still
# (no true depth for the beads, one size of small bubble, no films): it hides as much as the moving one, to within a bubble.
extends RefCounted

const LOOKS := {
	# cell: the small bubbles' width (m); bead: least and most radius; skew: how rare big ones are;
	# beads, films: how many a square metre; lump: how uneven the top is; stray: how ragged the outline is
	"foam_falls": {"cell": 0.030, "bead": Vector2(0.007, 0.026), "skew": 3.4, "beads": 1000.0, "films": 10.0, "film": Vector2(0.02, 0.04),
			"tint": Color(0.95, 0.98, 1.0), "sheen": 0.10, "drift": 0.16, "period": 4.5, "lump": 0.45, "gloss": 0.35, "full": 1.7, "stray": 0.24},
	"foam_suds": {"cell": 0.034, "bead": Vector2(0.006, 0.042), "skew": 3.6, "beads": 3600.0, "films": 90.0, "film": Vector2(0.022, 0.06),
			"tint": Color(0.96, 0.975, 1.0), "sheen": 0.34, "drift": 0.0, "period": 11.0, "lump": 0.55, "gloss": 0.8, "full": 2.9, "stray": 0.12},
}
const MAX_BEADS := 6000
const MAX_FILMS := 500
const MAX_CELLS := 3200   # (squares in the mound's grid)
const LEAST := Vector3(0.3, 0.04, 0.3)
const BIGGEST := Vector3(24.0, 0.6, 12.0)   # its run, how high, how wide (it is solid to look at: deep foam would hide a prop whole)

static var _shaders := {}
static var _mats := {}    # "kind|part|low|colour" -> ShaderMaterial


# Its parts, as ground_block.gd's edgings give theirs: [mesh, material, shadow, where]. size: x its run, y how high it
# piles, z its width; `q` the graphics quality.
static func parts(kind: String, size: Vector3, color: Color, q: int, turn := Basis()) -> Array:
	var d: Dictionary = LOOKS[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%.2f|%.2f|%.2f" % [kind, size.x, size.y, size.z])
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi() % 100000
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves = 2
	var g := {"size": size, "noise": noise, "lump": float(d["lump"]), "stray": float(d["stray"])}
	var out := []
	var a := _new_arrays()
	_mound(a, g)
	_beads(a, g, rng, d, false)
	out.append(_part(a, kind, "solid", q, color, turn))
	if q > 0:
		var b := _new_arrays()
		_beads(b, g, rng, d, true)
		if not b["v"].is_empty():
			out.append(_part(b, kind, "film", q, color, turn))
	return out


static func _part(a: Dictionary, kind: String, part: String, q: int, color: Color, turn: Basis) -> Array:
	var mesh := ArrayMesh.new()
	_commit(mesh, a)
	return [mesh, material("%s|%s|%d|%s" % [kind, part, 0 if q <= 0 else 1, color.to_html(false)]),
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, Transform3D(turn, Vector3.ZERO)]


# The size foam may have, whatever was asked for.
static func fit(size: Vector3) -> Vector3:
	var x := clampf(size.x, LEAST.x, BIGGEST.x)
	var z := clampf(size.z, LEAST.z, BIGGEST.x)
	if minf(x, z) > BIGGEST.z:
		if x >= z:
			z = BIGGEST.z
		else:
			x = BIGGEST.z
	return Vector3(x, clampf(size.y, LEAST.y, BIGGEST.y), z)


# How thick the foam is at (x, z): [height, cover]. Cover runs from 0 at the ragged outline to 1 well inside.
static func _at(g: Dictionary, x: float, z: float) -> Vector2:
	var s: Vector3 = g["size"]
	var n: FastNoiseLite = g["noise"]
	var half := Vector2(s.x, s.z) * 0.5
	var r := minf(half.x, half.y)
	var short := r
	# how far inside a rounded rectangle, its outline pushed about by noise so it straggles
	var q := Vector2(maxf(absf(x) - (half.x - r), 0.0), maxf(absf(z) - (half.y - r), 0.0))
	var inside := r - q.length()
	inside -= short * (0.15 + float(g["stray"]) * n.get_noise_2d(x * 95.0, z * 95.0) + 0.16 * n.get_noise_2d(x * 260.0 + 90.0, z * 260.0))
	var k := clampf(inside / (short * 0.62), 0.0, 1.0)
	# heaps: rounded lumps about 0.5 m across, and smaller ones on them
	var b1 := 0.5 + 0.9 * n.get_noise_2d(x * 150.0 + 300.0, z * 150.0)
	var b2 := 0.5 + 0.9 * n.get_noise_2d(x * 420.0, z * 420.0 + 500.0)
	var lump: float = g["lump"]
	var h := s.y * sqrt(1.0 - (1.0 - k) * (1.0 - k)) * (1.0 - lump + lump * (0.72 * b1 + 0.28 * b2))
	return Vector2(maxf(h, 0.0) * smoothstep(0.0, 0.25, k) + 0.012, clampf(inside / minf(short * 0.5, 0.35), -0.2, 1.0))


# The same read off the mound's own grid (far quicker: a tab pulled in Creative builds it again at every step), and the
# way the pile faces there.
static func _spot(g: Dictionary, x: float, z: float) -> Vector2:
	var s: Vector3 = g["size"]
	var nx: int = g["nx"]
	var fx := clampf((x / s.x + 0.5) * nx, 0.0, nx - 0.001)
	var fz := clampf((z / s.z + 0.5) * int(g["nz"]), 0.0, int(g["nz"]) - 0.001)
	var i := int(fx)
	var at := int(fz) * (nx + 1) + i
	var hc: PackedVector2Array = g["grid"]
	return hc[at].lerp(hc[at + 1], fx - i).lerp(hc[at + nx + 1].lerp(hc[at + nx + 2], fx - i), fz - int(fz))


static func _facing(g: Dictionary, x: float, z: float) -> Vector3:
	var hc := _spot(g, x, z)
	var e := 0.04
	return Vector3(_spot(g, x - e, z).x - _spot(g, x + e, z).x, 2.0 * e, _spot(g, x, z - e).x - _spot(g, x, z + e).x).normalized() if hc.y > 0.0 else Vector3.UP


static func _new_arrays() -> Dictionary:
	return {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "uv2": PackedVector2Array(),
			"c": PackedColorArray(), "i": PackedInt32Array()}


static func _commit(mesh: ArrayMesh, a: Dictionary) -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = a["v"]
	arr[Mesh.ARRAY_NORMAL] = a["n"]
	arr[Mesh.ARRAY_TEX_UV] = a["uv"]
	arr[Mesh.ARRAY_TEX_UV2] = a["uv2"]
	arr[Mesh.ARRAY_COLOR] = a["c"]
	arr[Mesh.ARRAY_INDEX] = a["i"]
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)


# The mound: a grid. (UV is the place on the ground, in metres.)
static func _mound(a: Dictionary, g: Dictionary) -> void:
	var s: Vector3 = g["size"]
	var step := maxf(0.055, sqrt(s.x * s.z / MAX_CELLS))
	var nx := maxi(ceili(s.x / step), 6)
	var nz := maxi(ceili(s.z / step), 6)
	var idx := PackedInt32Array()
	idx.resize((nx + 1) * (nz + 1))
	var grid := PackedVector2Array()   # (height, cover)
	grid.resize(idx.size())
	for j in nz + 1:
		for i in nx + 1:
			grid[j * (nx + 1) + i] = _at(g, lerpf(-s.x * 0.5, s.x * 0.5, float(i) / nx), lerpf(-s.z * 0.5, s.z * 0.5, float(j) / nz))
	g["grid"] = grid
	g["nx"] = nx
	g["nz"] = nz
	for j in nz + 1:
		for i in nx + 1:
			var x := lerpf(-s.x * 0.5, s.x * 0.5, float(i) / nx)
			var z := lerpf(-s.z * 0.5, s.z * 0.5, float(j) / nz)
			var at := j * (nx + 1) + i
			var hc := grid[at]
			var n := _facing(g, x, z)
			idx[at] = a["v"].size()
			a["v"].append(Vector3(x, hc.x, z))
			a["n"].append(n)
			a["uv"].append(Vector2(x, z))
			a["uv2"].append(Vector2(-1.0, 0.0))
			a["c"].append(Color(clampf(hc.y, 0.0, 1.0), clampf(hc.x / s.y, 0.0, 1.0), clampf(s.y, 0.0, 1.0), 1))
	for j in nz:
		for i in nx:
			var q := [j * (nx + 1) + i, j * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i]
			if maxf(maxf(grid[q[0]].y, grid[q[1]].y), maxf(grid[q[2]].y, grid[q[3]].y)) <= 0.0:
				continue   # (nothing of the foam in this square)
			for k in [0, 1, 2, 0, 2, 3]:
				a["i"].append(idx[q[k]])


# Bubbles, thrown one at a time where there is room (big ones first, small ones into the gaps).
static func _beads(a: Dictionary, g: Dictionary, rng: RandomNumberGenerator, d: Dictionary, films: bool) -> void:
	var s: Vector3 = g["size"]
	var want := mini(int(s.x * s.z * float(d["films" if films else "beads"])), MAX_FILMS if films else MAX_BEADS)
	var span: Vector2 = d["film" if films else "bead"]
	var big := minf(1.0, (s.y / 0.3) * 0.4 + 0.6)
	var rs := []
	for i in want:
		rs.append(lerpf(span.x, span.y, pow(rng.randf(), float(d["skew"]) if not films else 1.6)) * big)
	rs.sort()
	rs.reverse()
	var cell := span.y * 2.0
	var grid := {}
	for r: float in rs:
		for go in 5:
			var x := rng.randf_range(-0.5, 0.5) * s.x
			var z := rng.randf_range(-0.5, 0.5) * s.z
			var hc := _spot(g, x, z)
			# the bigger the bubble the further from the thin rim (and films sit on the heaps)
			if hc.y < (0.5 if films else 0.25) * rng.randf() + 0.05 + r * 4.0:
				continue
			var key := Vector2i(floori(x / cell), floori(z / cell))
			var clear := true
			for ox in range(-1, 2):
				for oz in range(-1, 2):
					for o: Vector3 in grid.get(key + Vector2i(ox, oz), []):
						if Vector2(o.x - x, o.y - z).length() < (o.z + r) * 0.8:   # (a little into each other: they share a wall)
							clear = false
			if not clear:
				continue
			if not grid.has(key):
				grid[key] = []
			grid[key].append(Vector3(x, z, r))
			var n := _facing(g, x, z)
			var c := Vector3(x, hc.x, z) + n * r * (0.45 if films else rng.randf_range(0.0, 0.45))
			var at: int = a["v"].size()
			var seed := rng.randf()
			for k in 4:
				a["v"].append(c)
				a["n"].append(n)
				a["uv"].append([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)][k])
				a["uv2"].append(Vector2(r, seed))
				a["c"].append(Color(clampf(hc.y, 0.0, 1.0), clampf(hc.x / s.y, 0.0, 1.0), clampf(s.y, 0.0, 1.0), 1))
			for k in [0, 2, 1, 0, 3, 2]:
				a["i"].append(at + k)
			break


static func material(key: String) -> ShaderMaterial:
	if _mats.has(key):
		return _mats[key]
	var w := key.split("|")   # (kind, part, 0 on Low, colour)
	var d: Dictionary = LOOKS[w[0]]
	var low := w[2] == "0"
	var sk := w[1] + ("_low" if low else "")
	if not _shaders.has(sk):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(SOLID if w[1] == "solid" else FILM)
		if low:
			sh.code = sh.code.replace("shader_type spatial;", "shader_type spatial;\n#define LOW")
		_shaders[sk] = sh
	var m := ShaderMaterial.new()
	m.shader = _shaders[sk]
	var t: Color = d["tint"] * Color(w[3])
	m.set_shader_parameter("tint", Vector3(t.r, t.g, t.b))
	m.set_shader_parameter("moving", 0.0 if low else 1.0)
	for k in ["sheen", "drift", "period", "gloss", "cell", "full"]:
		m.set_shader_parameter(k, float(d[k]))
	if w[1] == "film":
		m.render_priority = 4 if w[0] == "foam_falls" else 0   # (over the waterfall pool's own see-through water)
	_mats[key] = m
	return m


const _SHARED := """
uniform vec3 tint;
uniform float moving = 1.0;
uniform float sheen = 0.2;
uniform float drift = 0.0;
uniform float period = 8.0;
uniform float gloss = 0.5;
uniform float cell = 0.04;
uniform float full = 1.7;       // how soon in from the rim the lace closes up
varying flat vec4 ball;      // a bubble's middle (seen from the camera) and radius; radius 0 on the mound
varying flat vec2 own;       // its own number, and how much of its life is left before it pops (1..0)
varying vec2 spot;
varying vec3 place;
varying vec3 lay;           // which way the pile faces here, in its own turn
varying vec2 cover;          // how thick the foam is here, how high up the pile

// the whole pile heaves a little, slowly (the same for the mound and what sits on it)
// (metres up; `tall`: how high the foam is there, for on a slope VERTEX.y holds the lie of the land as well)
float heave(vec3 p, float tall) {
	return tall * moving * 0.025 * (sin(TIME * 0.9 + p.x * 3.1) + sin(TIME * 0.7 - p.z * 4.3 + p.x));
}
// the colours of a thin film: light bounced off its two faces, some wavelengths cancelling (thick in 0.1 microns)
vec3 rainbow(float thick) {
	return 0.5 + 0.5 * cos(thick * vec3(2.75, 3.25, 4.0));
}
"""

const _BUBBLE_VERTEX := """
	// a bubble: swells from nothing, sits, and pops (a last quick swell), each on its own clock
	float r = UV2.x * length(MODEL_MATRIX[0].xyz);   // (a waterfall can be made bigger or smaller)
	float clock = TIME / (period * (0.6 + 0.8 * fract(UV2.y * 7.31))) + UV2.y;
	float life = moving > 0.5 ? fract(clock) : 0.5;
	float grown = 1.0 - pow(1.0 - min(life / 0.6, 1.0), 3.0);
	r *= grown * (0.92 + 0.08 * life) * (1.0 + 0.16 * smoothstep(0.975, 1.0, life));
	vec3 slide = NORMAL * 0.0 + vec3(NORMAL.x * 0.6, 0.0, 1.0 + NORMAL.z * 0.6) * drift * (life - 0.5) * moving * COLOR.r;
	vec3 centre = VERTEX + vec3(0.0, heave(VERTEX, COLOR.g * COLOR.b), 0.0) + slide;
	centre.y -= max(slide.z, 0.0) * 0.25;
	vec3 vc = (MODELVIEW_MATRIX * vec4(centre, 1.0)).xyz;
	// never under a pixel or so across: far beads would twinkle
	ball = vec4(vc, r);
	own = vec2(UV2.y, 1.0 - life);
	spot = UV * 1.05;
	VERTEX = vc + vec3(spot * r, 0.0);
	place = centre;
	lay = NORMAL;
"""

const SOLID := """
shader_type spatial;
render_mode cull_disabled, skip_vertex_transform;
""" + _SHARED + """
varying vec3 ax;
varying vec3 ay;
varying vec3 az;

vec2 hash2(vec2 p) {
	uvec2 q = uvec2(ivec2(p) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	h ^= h >> 13u;
	return vec2(float(h & 0xffffu), float(h >> 16u)) / 65535.0;
}
// packed bubbles: xy from the nearest one's middle, z how far from the wall it shares, w its own number
vec4 pack(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	float d1 = 9.0;
	float d2 = 9.0;
	vec2 to = vec2(0.0);
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 h = hash2(i + o);
			vec2 v = o + 0.12 + 0.76 * h - f;
			float d = length(v) - 0.28 * h.x;     // (bubbles of different sizes)
			if (d < d1) { d2 = d1; d1 = d; to = -v; id = h.y; } else if (d < d2) { d2 = d; }
		}
	}
	return vec4(to, d2 - d1, id);
}

void vertex() {
	cover = COLOR.rg;
	ax = normalize((MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	ay = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	az = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	if (UV2.x < 0.0) {
		ball = vec4(0.0);
		own = vec2(0.0);
		spot = UV;
		place = VERTEX;
		lay = NORMAL;
		VERTEX.y += heave(VERTEX, COLOR.g * COLOR.b);
		VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	} else {
		""" + _BUBBLE_VERTEX + """
		NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	}
}

// The foam's face at a spot: small bubbles of two sizes packed side by side, read on whichever side of the pile faces
// you so they stay round on its slopes. xyz the lean of the bubble's skin, w its shade; `film` its rainbow number.
vec4 froth(vec3 p, float near, out float film, out vec4 big, out vec2 q) {
	vec3 f = abs(normalize(lay));
	bool top = f.y > 0.6;
	bool side = !top && f.x > f.z + 0.002;
	p.z -= drift * 0.35 * TIME * moving;
	q = (top ? p.xz : (side ? p.zy : p.xy)) / cell;
	film = 3.0;
	big = vec4(0.0, 0.0, 1.0, 0.5);
	if (near <= 0.0) { return vec4(0.0, 0.0, 0.0, 0.93); }   // (too far off to see one bubble from the next)
	big = pack(q);
#ifdef LOW
	vec4 sm = vec4(0.0, 0.0, 1.0, 0.5);
#else
	vec4 sm = pack(q * 2.3 + 17.0);
#endif
	// a small bubble is only drawn in the big ones' gaps and through the thin ones
	float wall = smoothstep(0.0, 0.16, big.z);
	float wall2 = smoothstep(0.0, 0.2, sm.z);
	vec2 l = big.xy * 1.5 + sm.xy * 0.5;
	float r1 = length(big.xy);
	// each a little clear dome: darker on one side, its skin bright at the edge, a glint of sky, and smaller ones seen in it
	float shade = 0.79 + 0.15 * wall + 0.05 * wall2;
	shade += 0.16 * smoothstep(0.2, 0.5, r1) * wall - 0.13 * (0.4 + 0.6 * big.w) * (1.0 - smoothstep(0.05, 0.42, r1));
	shade += 0.22 * (1.0 - smoothstep(0.05, 0.13, length(big.xy - vec2(-0.16, -0.17)))) * wall;
	film = 3.0 + big.w * 5.0 + big.x * 3.0;
	return vec4(top ? vec3(l.x, 0.0, l.y) : (side ? vec3(0.0, l.y, l.x) : vec3(l.x, l.y, 0.0)), shade) * vec4(vec3(near), 1.0);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 col = tint;
	float deep = FRAGCOORD.z;
	float rr = dot(spot, spot);
	bool bead = ball.w > 0.0;
	vec3 b = vec3(spot, sqrt(max(1.0 - rr, 0.0)));
	float wide = fwidth(place.x) + fwidth(place.y) + fwidth(place.z);
	if (bead) { wide = 1.5 * fwidth(spot.x) * ball.w; }
	float near = 1.0 - smoothstep(0.25, 0.75, wide / cell);
	vec3 look = place;
	if (bead) {
		if (rr > 1.0) { discard; }
		// looking through a clear bubble: the froth behind it, bent (small and drawn in toward its edge)
		vec3 off = vec3(dot(b, ax), dot(b, ay), dot(b, az)) * ball.w;
		look = place + off * (1.3 + 2.2 * rr * rr) - vec3(own.x * 3.0, 0.0, own.x * 1.7);
	}
	float film;
	vec4 c;
	vec2 q;
#ifdef LOW
	vec4 fr = vec4(0.0, 0.0, 0.0, 0.95);
	if (!bead) { fr = froth(look, near, film, c, q); }
#else
	vec4 fr = froth(look, near, film, c, q);
#endif
	float shade = mix(0.93, fr.w, near);
	if (bead) {
		vec3 at = ball.xyz + b * ball.w;
		vec4 clip = PROJECTION_MATRIX * vec4(at, 1.0);
		deep = clip.z / clip.w;
		float rim = 1.0 - b.z;
		float dots = 1.0 - smoothstep(0.12, 0.45, fwidth(spot.x));     // (its own markings go before they are too small to draw)
		// clear in the middle (a little darker than the froth), a darker ring, then the bright edge of its skin
		float ring = 0.93 - 0.10 * smoothstep(0.2, 0.6, rim) + 0.32 * smoothstep(0.66, 0.92, rim);
		// and the light that went in gathers on the far side: a soft crescent low down
		ring += 0.16 * smoothstep(0.45, 0.95, -dot(b, up)) * (1.0 - smoothstep(0.75, 0.95, rim));
		shade = mix(1.0, shade, 0.75) * mix(0.96, ring, dots) * mix(0.88, 1.0, smoothstep(-0.8, 0.2, dot(b, n)));
		vec3 rb = rainbow(3.0 + own.x * 4.0 + b.y * 1.6 + sin(b.x * 3.0 + own.x * 40.0));
		col = mix(col, col * (0.55 + 0.9 * rb), sheen * smoothstep(0.2, 0.8, rim) * dots);
		n = normalize(mix(n, b, 0.35 + 0.4 * dots) + (ax * fr.x + ay * fr.y + az * fr.z) * 0.25);
	} else {
		// thinning to nothing at the rim: the bubbles' middles open first and leave lace, then the lace breaks up
		vec4 rag = vec4(0.0);
		if (cover.x * full < 1.3) { rag = pack(q * cell / 0.13 + 5.0); }   // (only near the rim is anything torn)
		float thick = cover.x * full - 0.30 * rag.w - 0.16 * (1.0 - smoothstep(0.0, 0.5, rag.z));
		float hole = thick - 0.40 * smoothstep(0.03, 0.4, c.z) - 0.1 * c.w;
		if (mix(thick - 0.2, hole, near) < 0.0) { discard; }
		n = normalize(n + ax * fr.x + ay * fr.y + az * fr.z);
		vec3 rb = rainbow(film);
		col = mix(col, col * (0.6 + 0.8 * rb), sheen * 0.4 * near);
	}
	// lower down and between the heaps less light gets in
	shade *= mix(0.80, 1.03, smoothstep(0.05, 0.75, cover.y));
#ifndef LOW
	DEPTH = deep;
#endif
	NORMAL = n;
	ALBEDO = pow(max(col * min(shade, 1.04), vec3(0.0)), vec3(2.2)) * 0.88;
	ROUGHNESS = mix(0.42, 0.14, gloss);
	SPECULAR = mix(0.3, 0.6, gloss);
}

// Light soaks into foam and comes out all round: its shaded side is never dark.
void light() {
	float w = clamp(dot(NORMAL, LIGHT) * 0.5 + 0.5, 0.0, 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * mix(0.25, 1.0, ATTENUATION) * (0.25 + 0.75 * w) * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION) / PI * 1.15;
	float s = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), mix(60.0, 260.0, gloss));
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * s * mix(0.25, 1.1, gloss) * SPECULAR_AMOUNT;
}
"""

const FILM := """
shader_type spatial;
render_mode cull_disabled, skip_vertex_transform, blend_premul_alpha, depth_draw_never, fog_disabled, shadows_disabled;
""" + _SHARED + """
void vertex() {
	cover = COLOR.rg;
	""" + _BUBBLE_VERTEX + """
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	float rr = dot(spot, spot);
	if (rr > 1.0) { discard; }
	vec3 b = vec3(spot, sqrt(1.0 - rr));
	float rim = 1.0 - b.z;
	float soft = 1.0 - smoothstep(0.94, 1.0, sqrt(rr));
	// the skin drains downward: thin at the top, thicker below, in slow swirls
	float swirl = sin(b.x * 4.0 + own.x * 30.0 + TIME * 0.5 * moving + 2.0 * sin(b.y * 3.0 + own.x * 11.0));
	float thick = 3.4 + own.x * 2.0 - b.y * 2.4 + swirl * 0.7 + rim * 2.0;
	vec3 film = rainbow(thick);
	// a second, upside-down picture of the sky on the inside of its far wall
	float back = smoothstep(0.93, 0.98, dot(normalize(vec3(-b.xy, b.z)), normalize(vec3(-0.45, 0.62, 0.62))));
	float front = smoothstep(0.955, 0.985, dot(b, normalize(vec3(-0.45, 0.62, 0.62))));
	float a = (0.05 + 0.62 * pow(max(rim, 0.0), 1.7)) * soft;
	vec3 c = mix(tint, film * 1.25, clamp(sheen * 1.6, 0.0, 0.75) * (0.35 + 0.65 * smoothstep(0.05, 0.6, rim)));
	float shine = (front * 0.75 + back * 0.28) * gloss * soft;
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2)) * a + vec3(shine);
	ALPHA = clamp(a * 0.7 + shine * 0.6, 0.0, 1.0);
	NORMAL = b;
	ROUGHNESS = 0.06;
	SPECULAR = 0.5 * soft;
}
"""
