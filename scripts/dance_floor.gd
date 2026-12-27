# A light-up dance floor (Dec 10, the map builder's note S3: "the squares should be different colors and should change
# in a patterned fashion", with a photo of a club floor for reference). A "building" kind, placed, turned, resized and
# given a look in Creative:
#   dance_floor   a 6 x 6 m platform 14 cm high: glowing square panels (0.75 m) in a dark grid, a brushed aluminium
#                 edge with a ramp all round. Walk and stand on it (one collision box).
# Resizing ("size", HollowBuildings.scalable) keeps the panels about PANEL across: a floor made bigger has more of them,
# never stretched ones (the shader takes the size from its own transform; no instance uniforms).
# The patterns are ours, several in turn, each PATTERN_TIME s on the beat (BEAT s): a chequer that swaps, diagonal waves,
# rings running out from the middle, a bright row sweeping back and forth, then confetti (every panel its own colour, as
# in the photo). All of it is ONE shader drawn from the WALL CLOCK (disco.gd now(), written to the shared materials once a
# frame), so every screen shows the same squares at the same moment with nothing sent. One plain OmniLight a floor
# takes the beat's colour onto whatever stands round it (no shadow, no specular).
# "look": its colours (LOOKS / PALETTES). White light (Dec 21) is the same patterns in one colour: the squares swell and
# sink between bright and dim instead of swapping colours.
# "tempo" (Dec 21, "make controllable how fast or slow the light-up dance floor changes (please included completely
# static/stopped as an option)"): a place in TEMPOS, the clock's rate; 0 stops it dead (every square its own colour, as in
# the photo; white: all steady) and 5 is the speed it always had (left out). Still from the wall clock, so still the same
# on every screen. The rates are ninetieths, so the patterns come round whole where the clock wraps (3600 s). The fastest
# is twice the usual: four changes a second, two there-and-backs, under the three a second that flashing lights are held to.
# Colours are written as seen and turned linear once in the shader.
extends Node3D

const Disco = preload("res://scripts/disco.gd")
const CP = preload("res://scripts/classic_props.gd")

const KINDS := {"dance_floor": "Light-up dance floor"}
const SIZE := Vector3(6.0, 0.14, 6.0)   # the panels' top; the ramp adds RAMP all round
const RAMP := 0.2
const PANEL := 0.75
const BEAT := 0.5                       # 120 beats a minute
const PATTERN_TIME := 8.0               # each pattern this long (5 of them: 40 s round, and 3600 / 40 is whole)
const LOOKS := ["Rainbow (club)", "Neon", "Heavenly", "Hellfire", "White light"]
const WHITE := 4
const TEMPOS := [0.0, 0.1, 0.2, 0.4, 0.7, 1.0, 1.2, 1.4, 1.6, 1.8, 2.0]
const TEMPO := 5
const PALETTES := [
	[Color(1.0, 0.16, 0.1), Color(1.0, 0.58, 0.08), Color(1.0, 0.9, 0.06), Color(0.58, 0.92, 0.1),
		Color(0.55, 0.96, 0.72), Color(0.45, 0.8, 1.0), Color(0.46, 0.24, 0.9), Color(0.98, 0.28, 0.75)],
	[Color(1.0, 0.1, 0.62), Color(0.1, 0.95, 1.0), Color(0.62, 0.18, 1.0), Color(0.2, 0.4, 1.0),
		Color(0.55, 1.0, 0.15), Color(1.0, 0.35, 0.9), Color(0.1, 1.0, 0.7), Color(1.0, 0.9, 0.2)],
	[Color(1.0, 0.76, 0.2), Color(0.96, 0.93, 0.85), Color(0.3, 0.62, 1.0), Color(1.0, 0.5, 0.66),
		Color(0.62, 0.48, 1.0), Color(1.0, 0.86, 0.45), Color(0.45, 0.85, 1.0), Color(0.9, 0.62, 0.22)],
	[Color(1.0, 0.12, 0.04), Color(1.0, 0.5, 0.04), Color(1.0, 0.82, 0.2), Color(0.55, 0.06, 0.5),
		Color(0.8, 0.02, 0.12), Color(1.0, 0.32, 0.12), Color(0.35, 0.04, 0.62), Color(1.0, 0.65, 0.3)],
	[Color(1.0, 0.98, 0.94), Color(1.0, 0.98, 0.94), Color(1.0, 0.98, 0.94), Color(1.0, 0.98, 0.94),
		Color(1.0, 0.98, 0.94), Color(1.0, 0.98, 0.94), Color(1.0, 0.98, 0.94), Color(1.0, 0.98, 0.94)],
]

static var _mats := {}
static var _meshes := {}
static var _clock_frame := -1
static var _edge_material: StandardMaterial3D

var look := 0
var tempo := TEMPO
var _glow: OmniLight3D
var _last_beat := -1.0


static func looks(_kind := "dance_floor") -> Array:
	return LOOKS


static func tempo_words(k: int) -> String:
	return ["Stopped", "Very slow", "Very slow", "Slow", "Slow", "Usual speed", "Quicker", "Quicker", "Fast", "Fast", "Fastest"][clampi(k, 0, TEMPOS.size() - 1)]


static func size(_kind := "dance_floor") -> Vector3:
	return SIZE + Vector3(RAMP * 2.0, 0.0, RAMP * 2.0)


static func make(_kind := "dance_floor", lk := 0) -> Node3D:
	lk = clampi(lk, 0, LOOKS.size() - 1)
	var root = load("res://scripts/dance_floor.gd").new()
	root.name = "DanceFloor"
	root.set_meta("dance_floor", lk)
	root.look = lk
	var top := MeshInstance3D.new()
	top.name = "Panels"
	top.mesh = _panels_mesh()
	top.material_override = material(lk)
	root.add_child(top)
	var edge := MeshInstance3D.new()
	edge.name = "Edge"
	edge.mesh = _edge_mesh()
	edge.material_override = _edge_mat()
	root.add_child(edge)
	var l := OmniLight3D.new()
	l.name = "FloorGlow"
	l.position = Vector3(0.0, 0.7, 0.0)
	l.light_energy = 1.1
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.omni_range = 5.5
	l.omni_attenuation = 1.4
	l.shadow_enabled = false
	root.add_child(l)
	root._glow = l
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = SIZE
	cs.shape = box
	cs.position = Vector3(0.0, SIZE.y * 0.5, 0.0)
	body.add_child(cs)
	root._tick(Disco.now())
	return root


# How fast it changes (a place in TEMPOS). Floors alike in colours and speed share one material.
func set_tempo(k: int) -> void:
	tempo = clampi(k, 0, TEMPOS.size() - 1)
	var panels := get_node("Panels") as MeshInstance3D
	var m := material(look, tempo)
	if panels.has_meta("power_mat") and panels.material_override != panels.get_meta("power_mat"):
		panels.set_meta("power_mat", m)   # (switched off: it comes back on at this speed)
	else:
		panels.material_override = m
		if panels.has_meta("power_mat"):
			panels.set_meta("power_mat", m)
	_last_beat = -1.0
	_tick(Disco.now())


func _ready() -> void:
	# (resized: the glow reaches over the whole floor)
	var sc := global_transform.basis.get_scale()
	_glow.omni_range = 5.5 * maxf(1.0, maxf(sc.x, sc.z))


func _process(_delta: float) -> void:
	_tick(Disco.now())


func _tick(t: float) -> void:
	var fr := Engine.get_process_frames()
	var c := fposmod(t, 3600.0)
	if fr != _clock_frame:   # (one write a frame for every floor on the map: they share their materials)
		_clock_frame = fr
		for m: ShaderMaterial in _mats.values():
			m.set_shader_parameter("clock", c)
	var beat := floorf(c * TEMPOS[tempo] / BEAT)
	if beat != _last_beat and _glow != null:
		_last_beat = beat
		var pal: Array = PALETTES[look]
		if tempo == 0:   # (held still: all its colours at once make a warm white)
			var mix := Color(0, 0, 0)
			for q: Color in pal:
				mix += q / pal.size()
			_glow.light_color = mix.lerp(Color.WHITE, 0.35)
		else:
			_glow.light_color = (pal[int(beat) % pal.size()] as Color).lerp(Color.WHITE, 0.15)


const SHADER := """
shader_type spatial;
render_mode cull_back;
// The dance floor's panels, every one of them, from the wall clock. Colours as seen, turned linear once at the end.
uniform float clock = 0.0;            // wall-clock seconds mod 3600 (dance_floor.gd writes it once a frame)
uniform vec3 pal[8];                  // the look's colours (sent as Vector3s: no conversion on the way)
uniform vec2 base_size = vec2(6.0, 6.0);
uniform float panel = 0.75;
uniform float beat_len = 0.5;
uniform float pattern_time = 8.0;
uniform float rate = 1.0;             // how fast the clock runs for this floor (TEMPOS); 0: held still
uniform bool white = false;           // one colour, its squares swelling between bright and dim
varying vec2 lp;      // metres from the floor's corner
varying flat vec2 tot; // the floor's size in metres, as resized (flat: at half a panel too many the count flipped from pixel to pixel)

uint ih(uint x) { x ^= x >> 16u; x *= 0x7feb352du; x ^= x >> 15u; x *= 0x846ca68bu; x ^= x >> 16u; return x; }
float h3(int a, int b, int c) { return float(ih(uint(a) * 73856093u ^ ih(uint(b) * 19349663u ^ ih(uint(c) + 83492791u)))) / 4294967295.0; }
float vnoise(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = h3(i.x, i.y, 7), b = h3(i.x + 1, i.y, 7), c = h3(i.x, i.y + 1, 7), d = h3(i.x + 1, i.y + 1, 7);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
// White light: how far round its swell (in turns) a panel is, by the pattern.
float swell(int pat, int i, int j, vec2 n) {
	if (pat == 0) { return float((i + j) % 2) * 0.5; }                       // chequer: one up, the next down
	if (pat == 1) { return -float(i + j) * 0.125; }                          // waves
	if (pat == 2) { return -length(vec2(float(i), float(j)) - (n - 1.0) * 0.5) * 0.16; }   // rings
	if (pat == 3) { return -float(j) * 0.125; }                              // rows
	return h3(i, j, 5);                                                      // each its own time
}
vec3 pick(int k) { return pal[((k % 8) + 8) % 8]; }

void vertex() {
	vec2 sc = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
	tot = base_size * sc;
	lp = UV * tot;
}

void fragment() {
	vec2 n = max(vec2(1.0), floor(tot / panel + 0.5));      // panels across and along
	vec2 cell = lp / tot * n;
	ivec2 id = ivec2(floor(cell));
	id = clamp(id, ivec2(0), ivec2(n) - ivec2(1));
	vec2 f = fract(cell);
	vec2 psz = tot / n;                                     // one panel in metres
	float t = clock * rate;
	float beat = t / beat_len;
	int bi = int(floor(beat));
	float bf = fract(beat);
	int pat = rate > 0.0 ? int(floor(t / pattern_time)) % 5 : 4;
	int i = id.x;
	int j = id.y;
	int nx = int(n.x);
	int ny = int(n.y);
	vec3 col;
	float lit = 1.0;
	if (pat == 0) {          // chequer: two colours swap on every beat; a new pair every four beats
		int pair = bi / 4;
		int side = (i + j + bi) % 2;
		col = pick(pair * 3 + side * 4);
	} else if (pat == 1) {   // waves: diagonal bands rolling across
		col = pick(i + j - bi);
	} else if (pat == 2) {   // rings running out from the middle
		float cx = (float(nx) - 1.0) * 0.5;
		float cy = (float(ny) - 1.0) * 0.5;
		int d = int(floor(max(abs(float(i) - cx), abs(float(j) - cy)) + 0.5));
		col = pick(d - bi);
	} else if (pat == 3) {   // a bright row sweeping back and forth, a fading trail behind it
		int span = max(ny - 1, 1);
		int ph = bi % (span * 2);
		int lead = ph <= span ? ph : span * 2 - ph;
		int gap = abs(j - lead);
		col = pick(j + bi / (span * 2));
		lit = gap == 0 ? 1.25 : max(0.16, 0.75 - 0.25 * float(gap));
	} else {                 // confetti: every panel its own colour, new on every other beat
		col = pick(int(floor(h3(i, j, bi / 2) * 8.0)));
	}
	if (white) {
		if (rate > 0.0) {   // (one swell every two beats, a second at the usual speed; the patterns melt into each other)
			float turn = beat * 0.5;
			float a = 0.5 + 0.5 * cos(6.28318 * (turn + swell(pat, i, j, n)));
			float b = 0.5 + 0.5 * cos(6.28318 * (turn + swell((pat + 1) % 5, i, j, n)));
			float w = mix(a, b, smoothstep(0.8, 1.0, fract(t / pattern_time)));
			lit = mix(0.1, 1.0, w * w * (3.0 - 2.0 * w));
		}
	} else if (rate > 0.0) {
		lit *= 0.82 + 0.18 * exp(-bf * 5.0) / max(1.0, rate * rate);   // a pulse on the beat (softer when it's quick)
	}
	// the panel: brightest in its middle (the lamp under it), a faint frosting, and a dark grid round it
	vec2 m = (f - 0.5) * psz;                               // metres from the panel's middle
	vec2 edge_m = psz * 0.5 - abs(m);                       // metres to its edge
	float e = min(edge_m.x, edge_m.y);
	float aa = max(fwidth(e), 0.0005);
	float panel_in = smoothstep(0.022 - aa, 0.022 + aa, e);  // 4.4 cm of black frame between panels
	float glowc = 1.0 - 0.32 * smoothstep(0.0, 1.0, length(m / (psz * 0.5)) * 0.75);
	float frost = 0.94 + 0.06 * vnoise(lp * 38.0) + 0.03 * vnoise(lp * 7.0);
	vec3 c = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	float on = lit * glowc * frost;
	ALBEDO = mix(vec3(0.012), c * 0.35, panel_in);
	ROUGHNESS = mix(0.55, 0.18, panel_in);
	SPECULAR = 0.55;
	EMISSION = c * on * 1.7 * panel_in;
}
"""


static func material(lk: int, k := TEMPO) -> ShaderMaterial:
	lk = clampi(lk, 0, LOOKS.size() - 1)
	k = clampi(k, 0, TEMPOS.size() - 1)
	var key := lk * 100 + k
	if not _mats.has(key):
		var sh: Shader = _meshes.get("_shader")
		if sh == null:
			sh = load("res://scripts/shader_ahead.gd").of(SHADER)
			_meshes["_shader"] = sh
		var m := ShaderMaterial.new()
		m.shader = sh
		var cols := PackedVector3Array()
		for c: Color in PALETTES[lk]:
			cols.append(Vector3(c.r, c.g, c.b))
		m.set_shader_parameter("pal", cols)
		m.set_shader_parameter("base_size", Vector2(SIZE.x, SIZE.z))
		m.set_shader_parameter("panel", PANEL)
		m.set_shader_parameter("beat_len", BEAT)
		m.set_shader_parameter("pattern_time", PATTERN_TIME)
		m.set_shader_parameter("clock", fposmod(Disco.now(), 3600.0))
		m.set_shader_parameter("rate", TEMPOS[k])
		m.set_shader_parameter("white", lk == WHITE)
		_mats[key] = m
	return _mats[key]


# The panels' top: one quad, UV 0..1 corner to corner (the shader draws every panel and the grid).
static func _panels_mesh() -> ArrayMesh:
	if not _meshes.has("panels"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var hx := SIZE.x * 0.5
		var hz := SIZE.z * 0.5
		var y := SIZE.y
		var pts := [Vector3(-hx, y, -hz), Vector3(hx, y, -hz), Vector3(hx, y, hz), Vector3(-hx, y, hz)]
		var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(uvs[k])
			st.add_vertex(pts[k])
		_meshes["panels"] = st.commit()
	return _meshes["panels"]


# The aluminium edge: a lip standing 6 mm proud of the panels round the outside, its outer face, and a ramp down to the
# ground all round (so it is a step nobody notices), the ramp's corners mitred.
static func _edge_mesh() -> ArrayMesh:
	if not _meshes.has("edge"):
		var st := CP._begin()
		var hx := SIZE.x * 0.5
		var hz := SIZE.z * 0.5
		var y := SIZE.y
		var lip := 0.035      # the lip's width over the panels' outer rim
		var col := Color.WHITE
		# rings of corners, outside in: [half x, half z, y]
		var rings := [
			[hx + RAMP, hz + RAMP, 0.0],
			[hx + RAMP, hz + RAMP, 0.012],      # a 12 mm foot on the ground
			[hx + 0.012, hz + 0.012, y + 0.006],
			[hx, hz, y + 0.006],
			[hx - lip, hz - lip, y + 0.006],
			[hx - lip, hz - lip, y + 0.0005],
		]
		# which way each band faces: out, out and up (the ramp), up, up, in (the lip's inner face, toward the panels)
		var facing := [Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(0, 1), Vector2(-1, 0)]
		for r in rings.size() - 1:
			var a: Array = rings[r]
			var b: Array = rings[r + 1]
			for side in 4:
				var c0 := _corner(a, side)
				var c1 := _corner(a, side + 1)
				var d0 := _corner(b, side)
				var d1 := _corner(b, side + 1)
				var out := _side_out(side)
				var want: Vector3 = out * (facing[r] as Vector2).x + Vector3.UP * (facing[r] as Vector2).y
				var run := (c1 - c0).normalized()
				var nrm := run.cross(d0 - c0).normalized()
				if nrm.dot(want) < 0.0:
					nrm = -nrm
				if (d0 - c0).length() < 0.0001 and (d1 - c1).length() < 0.0001:
					continue
				CP._quad(st, c0, c1, d1, d0, col, nrm)
		_meshes["edge"] = CP._end(st, false)
	return _meshes["edge"]


static func _corner(r: Array, k: int) -> Vector3:
	var sx: float = [1.0, 1.0, -1.0, -1.0][k % 4]
	var sz: float = [1.0, -1.0, -1.0, 1.0][k % 4]
	return Vector3(float(r[0]) * sx, float(r[2]), float(r[1]) * sz)


# side k runs from corner k to k + 1: +x side, -z side, -x side, +z side
static func _side_out(k: int) -> Vector3:
	return [Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT, Vector3.BACK][k % 4]


static func _edge_mat() -> StandardMaterial3D:
	if _edge_material == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.62, 0.63, 0.66)
		m.metallic = 0.85
		m.roughness = 0.38
		_edge_material = m
	return _edge_material
