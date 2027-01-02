# The two pieces of the sky maps (Jan 1 2027): what they look like and what is solid. Who stands on them and whom they throw: cloud_step.gd.
#   cloud_step   a small cloud pressed flat on top, a halo of twisted gold set into its edge, its belly breathing slowly. The halo says whose it is: angels'.
#                Told at a glance from the clouds one walks through (no edge) and from the solid cumulus_* ones (tall heaps, no gold).
#                Its only body is on CloudStep.LAYER: nothing but an angel feels it. What is solid never breathes.
#   ember_vent   an iron grate with two horns over live coals in a ring of basalt: demons'. It can't be resized: cloud_step.gd on_vent goes by its size.
# Nothing here answers to anybody: the breath, the coals and the sparks run from the clock, so a vent never shows who or what is standing on it.
# The same on every graphics setting. Origins: the bottom middle. No particles, no global random numbers, no instance uniforms.
extends RefCounted

const CloudStep = preload("res://scripts/cloud_step.gd")
const Stairs = preload("res://scripts/stair_pieces.gd")   # (the map Stairway Under Repair's own pieces: kinds "sr_...")
const Cumulus = preload("res://scripts/cumulus.gd")
const CloudBank = preload("res://scripts/cloud_bank.gd")

const KINDS := {"cloud_step": "Cloud step (only angels can stand on it)", "ember_vent": "Ember vent (throws demons up)",
	"sr_landing": "Stairway landing (marble)", "sr_ramp": "Scaffold ramp", "sr_flight": "Broken marble flight", "sr_scaffold": "Scaffold tower", "sr_sign": "Site sign"}
const SIZES := {"cloud_step": Vector3(3.0, 0.8, 2.4), "ember_vent": Vector3(2.2, 0.6, 2.0)}   # x, y, z in metres
const LOOKS := {"cloud_step": ["Morning white", "Rose"], "ember_vent": []}
# (a line of help in Creative's palette)
const HELP := {"cloud_step": "Angels stand on it. Demons, disguises and loose props fall through. Any size.",
	"ember_vent": "Throws a demon about 13 m up, if they show their horns. Disguises, props and angels stay where they are. Leave the air over it free."}
const TOP := 0.8             # m: how high the flat of a cloud lies
const SINK := 0.34           # m: what one could stand on goes down this far (the rest of its belly is only looks)
const GRATE := 0.12          # m: how high a vent's grate lies
const ROUND := 0.95          # m: a vent's ring at the ground
const BREATH := 6.0          # s (a whole number of them in the hour after which TIME starts again)

static var _cache := {}      # kind and look: [[bucket, mesh], ...] (map_cache.gd keeps it)
static var _mats := {}
static var _guard := Mutex.new()   # (main.gd makes pieces on a worker too)


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func scalable(kind: String) -> bool:
	return kind == "cloud_step"   # (a landing, a ramp and a flight are walked and jumped as they are)


static func size(kind: String) -> Vector3:
	return SIZES[kind] if SIZES.has(kind) else Stairs.SIZES[kind]


static func looks(kind: String) -> Array:
	return LOOKS.get(kind, Stairs.LOOKS.get(kind, []))


static func cats(kind: String) -> Array:
	if Stairs.has(kind):
		return ["Heavenly garden"]
	return ["Ground", "Heavenly garden"] if kind == "cloud_step" else ["Ground", "Hell garden"]


# (fx_warmup.gd draws each once behind the menus)
static func materials() -> Array:
	return ["cloud0", "cloud1", "halo", "basalt", "iron", "coals", "sparks"].map(func(b: String) -> Material: return material(b)) + Stairs.materials()


static func help(kind: String) -> String:
	return HELP.get(kind, Stairs.HELP.get(kind, ""))


static func make(kind: String, look := 0) -> Node3D:
	if Stairs.has(kind):
		return Stairs.make(kind, look)
	look = clampi(look, 0, maxi(looks(kind).size() - 1, 0))
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	for e: Array in _meshes(kind, look):
		var mi := MeshInstance3D.new()
		mi.name = str(e[0]).to_pascal_case()
		mi.mesh = e[1]
		mi.set_meta("no_collide", true)
		mi.set_meta("no_grime", true)
		mi.set_meta("keep_far", true)
		if e[0] == "shade":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		else:
			mi.material_override = material(e[0])
			if e[0] in ["cloud0", "cloud1", "coals", "sparks"]:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # (a cloud's plain shape a hand inside it does, as cumulus.gd's)
		if e[0] == "sparks":
			mi.custom_aabb = AABB(Vector3(-0.9, 0.0, -0.9), Vector3(1.8, 2.4, 1.8))
		root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = CloudStep.LAYER if kind == "cloud_step" else 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = _solid(kind, look)
	body.add_child(cs)
	root.add_child(body)
	return root


static func _solid(kind: String, look: int) -> ConvexPolygonShape3D:
	var hull := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for i in 20:
		var a := TAU * i / 20.0
		if kind == "cloud_step":
			var r := _rim(a, look)
			pts.append(Vector3(r.x, TOP, r.y))
			pts.append(Vector3(r.x * 0.86, TOP - SINK, r.y * 0.86))
		else:
			pts.append(Vector3(cos(a) * ROUND, 0.0, sin(a) * ROUND))
			pts.append(Vector3(cos(a) * (ROUND - 0.06), GRATE, sin(a) * (ROUND - 0.06)))
	hull.points = pts
	return hull


# ---------- shapes ----------

static func _h(a: float, b := 0.0) -> float:
	return fposmod(sin(a * 127.1 + b * 311.7) * 43758.5453, 1.0)


# The line of a cloud's flat top: an oval that never curves inward, so the hull of its solid is that very line.
static func _rim(a: float, look: int) -> Vector2:
	var k := 1.0 + 0.025 * sin(a * 2.0 + 0.7 + look) + 0.018 * sin(a * 3.0 + 2.1 * look)
	return Vector2(cos(a) * 1.4, sin(a) * 1.1) * k


static func _meshes(kind: String, look: int) -> Array:
	var key := "%s#%d" % [kind, look]
	_guard.lock()
	if not _cache.has(key):
		_cache[key] = [["cloud%d" % look, _cloud(look)], ["halo", _halo(look)], ["shade", _shade(look)]] if kind == "cloud_step" \
				else [["basalt", _basalt()], ["iron", _iron()], ["coals", _coals()], ["sparks", _sparks()]]
	var out: Array = _cache[key]
	_guard.unlock()
	return out


static func _mesh(a: Dictionary) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array(a["v"])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array(a["n"])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(a["i"])
	if a.has("c"):
		arrays[Mesh.ARRAY_COLOR] = PackedColorArray(a["c"])
	if a.has("uv"):
		arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array(a["uv"])
	if a.has("uv2"):
		arrays[Mesh.ARRAY_TEX_UV2] = PackedVector2Array(a["uv2"])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


# Rows of `n` points each, one under the other, closed round: their triangles, seen from outside (rows going down).
static func _skin(idx: Array, first: int, rows: int, n: int) -> void:
	for r in rows - 1:
		for s in n:
			var a := first + r * n + s
			var b := first + r * n + (s + 1) % n
			idx.append_array([a, a + n, b, b, a + n, b + n])


# A direction laid flat on a square, as cumulus.gd's shader unfolds it again.
static func _octa(d: Vector3) -> Vector2:
	d /= absf(d.x) + absf(d.y) + absf(d.z)
	var f := Vector2(d.x, d.z)
	if d.y < 0.0:
		f = Vector2((1.0 - absf(d.z)) * (1.0 if d.x >= 0.0 else -1.0), (1.0 - absf(d.x)) * (1.0 if d.z >= 0.0 else -1.0))
	return f * 0.5 + Vector2(0.5, 0.5)


const ROUND_ABOUT := 84
const DOWN := 24

# Its heaps: round billows pushed out of a bowl. [where on the bowl, how wide]
static func _billows(look: int) -> Array:
	var out := []
	for ring: Array in [[0.20, 10, 0.46], [0.52, 8, 0.52], [0.84, 4, 0.56]]:   # how far down, how many, how wide
		for i: int in ring[1]:
			var a: float = TAU * (i + 0.5 * _h(i, ring[0] + look)) / ring[1] + ring[0] * 2.0 + look
			out.append([_bowl(a, float(ring[0]) + 0.10 * (_h(i + 9.0, ring[0] + look) - 0.5), look), float(ring[2]) * (0.80 + 0.45 * _h(i + 3.0, ring[0] + look))])
	return out


static func _bowl(a: float, t: float, look: int) -> Vector3:
	var r := _rim(a, look)
	var out := 1.02 * sqrt(maxf(1.0 - pow(t, 2.3), 0.0))
	return Vector3(r.x * out, TOP - 0.05 - 0.58 * t, r.y * out)


static func _heaped(a: float, t: float, look: int, heaps: Array) -> Array:   # [where, how high on a heap it is: 0 in a fold]
	var p := _bowl(a, t, look)
	var up := 0.0
	for h: Array in heaps:
		var k := 1.0 - (p - (h[0] as Vector3)).length_squared() / (float(h[1]) * float(h[1]))
		if k > 0.0:
			var s := sqrt(k) * float(h[1]) * 0.95
			up = maxf(up, s) + 0.02 * exp(-absf(up - s) * 40.0)
	var away := Vector3(p.x / 1.96, (p.y - TOP + 0.1) * 0.9, p.z / 1.21).normalized()
	var full := smoothstep(0.0, 0.16, t)   # (the edge itself stays where the halo lies)
	return [p + away * (up - 0.17) * full, clampf(up / 0.36, 0.0, 1.0)]


static func _cloud(look: int) -> ArrayMesh:
	var m := {"v": [], "n": [], "c": [], "uv": [], "uv2": [], "i": []}
	# the flat of it
	var rings := 7
	m["v"].append(Vector3(0, TOP, 0))
	for r in range(1, rings + 1):
		for s in ROUND_ABOUT:
			var p := _rim(TAU * s / ROUND_ABOUT, look) * (float(r) / rings)
			m["v"].append(Vector3(p.x, TOP, p.y))
	for v in m["v"]:
		m["n"].append(Vector3.UP)
		m["c"].append(Color(1.0, 0.0, 0.25, 0.02))
		m["uv"].append(_octa(Vector3.UP))
		m["uv2"].append(Vector2.ZERO)
	for s in ROUND_ABOUT:
		m["i"].append_array([0, 1 + s, 1 + (s + 1) % ROUND_ABOUT])
	for r in rings - 1:
		for s in ROUND_ABOUT:
			var a := 1 + r * ROUND_ABOUT + s
			var b := 1 + r * ROUND_ABOUT + (s + 1) % ROUND_ABOUT
			m["i"].append_array([a, a + ROUND_ABOUT, b, b, a + ROUND_ABOUT, b + ROUND_ABOUT])
	# its belly
	var heaps := _billows(look)
	var first: int = m["v"].size()
	for r in DOWN:
		var t := float(r) / (DOWN - 1)
		for s in ROUND_ABOUT:
			var a := TAU * s / ROUND_ABOUT
			var t2 := minf(t, 0.985)
			var here: Array = _heaped(a, t2, look, heaps)
			var side: Vector3 = (_heaped(a + 0.02, t2, look, heaps)[0] as Vector3) - (_heaped(a - 0.02, t2, look, heaps)[0] as Vector3)
			var down: Vector3 = (_heaped(a, minf(t2 + 0.012, 0.997), look, heaps)[0] as Vector3) - (_heaped(a, maxf(t2 - 0.012, 0.0), look, heaps)[0] as Vector3)
			var n := side.cross(down).normalized()
			if n.dot(Vector3(here[0].x, (here[0].y - TOP) * 1.5, here[0].z)) < 0.0:
				n = -n
			if r == DOWN - 1:
				here[0] = Vector3(0, (here[0] as Vector3).y, 0)   # (closed below)
				n = Vector3.DOWN
			var high: float = here[1]
			m["v"].append(here[0])
			m["n"].append(n)
			m["c"].append(Color(clampf(0.66 + 0.34 * n.y, 0.16, 1.0) * lerpf(0.5, 1.0, high), (1.0 - high) * 0.85, 0.3, 0.45))
			m["uv"].append(_octa((n + Vector3.UP * 0.9).normalized()))
			m["uv2"].append(Vector2(0.0, smoothstep(0.05, 0.45, t)))   # (x, how far its outline frays: none, one looked into it through the gaps)
	_skin(m["i"], first, DOWN, ROUND_ABOUT)
	return _mesh(m)


# (what throws its shadow)
static func _shade(look: int) -> ArrayMesh:
	var m := {"v": [], "n": [], "i": []}
	for r: Array in [[0.0, TOP - 0.1], [0.93, TOP - 0.1], [0.86, TOP - 0.34], [0.0, TOP - 0.5]]:
		for s in 20:
			var p := _rim(TAU * s / 20.0, look) * float(r[0])
			m["v"].append(Vector3(p.x, r[1], p.y))
			m["n"].append(Vector3.UP)
	_skin(m["i"], 0, 4, 20)
	return _mesh(m)


# Two strands of gold twisted round each other, set into the edge: half of it stands over the flat.
static func _halo(look: int) -> ArrayMesh:
	var m := {"v": [], "n": [], "c": [], "i": []}
	var along := 216
	var round := 10
	for i in along:
		var a := TAU * i / along
		var at := _rim(a, look) * 0.985
		var on := _rim(a + 0.01, look) * 0.985 - at
		var out := Vector3(on.y, 0, -on.x).normalized()
		for k in round:
			var b := TAU * k / round
			var n := out * cos(b) + Vector3.UP * sin(b)
			var lobe := absf(cos(b - a * 20.0))      # (two strands)
			m["v"].append(Vector3(at.x, TOP - 0.006, at.y) + n * (0.056 + 0.028 * lobe))
			m["n"].append(n)
			m["c"].append(Color(lobe, 0, 0))
	for i in along:
		for k in round:
			var a := i * round + k
			var b := i * round + (k + 1) % round
			var c := ((i + 1) % along) * round + k
			var d := ((i + 1) % along) * round + (k + 1) % round
			m["i"].append_array([a, c, b, b, c, d])
	return _mesh(m)


# Turned round the middle: rows of (how far out, how high), from the outside in.
static func _ring_of(m: Dictionary, line: Array, n: int, rough: float, col: Color) -> void:
	for l in line.size() - 1:
		var a: Vector2 = line[l]
		var b: Vector2 = line[l + 1]
		var d := (b - a).normalized()
		for s in n:
			var first: int = m["v"].size()
			for e: Array in [[a, s], [a, s + 1], [b, s], [b, s + 1]]:
				var t := TAU * float(e[1]) / n
				var wob := 1.0 + rough * (_h(float(int(e[1]) % n), (e[0] as Vector2).x) - 0.5)
				m["v"].append(Vector3(cos(t) * e[0].x * wob, e[0].y, sin(t) * e[0].x * wob))
			var tm := TAU * (s + 0.5) / n
			var face := Vector3(-d.y * -cos(tm), 0, -d.y * -sin(tm)) + Vector3.UP * -d.x
			for q in 4:
				m["n"].append(face.normalized())
				m["c"].append(col.darkened(0.35 * _h(s, l + 0.5)))
			m["i"].append_array([first, first + 1, first + 2, first + 1, first + 3, first + 2])


static func _basalt() -> ArrayMesh:
	var m := {"v": [], "n": [], "c": [], "i": []}
	_ring_of(m, [Vector2(ROUND + 0.04, 0.0), Vector2(ROUND, 0.07), Vector2(ROUND - 0.07, GRATE - 0.004), Vector2(0.76, GRATE - 0.004), Vector2(0.72, 0.02)], 17, 0.045, Color(0.30, 0.27, 0.28))
	return _mesh(m)


static func _box(m: Dictionary, c: Vector3, s: Vector3, col: Color) -> void:
	for f: Array in [[Vector3.UP, Vector3.RIGHT], [Vector3.DOWN, Vector3.LEFT], [Vector3.RIGHT, Vector3.BACK], [Vector3.LEFT, Vector3.FORWARD], [Vector3.BACK, Vector3.UP], [Vector3.FORWARD, Vector3.DOWN]]:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var w := n.cross(u)
		var first: int = m["v"].size()
		for q: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			m["v"].append(c + (n + u * q[0] + w * q[1]) * s * 0.5)
			m["n"].append(n)
			m["c"].append(col)
		m["i"].append_array([first, first + 2, first + 1, first, first + 3, first + 2])


# The grate (bars, a ring round them) and its two horns.
static func _iron() -> ArrayMesh:
	var m := {"v": [], "n": [], "c": [], "i": []}
	var iron := Color(0.24, 0.23, 0.25)
	for i in range(-3, 4):
		var x := i * 0.21
		var half := sqrt(maxf(0.77 * 0.77 - x * x, 0.0))
		_box(m, Vector3(x, GRATE - 0.015, 0), Vector3(0.045, 0.03, half * 2.0), iron)
	for z: float in [-0.36, 0.36]:
		_box(m, Vector3(0, GRATE - 0.045, z), Vector3(sqrt(0.77 * 0.77 - z * z) * 2.0, 0.03, 0.06), iron.darkened(0.25))
	_ring_of(m, [Vector2(0.83, GRATE - 0.01), Vector2(0.82, GRATE + 0.012), Vector2(0.745, GRATE + 0.012), Vector2(0.735, GRATE - 0.05)], 40, 0.0, iron.lightened(0.06))
	for side: float in [-1.0, 1.0]:
		var rows := 15
		var first: int = m["v"].size()
		for r in rows:
			var t := float(r) / (rows - 1)
			var bend := t * 1.75                       # out, then up and in
			var at := Vector3(side * (0.86 + 0.20 * sin(bend)), 0.06 + 0.54 * t, 0.0)
			var thick := 0.10 * pow(1.0 - t, 0.75) + 0.005
			var ribs := 1.0 + 0.07 * sin(t * 42.0) * (1.0 - t)
			for s in 10:
				var b := TAU * s / 10.0
				var n := Vector3(cos(b), 0.15, sin(b)).normalized()
				m["v"].append(at + Vector3(cos(b), 0, sin(b)) * thick * ribs)
				m["n"].append(n)
				m["c"].append(iron.lerp(Color(0.95, 0.36, 0.10), smoothstep(0.55, 1.0, t)))   # (their tips still hot)
		for r in rows - 1:
			for s in 10:
				var a := first + r * 10 + s
				var b := first + r * 10 + (s + 1) % 10
				m["i"].append_array([a, a + 10, b, b, a + 10, b + 10])
	return _mesh(m)


static func _coals() -> ArrayMesh:
	var m := {"v": [Vector3(0, 0.072, 0)], "n": [Vector3.UP], "i": []}
	for s in 28:
		var a := TAU * s / 28.0
		m["v"].append(Vector3(cos(a) * 0.74, 0.05, sin(a) * 0.74))
		m["n"].append(Vector3.UP)
		m["i"].append_array([0, 1 + s, 1 + (s + 1) % 28])
	return _mesh(m)


# Sparks going up: each a small square turned to the eye in the shader. COLOR: where its path starts (r, g), when (b), how fast (a).
const SPARKS := 34
static func _sparks() -> ArrayMesh:
	var m := {"v": [], "n": [], "c": [], "uv": [], "i": []}
	for i in SPARKS:
		var first: int = m["v"].size()
		var a := TAU * _h(i, 0.3)
		var r := 0.62 * sqrt(_h(i, 0.7))
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			m["v"].append(Vector3(cos(a) * r, GRATE, sin(a) * r))
			m["n"].append(Vector3.UP)
			m["c"].append(Color(_h(i, 0.11), _h(i, 0.23), _h(i, 0.37), _h(i, 0.53)))
			m["uv"].append(q)
		m["i"].append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	return _mesh(m)


# ---------- surfaces ----------

const HALO := """
shader_type spatial;
varying float lobe;
varying float when;
void vertex() {
	lobe = COLOR.r;
	when = fract((MODEL_MATRIX[3].x + MODEL_MATRIX[3].z) * 0.13);
}
void fragment() {
	float breath = 0.5 + 0.5 * sin((TIME / %.1f + when) * 6.2831853);
	vec3 gold = mix(vec3(0.52, 0.29, 0.05), vec3(1.0, 0.77, 0.26), smoothstep(0.0, 0.85, lobe));
	ALBEDO = pow(gold, vec3(2.2));
	METALLIC = 0.35;
	ROUGHNESS = 0.3;
	EMISSION = ALBEDO * (0.55 + 0.55 * breath);
}
""" % BREATH

const COALS := """
shader_type spatial;
render_mode unshaded;
varying vec2 p;
float hv(vec2 c) {
	uvec2 u = uvec2(ivec2(c) + ivec2(4096));
	uint h = u.x * 374761393u + u.y * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}
void vertex() {
	p = VERTEX.xz;
}
void fragment() {
	// lumps of coal: how far to the edge between the two nearest
	vec2 s = p * 7.5;
	vec2 c = floor(s);
	float d1 = 9.0;
	float d2 = 9.0;
	float id = 0.0;
	for (int i = -1; i <= 1; i++) {
		for (int k = -1; k <= 1; k++) {
			vec2 o = c + vec2(float(i), float(k));
			float d = distance(s, o + vec2(0.15) + 0.7 * vec2(hv(o), hv(o + vec2(57.0, 13.0))));
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = hv(o + vec2(7.0, 91.0));
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	float gap = 1.0 - smoothstep(0.02, 0.34, d2 - d1);
	float live = 0.5 + 0.5 * sin(TIME * 6.2831853 / (3.0 + floor(id * 3.0)) + id * 40.0);   // (3, 4 or 5 s: whole numbers of them in TIME's hour)
	float heat = clamp(0.16 + 0.34 * live * id + 0.85 * gap * (0.6 + 0.4 * live), 0.0, 1.0);
	vec3 col = mix(vec3(0.10, 0.02, 0.02), vec3(0.93, 0.20, 0.03), smoothstep(0.1, 0.55, heat));
	col = mix(col, vec3(1.0, 0.72, 0.22), smoothstep(0.55, 1.0, heat));
	ALBEDO = pow(col, vec3(2.2)) * (1.0 + 1.6 * heat);
}
"""

const SPARK := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
varying float life;
varying vec2 q;
void vertex() {
	q = UV * 2.0 - 1.0;
	float t = fract(TIME / (2.0 + floor(COLOR.a * 3.0)) + COLOR.b);   // (2, 3 or 4 s)
	life = t;
	vec3 at = VERTEX;
	at.y += 2.1 * t * (0.7 + 0.3 * COLOR.r);
	at.xz *= 1.0 - 0.35 * t;
	at.x += 0.09 * sin(t * 9.0 + COLOR.g * 30.0);
	at.z += 0.09 * cos(t * 8.0 + COLOR.r * 30.0);
	float wide = (0.016 + 0.018 * COLOR.g) * (1.0 - 0.6 * t);
	vec4 v = MODELVIEW_MATRIX * vec4(at, 1.0);
	v.xy += q * wide * vec2(1.0, 1.5);
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	float d = 1.0 - smoothstep(0.1, 1.0, length(q));
	float a = d * smoothstep(0.0, 0.06, life) * (1.0 - smoothstep(0.55, 1.0, life));
	ALBEDO = mix(vec3(1.0, 0.30, 0.03), vec3(0.75, 0.05, 0.01), life) * 1.5 * a;
}
"""


static func material(b: String) -> Material:
	_guard.lock()
	if not _mats.has(b):
		_mats[b] = _material(b)
	var m: Material = _mats[b]
	_guard.unlock()
	return m


static func _material(b: String) -> Material:
	match b:
		"cloud0", "cloud1":
			# cumulus.gd's own light and billows, so it belongs to the same sky; its belly moves out and in a little, the flat of it never
			var code: String = Cumulus.SHADER.replace("void vertex() {", "void vertex() {\n\tVERTEX += NORMAL * UV2.y * 0.035 * sin((TIME / %.1f + fract((MODEL_MATRIX[3].x + MODEL_MATRIX[3].z) * 0.13)) * 6.2831853);" % BREATH)
			CloudBank.globals()
			var m := ShaderMaterial.new()
			m.shader = load("res://scripts/shader_ahead.gd").of(code)
			var c: Dictionary = Cumulus.COLORS[0 if b == "cloud0" else 2]
			m.set_shader_parameter("puffs", Cumulus.billows())
			m.set_shader_parameter("billow", 0.55)
			m.set_shader_parameter("tall", TOP)
			for k: String in ["sun", "open", "fold"]:
				m.set_shader_parameter("in_" + k, c[k])
			m.set_shader_parameter("edge", c["edge"])
			m.set_shader_parameter("gild", 0.1)   # (more of it drew hard white slivers along the folds)
			m.set_shader_parameter("drift", 1.0)
			return m
		"halo", "coals", "sparks":
			var m := ShaderMaterial.new()
			m.shader = load("res://scripts/shader_ahead.gd").of({"halo": HALO, "coals": COALS, "sparks": SPARK}[b])
			return m
	var iron := StandardMaterial3D.new()
	iron.vertex_color_use_as_albedo = true
	iron.vertex_color_is_srgb = true
	iron.roughness = 0.55 if b == "iron" else 0.95
	iron.metallic = 0.3 if b == "iron" else 0.0
	return iron
