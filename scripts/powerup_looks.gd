# What the power-ups on the field look like (Dec 24). They were one six-sided ball in the team's color, told apart by their
# name only. Now each is a cut stone of that same color, as bright and as big as the ball was, carved as its picture in the
# Tutorial and the menus (powerup_pictures.gd) and set the way those are: the angels' in beaded gold, the demons' in thorned
# iron.
#   sense         a round stone with a cherub's wings, a halo over it and a horn under it
#   quick_throw   three stars of light chasing each other round, each bigger than the last
#   quick_skills  a bolt, with the two hands of a clock running round it
#   quick_run     arrowheads, one behind the other, with a wing on each side
#   fast_hatred   a drop of fire rising between two horns
#   fire_burst    an iron shell bursting, flames out every way
#   heal          a wicked little heart, stitched up again
#   vanish        an imp's face that is hardly there any more
# powerups.gd hangs one under each pickup and turns, bobs and blinks it; the Tutorial's clips show the same. Each reaches
# about as far from its middle as the old ball did, and picking one up is as near as ever.
# Everything is built in code, once a kind; three shaders (SOLID, GHOST for the imp, SHINE for the light behind), warmed by fx_warmup.gd (warm_node).
# No particles, no textures, no instance uniforms, no global random numbers.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const FS = preload("res://scripts/fine_shaders.gd")

const KINDS := ["sense", "quick_throw", "quick_skills", "quick_run", "fast_hatred", "fire_burst", "heal", "vanish"]
const SHINE_SIZE := 0.44   # m, the light behind it (half its width)
# The colors they always had (their light and their name's too: powerups.gd).
const GOLD := Color(1.0, 0.88, 0.35)
const RED := Color(0.9, 0.15, 0.1)
const COLORS := {"heal": Color(0.3, 0.9, 0.35), "vanish": Color(0.6, 0.35, 0.95), "fast_hatred": RED, "fire_burst": RED}

# What a bucket is made of ("gem" or "iron:2" for a second mesh of it): SOLID's `part`.
const PARTS := {"gem": 0, "metal": 1, "bone": 2, "feather": 3, "flame": 4}
const METAL_GOLD := Color(0.98, 0.76, 0.32)
const METAL_IRON := Color(0.3, 0.26, 0.28)
const BONE := Color(0.93, 0.85, 0.7)
const IVORY := Color(1.0, 0.98, 0.92)

static var _built := {}
static var _mats := {}
static var _solid: Shader
static var _ghost: Shader
static var _shine: Shader
static var _through: Shader
static var _mark: Mesh

const MARK_LEAST := 0.3      # m, half as wide as the mark is from close by...
const MARK_FAR := 0.02       # ...and at least this share of the distance further off (at 60 m: 1.2 m). First guesses
const THROUGH := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform vec3 hue : source_color = vec3(1.0);
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying float away;
varying vec2 at;
void vertex() {
	vec4 mid = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	away = -mid.z;
	at = VERTEX.xy;
	float size = max(MARK_LEAST, away * MARK_FAR) * length(MODEL_MATRIX[0].xyz);
	VERTEX = mid.xyz + vec3(VERTEX.xy * size, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float hidden = smoothstep(0.25, 0.6, away + v.z / v.w);
	float d = abs(at.x) * 1.25 + abs(at.y);
	float w = fwidth(d) + 0.01;
	float rim = smoothstep(0.62 - w, 0.62, d) * (1.0 - smoothstep(0.78, 0.78 + w, d));
	float stone = 1.0 - smoothstep(0.5, 0.5 + w, d);
	float cut = 0.75 + 0.25 * step(0.0, at.x) * step(0.0, at.y) - 0.2 * step(at.x, 0.0) * step(at.y, 0.0);
	float glow = (1.0 - smoothstep(0.0, 1.0, length(at))) * 0.35;
	float beat = 0.85 + 0.15 * sin(TIME * 3.0);
	ALBEDO = mix(hue * cut, vec3(1.0), rim * 0.35);
	ALPHA = clamp(max(max(rim, stone * 0.7) * beat, glow), 0.0, 1.0) * hidden;
}
"""


static func color_of(kind: String) -> Color:
	return COLORS.get(kind, GOLD)


# The model of a kind, its middle at 0. Every one of a kind shares its mesh and its materials.
static func make(kind: String) -> MeshInstance3D:
	if not _built.has(kind):
		var k := {}
		match kind:
			"sense": _sense(k)
			"quick_throw": _quick_throw(k)
			"quick_skills": _quick_skills(k)
			"quick_run": _quick_run(k)
			"fast_hatred": _fast_hatred(k)
			"fire_burst": _fire_burst(k)
			"heal": _heal(k)
			"vanish": _vanish(k)
			_: _stone(k)   # (a new kind without a shape yet: a plain cut stone)
		var glow := FK.s(k, "shine")   # (a soft light behind it, so that it is a spot of its color from as far as the old ball)
		FK.grp(glow)
		FK.quad(glow, [Vector3(-SHINE_SIZE, SHINE_SIZE, 0), Color.WHITE, Vector2(-1, 1)], [Vector3(SHINE_SIZE, SHINE_SIZE, 0), Color.WHITE, Vector2(1, 1)], [Vector3(SHINE_SIZE, -SHINE_SIZE, 0), Color.WHITE, Vector2(1, -1)], [Vector3(-SHINE_SIZE, -SHINE_SIZE, 0), Color.WHITE, Vector2(-1, -1)], Vector3.BACK)
		var mesh: ArrayMesh = null
		var names := k.keys()
		names.sort()
		for b: String in names:
			var st: SurfaceTool = k[b]
			st.generate_normals()
			st.index()
			mesh = st.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, material(b, color_of(kind)))
		_built[kind] = mesh
	var mi := MeshInstance3D.new()
	mi.name = "Look"
	mi.mesh = _built[kind]
	return mi


# What shows of a pickup through whatever stands in the way (Ted: "Power Ups should show through all walls and props ... if they're across the map"): a
# cut stone's outline in its color, drawn only where something solid is in front of it, and never smaller than a fingertip however far off.
# Whoever is sent a pickup at all (their own team's only: powerups.gd) sees this. Turned to the eye by its shader.
static func through_walls(kind: String) -> MeshInstance3D:
	if _mark == null:
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 2.0
		_mark = q
	var mi := MeshInstance3D.new()
	mi.name = "ThroughWalls"
	mi.mesh = _mark
	mi.material_override = material("mark", color_of(kind))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 8.0   # (its shader makes it bigger far away)
	mi.sorting_offset = 50.0
	return mi


static func material(bucket: String, hue: Color) -> ShaderMaterial:
	var key := bucket + hue.to_html()
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		if bucket == "ghost":
			if _ghost == null:
				_ghost = load("res://scripts/shader_ahead.gd").of(GHOST.replace("NOISE", FS.NOISE))
			m.shader = _ghost
		elif bucket == "mark":
			if _through == null:
				_through = load("res://scripts/shader_ahead.gd").of(THROUGH.replace("MARK_LEAST", str(MARK_LEAST)).replace("MARK_FAR", str(MARK_FAR)))
			m.shader = _through
			m.render_priority = 4
		elif bucket == "shine":
			if _shine == null:
				_shine = load("res://scripts/shader_ahead.gd").of(SHINE)
			m.shader = _shine
		else:
			if _solid == null:
				_solid = load("res://scripts/shader_ahead.gd").of(SOLID.replace("NOISE", FS.NOISE))
			m.shader = _solid
			m.set_shader_parameter("part", PARTS[bucket])
		m.set_shader_parameter("hue", hue)
		_mats[key] = m
	return _mats[key]


# One of each, tiny: fx_warmup.gd draws it out of sight, so the first power-up of a game costs nothing.
static func warm_node() -> Node3D:
	var root := Node3D.new()
	for i in KINDS.size():
		var mi := make(KINDS[i])
		mi.scale = Vector3.ONE * 0.004
		mi.position = Vector3(0.004 * (i - 3.5), 0, 0)
		mi.extra_cull_margin = 4.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	var mark := through_walls(KINDS[0])   # (its shader sizes it by itself: a spot, drawn for the moment the rest is)
	mark.scale = Vector3.ONE * 0.004
	root.add_child(mark)
	return root


# ---------------------------------------------------------------- cut stones

# One flat face of a stone (its corners in order, any winding), facing `out`. UV.x: metres in from its edge.
static func _facet(st: SurfaceTool, pts: Array, out: Vector3, col := Color.WHITE) -> void:
	var mid := Vector3.ZERO
	for p: Vector3 in pts:
		mid += p
	mid /= pts.size()
	var near := INF
	for i in pts.size():
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % pts.size()]
		if a.distance_to(b) > 0.0001:
			near = minf(near, (mid - a).cross((b - a).normalized()).length())
	FK.grp(st, fposmod(mid.x * 7.31 + mid.y * 13.7 + mid.z * 3.77, 1.0))
	for i in pts.size():
		FK.tri(st, [mid, col, Vector2(near, 0)], [pts[i], col, Vector2.ZERO], [pts[(i + 1) % pts.size()], col, Vector2.ZERO], out)


# Facets between two rings of the same number of corners, each turned half a step on the last (triangles, as a stone is cut).
static func _belt(st: SurfaceTool, a: Array, b: Array, mid: Vector3, half_on: bool, col := Color.WHITE, col2 := Color(-1, 0, 0)) -> void:
	var n := a.size()
	if col2.r < 0.0:
		col2 = col
	for i in n:
		var a0: Vector3 = a[i]
		var a1: Vector3 = a[(i + 1) % n]
		var b0: Vector3 = b[i]
		var b1: Vector3 = b[(i + 1) % n]
		for t: Array in ([[a0, a1, b0, col], [a1, b1, b0, col2]] if half_on else [[a0, a1, b1, col], [a0, b1, b0, col2]]):
			var c: Vector3 = (t[0] + t[1] + t[2]) / 3.0
			if (t[1] - t[0]).cross(t[2] - t[0]).length() > 0.000001:
				_facet(st, [t[0], t[1], t[2]], c - mid, t[3])


static func _ring(r: float, y: float, n: int, turn := 0.0) -> Array:
	var out := []
	for i in n:
		var a := TAU * (i + turn) / n
		out.append(Vector3(cos(a) * r, y, sin(a) * r))
	return out


# A stone turned round y: rows [[radius, height], ...] from its foot to its top, `n` corners, each row half a step on.
static func _round_stone(st: SurfaceTool, rows: Array, n: int, at := Transform3D.IDENTITY, col := Color.WHITE) -> void:
	var mid := at * Vector3(0, (rows[0][1] + rows[-1][1]) * 0.5, 0)
	var rings := []
	for i in rows.size():
		rings.append(_ring(rows[i][0], rows[i][1], n, 0.5 * i).map(func(p): return at * (p as Vector3)))
	for i in rows.size() - 1:
		_belt(st, rings[i], rings[i + 1], mid, true, col)
	for e: int in [0, rows.size() - 1]:
		if rows[e][0] > 0.001:
			_facet(st, rings[e], (at.basis * Vector3.UP) * (1.0 if e > 0 else -1.0), col)


# A stone cut to an outline (x, y; seen from the front, any shape its middle can see all of): both faces rise from the girdle
# in steps [[how much of the outline, how far out in z], ...] to a flat table.
static func _shaped_stone(st: SurfaceTool, line: Array, steps: Array, at := Transform3D.IDENTITY, col := Color.WHITE) -> void:
	var n := line.size()
	for side: float in [1.0, -1.0]:
		var rings := []
		for s in steps.size():
			var ring := []
			for i in n:
				var p: Vector2 = line[i]
				if s % 2 == 1:
					p = (p + (line[(i + 1) % n] as Vector2)) * 0.5
				p *= float(steps[s][0])
				ring.append(at * Vector3(p.x, p.y, side * float(steps[s][1])))
			rings.append(ring)
		for s in steps.size() - 1:
			_belt(st, rings[s], rings[s + 1], at.origin, s % 2 == 0, col)
		_facet(st, rings[-1], at.basis * Vector3(0, 0, side), col)
	if float(steps[0][1]) > 0.0:   # (the girdle)
		for i in n:
			var p: Vector2 = line[i]
			var q: Vector2 = line[(i + 1) % n]
			var z: float = steps[0][1]
			var out := at.basis * Vector3((q - p).y, -(q - p).x, 0)
			if out.dot(at.basis * Vector3(p.x + q.x, p.y + q.y, 0)) < 0.0:
				out = -out
			_facet(st, [at * Vector3(p.x, p.y, z), at * Vector3(q.x, q.y, z), at * Vector3(q.x, q.y, -z), at * Vector3(p.x, p.y, -z)], out, col)


# ---------------------------------------------------------------- settings

# A ring round the y axis: R its size, r how thick (x out, y up).
static func _hoop(st: SurfaceTool, R: float, r: Vector2, n: int, sides: int, col: Color, at := Transform3D.IDENTITY) -> void:
	FK.into(st, at, func(t: SurfaceTool) -> void:
		var prof := []
		for j in sides + 1:
			var a := TAU * j / sides
			prof.append([R + cos(a) * r.x, sin(a) * r.y, col])
		FK.turn(t, prof, n))


# The angels': a band of gold with beads all round it.
static func _beaded(k: Dictionary, R: float, at: Transform3D, beads := 18, bead := 0.0125, thick := Vector2(0.008, 0.013)) -> void:
	var st := FK.s(k, "metal")
	_hoop(st, R, thick, 36, 6, METAL_GOLD, at)
	for i in beads:
		var a := TAU * i / beads
		FK.into(st, at * Transform3D(Basis(), Vector3(cos(a), 0, sin(a)) * (R + 0.007)), func(t: SurfaceTool) -> void:
			FK.egg(t, Vector3.ONE * (bead * (1.35 if i % 3 == 0 else 1.0)), METAL_GOLD.lightened(0.25), 4, 6))


# The demons': black iron with thorns, a hot line let into its outside.
static func _thorned(k: Dictionary, R: float, at: Transform3D, thorns := 9, long := 0.05) -> void:
	var st := FK.s(k, "metal")
	_hoop(st, R, Vector2(0.011, 0.017), 30, 6, METAL_IRON, at)
	_hoop(FK.s(k, "flame"), R + 0.0075, Vector2(0.0055, 0.0045), 30, 4, Color(1, 1, 1, 0.45), at)
	for i in thorns:
		var a := TAU * i / thorns
		var out := Vector3(cos(a), 0, sin(a))
		var on := Vector3(-sin(a), 0, cos(a))
		var up := 1.0 if i % 2 == 0 else -1.0
		var root := out * (R + 0.002) + Vector3(0, up * 0.008, 0)
		FK.into(st, at, func(t: SurfaceTool) -> void:
			FK.sweep(t, [root, root + out * long * 0.4 + on * long * 0.1 + Vector3(0, up * long * 0.16, 0), root + out * long * 0.8 + on * long * 0.42 + Vector3(0, up * long * 0.4, 0)],
					[0.0115, 0.0075, 0.0008], [METAL_IRON, METAL_IRON.lightened(0.08), METAL_IRON.lightened(0.45)], 6))


# A horn along a curve through pts, ridged near its root.
static func _horn(st: SurfaceTool, pts: Array, r0: float, rows := 12, sides := 9) -> void:
	var line := []
	var radii := []
	var cols := []
	var c := Curve3D.new()
	for i in pts.size():
		var tan: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)) / 6.0
		c.add_point(pts[i], -tan, tan)
	var long := c.get_baked_length()
	for i in rows + 1:
		var f := float(i) / rows
		line.append(c.sample_baked(f * long, true))
		radii.append(maxf(r0 * pow(1.0 - f, 0.72) * (1.0 + 0.09 * (1.0 if i % 2 == 0 else -1.0) * (1.0 - f)), 0.0012))
		cols.append(BONE.darkened(0.55).lerp(BONE, smoothstep(0.0, 0.55, f)))
	FK.sweep(st, line, radii, cols, sides, 0.4)


# A feather from `root` along `along`, `face` the way its flat side looks: a thin shell, thickest on its shaft, round at the tip.
# UV.x -1..1 across it, y foot to tip.
static func _feather(st: SurfaceTool, root: Vector3, along: Vector3, face: Vector3, long: float, wide: float, curl: float, tone: float) -> void:
	var a := along.normalized()
	var f := (face - a * face.dot(a)).normalized()
	var s := a.cross(f)
	var col := IVORY.lerp(METAL_GOLD, 0.0)
	for side: float in [1.0, -1.0]:
		FK.sheet(st, 5, 2, func(i: int, j: int) -> Array:
			var t := i / 5.0
			var w := wide * (0.32 + 0.68 * smoothstep(0.0, 0.5, t)) * sqrt(maxf(1.0 - pow(maxf(t - 0.5, 0.0) / 0.5, 2.6), 0.0))
			var x := float(j - 1)
			var p := root + a * long * t + f * (curl * long * t * t) + s * (x * w) + f * side * (0.0035 * (1.0 - absf(x)) * (1.0 - 0.8 * t))
			return [p, Color(col.r, col.g, col.b, tone), Vector2(x, t)], side < 0.0)


# A wing on the side `sx`: long feathers fanned from its wrist, two shorter rows laid over their roots, a rounded arm.
static func _wing(k: Dictionary, sx: float, at: Transform3D, size: float, sweep_back := 0.0) -> void:
	FK.place(k, at * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO), func(kk: Dictionary) -> void:
		var st := FK.s(kk, "feather")
		var arm := [Vector3(0, 0, 0), Vector3(sx * 0.3, 0.2, 0), Vector3(sx * 0.62, 0.36, 0), Vector3(sx * 0.86, 0.34, 0)]
		var c := Curve3D.new()
		for i in 4:
			var tan: Vector3 = ((arm[mini(i + 1, 3)] as Vector3) - (arm[maxi(i - 1, 0)] as Vector3)) / 6.0
			c.add_point(arm[i], -tan, tan)
		for row: Array in [[9, 0.78, 0.098, 0.0, 0.0], [8, 0.46, 0.085, 0.022, 0.5], [6, 0.26, 0.075, 0.04, 1.0]]:   # [how many, long, wide, how far to the front, tone]
			for i in int(row[0]):
				var f := (i + 0.3) / float(row[0])
				var root := c.sample_baked(f * c.get_baked_length(), true)
				var ang := lerpf(-1.75, 0.42, pow(f, 1.25)) - sweep_back * f
				var dir := Vector3(sx * cos(ang), sin(ang), 0.0)
				var long: float = float(row[1]) * lerpf(0.55, 1.0, sin(PI * clampf(f * 0.62 + 0.12, 0.0, 1.0)))
				for front: float in ([1.0, -1.0] if float(row[3]) > 0.0 else [1.0]):   # (the short rows lie on both faces)
					_feather(st, root + Vector3(0, 0, front * float(row[3]) + 0.004 * (i % 2)), dir, Vector3(0, 0, front), long, float(row[2]), -0.06, float(row[4]))
		var line := []
		var radii := []
		for i in 9:
			line.append(c.sample_baked(c.get_baked_length() * i / 8.0, true) + Vector3(0, 0.012, 0))
			radii.append(lerpf(0.06, 0.03, i / 8.0))
		FK.sweep(st, line, radii, Color(IVORY.r, IVORY.g, IVORY.b, 1.0), 7))


# ---------------------------------------------------------------- the eight

const TILT := 0.2   # rad the settings lean, so they catch the light as they turn

static func _stone(k: Dictionary) -> void:
	_round_stone(FK.s(k, "gem"), [[0.0, -0.26], [0.17, -0.14], [0.255, 0.0], [0.2, 0.12], [0.12, 0.2]], 8)


static func _sense(k: Dictionary) -> void:
	_round_stone(FK.s(k, "gem"), [[0.0, -0.165], [0.085, -0.105], [0.148, -0.025], [0.15, 0.0], [0.122, 0.055], [0.075, 0.09]], 10)
	_beaded(k, 0.156, Transform3D(Basis(), Vector3(0, -0.012, 0)), 16, 0.0115)
	for sx: float in [-1.0, 1.0]:
		_wing(k, sx, Transform3D(Basis(Vector3.UP, -sx * 0.35), Vector3(sx * 0.1, 0.02, -0.07)), 0.162)
	# the halo over it, glowing, two fine rings round a brighter one
	var up := Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, 0.2, 0))
	_hoop(FK.s(k, "flame"), 0.118, Vector2(0.0125, 0.0095), 34, 7, Color(1, 1, 1, 0.8), up)
	_hoop(FK.s(k, "metal"), 0.138, Vector2(0.005, 0.0045), 34, 5, METAL_GOLD.lightened(0.2), up)
	# the horn the cherub blows, under it
	var horn := Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.16), Vector3(0, -0.205, 0.0))
	FK.into(FK.s(k, "metal"), horn, func(t: SurfaceTool) -> void:
		var lie := Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3.ZERO)   # (+y of the turned part runs along +x)
		FK.into(t, lie, func(tt: SurfaceTool) -> void:
			FK.turn(tt, [[0.0, -0.215, METAL_GOLD], [0.015, -0.213], [0.017, -0.205], [0.008, -0.193], [0.0075, -0.1], [0.012, -0.096, METAL_GOLD.lightened(0.2)], [0.012, -0.086], [0.0085, -0.082, METAL_GOLD],
					[0.011, 0.05], [0.0155, 0.054, METAL_GOLD.lightened(0.2)], [0.0155, 0.064], [0.0125, 0.068, METAL_GOLD], [0.022, 0.13], [0.04, 0.175], [0.066, 0.205], [0.07, 0.207, METAL_GOLD.lightened(0.25)], [0.066, 0.2], [0.036, 0.165, METAL_GOLD.darkened(0.45)], [0.0, 0.1, METAL_GOLD.darkened(0.75)]], 16)))


static func _quick_throw(k: Dictionary) -> void:
	# three balls of light on one spiral, each with its trail behind it
	var on := func(a: float) -> Vector3:   # (once round and up)
		var f := a / TAU
		return Vector3(cos(a) * 0.155, lerpf(-0.17, 0.12, f), sin(a) * 0.155)
	for q: Array in [[0.55, 0.062, 1.05], [2.6, 0.09, 1.35], [4.95, 0.125, 1.75]]:   # [where, how big, how long its trail]
		var at: Vector3 = on.call(q[0])
		var r: float = q[1]
		_round_stone(FK.s(k, "gem"), [[0.0, -r], [r * 0.62, -r * 0.78], [r * 0.95, -r * 0.3], [r * 0.95, r * 0.3], [r * 0.62, r * 0.78], [0.0, r]], 8, Transform3D(Basis(Vector3.RIGHT, 0.4), at))
		var line := []
		var radii := []
		var cols := []
		for i in 11:
			var f := i / 10.0
			line.append(on.call(float(q[0]) - float(q[2]) * f))
			radii.append(Vector2(r * 0.62 * pow(1.0 - f, 0.8) + 0.0008, r * 0.34 * pow(1.0 - f, 0.8) + 0.0008))
			cols.append(Color(1, 1, 1, lerpf(0.95, 0.05, f)))
		FK.sweep(FK.s(k, "flame"), line, radii, cols, 7, 0.0, Vector3.UP)
		# a star of four points on the outside of each
		var star := []
		for i in 8:
			var a := TAU * i / 8.0
			star.append(Vector2(cos(a), sin(a)) * r * (1.34 if i % 2 == 0 else 0.42))
		var out := Vector3(at.x, 0, at.z).normalized()
		_shaped_stone(FK.s(k, "flame"), star, [[1.0, 0.0], [0.3, 0.02]], Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), at + out * r * 0.86), Color(1, 1, 1, 1.0))
	_beaded(k, 0.235, Transform3D(Basis(Vector3.RIGHT, TILT), Vector3(0, -0.06, 0)), 20)


static func _quick_skills(k: Dictionary) -> void:
	# the bolt: cut off square at the top, drawn out to a point below
	_bolt(FK.s(k, "gem"), [Vector2(-0.01, 0.3), Vector2(0.165, 0.3), Vector2(0.065, 0.075), Vector2(0.185, 0.075), Vector2(-0.12, -0.31), Vector2(-0.035, -0.055), Vector2(-0.175, -0.055)], 0.065)
	# the hands of a clock round it, lying nearly flat, one chasing the other
	var at := Transform3D(Basis(Vector3.RIGHT, TILT) * Basis(Vector3.BACK, 0.12), Vector3.ZERO)
	_beaded(k, 0.262, at, 12, 0.0095, Vector2(0.0045, 0.0055))
	for turn: float in [0.0, PI]:
		var line := []
		var radii := []
		for i in 13:
			var a := turn + 2.05 * i / 12.0
			line.append(at * (Vector3(cos(a), 0, sin(a)) * 0.262))
			radii.append(Vector2(lerpf(0.0075, 0.021, i / 12.0), lerpf(0.0085, 0.013, i / 12.0)))   # (round the ring, so never thinner than it)
		FK.sweep(FK.s(k, "flame"), line, radii, Color(1, 1, 1, 0.7), 7, 0.0, at.basis.y)
		var a1 := turn + 2.05
		var way := Vector3(-sin(a1), 0, cos(a1))
		var out := Vector3(cos(a1), 0, sin(a1))
		var head := [Vector2(0.085, 0.0), Vector2(-0.01, 0.055), Vector2(0.008, 0.0), Vector2(-0.01, -0.055)]
		_shaped_stone(FK.s(k, "flame"), head, [[1.0, 0.004], [0.45, 0.016]], at * Transform3D(Basis(way, Vector3.UP, way.cross(Vector3.UP)), out * 0.262), Color(1, 1, 1, 0.85))


# A flat bolt with its edges sloped off on both faces (its middle can't see all of its outline, so not _shaped_stone).
static func _bolt(st: SurfaceTool, line: Array, deep: float) -> void:
	var n := line.size()
	var inner := []
	var high := [0.85, 0.85, 1.0, 0.8, 0.35, 1.0, 0.8]   # (how thick it is at each corner: thin at its point)
	for i in n:   # (each corner drawn in toward the bolt's own spine)
		var p: Vector2 = line[i]
		var a := ((line[(i + n - 1) % n] as Vector2) - p).normalized()
		var b := ((line[(i + 1) % n] as Vector2) - p).normalized()
		var mid := (a + b).normalized()
		var turn := a.cross(b)
		inner.append(p + mid * (0.026 if turn > 0.0 else -0.026) / maxf(sqrt(maxf((1.0 - a.dot(b)) * 0.5, 0.0)), 0.42))
	for side: float in [1.0, -1.0]:
		var f := Vector3(0, 0, side)
		for i in n:
			var j := (i + 1) % n
			var p: Vector2 = line[i]
			var q: Vector2 = line[j]
			var pi: Vector2 = inner[i]
			var qi: Vector2 = inner[j]
			var edge := Vector3((q - p).y, -(q - p).x, 0).normalized()
			var mid := (p + q) * 0.5
			if edge.dot(Vector3(((pi + qi) * 0.5 - mid).x, ((pi + qi) * 0.5 - mid).y, 0)) > 0.0:
				edge = -edge
			_facet(st, [Vector3(p.x, p.y, side * deep * 0.22), Vector3(q.x, q.y, side * deep * 0.22), Vector3(qi.x, qi.y, side * deep * high[j]), Vector3(pi.x, pi.y, side * deep * high[i])], edge + f * 0.4)
			if side > 0.0:
				_facet(st, [Vector3(p.x, p.y, deep * 0.22), Vector3(q.x, q.y, deep * 0.22), Vector3(q.x, q.y, -deep * 0.22), Vector3(p.x, p.y, -deep * 0.22)], edge)
		for t: Array in [[0, 1, 2, 6], [6, 2, 5], [5, 2, 3, 4]]:   # (its table: two halves and the bridge between them)
			_facet(st, t.map(func(i): return Vector3(inner[i].x, inner[i].y, side * deep * high[i])), f)


static func _quick_run(k: Dictionary) -> void:
	# two arrowheads flying one behind the other, along x
	for q: Array in [[-0.1, 0.92], [0.075, 1.0]]:
		var s: float = q[1]
		_chevron(FK.s(k, "gem"), Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3(q[0], 0, 0)))
	# a wing on each side, laid back by the wind
	for sz: float in [-1.0, 1.0]:
		var back := Basis(Vector3(-0.94, 0.0, sz * 0.34).normalized(), Vector3.UP, Vector3(-0.94, 0.0, sz * 0.34).normalized().cross(Vector3.UP))
		_wing(k, 1.0, Transform3D(back, Vector3(0.05, -0.015, sz * 0.08)), 0.235, 0.12)
	_beaded(k, 0.105, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-0.012, 0, 0)), 12, 0.011)


# An arrowhead pointing along +x: a hollow four-sided point, thick at its tip.
static func _chevron(st: SurfaceTool, at: Transform3D) -> void:
	var tip := Vector3(0.2, 0, 0)
	var nick := Vector3(0.062, 0, 0)
	var ring := []
	var inner := []
	for i in 8:
		var a := TAU * i / 8.0 + PI * 0.5
		var r := Vector2(0.142, 0.245) if i % 2 == 0 else Vector2(0.075, 0.11)
		ring.append(Vector3(-0.075 if i % 2 == 0 else 0.02, sin(a) * r.y, cos(a) * r.x))
		inner.append(Vector3(-0.105 if i % 2 == 0 else -0.005, sin(a) * r.y * 0.78, cos(a) * r.x * 0.72))
	for i in 8:
		var j := (i + 1) % 8
		var out: Vector3 = at.basis * (Vector3(0, (ring[i] + ring[j]).y, (ring[i] + ring[j]).z).normalized() + Vector3(0.4, 0, 0))
		_facet(st, [at * tip, at * (ring[i] as Vector3), at * (ring[j] as Vector3)], out)
		_facet(st, [at * (ring[i] as Vector3), at * (ring[j] as Vector3), at * (inner[j] as Vector3), at * (inner[i] as Vector3)], at.basis * Vector3(-1, 0, 0) + out * 0.2)
		_facet(st, [at * nick, at * (inner[i] as Vector3), at * (inner[j] as Vector3)], at.basis * Vector3(-1, 0, 0) - out * 0.3)


static func _fast_hatred(k: Dictionary) -> void:
	# the drop of fire: a cut stone, wide low down and drawn to a point
	_round_stone(FK.s(k, "gem"), [[0.05, -0.215], [0.115, -0.165], [0.152, -0.085], [0.146, -0.01], [0.105, 0.09], [0.05, 0.19], [0.0, 0.285]], 9)
	# the Hatred shooting up it: hot arrowheads all round, one over the other
	for i in 3:
		for j in 2:
			var a := TAU * i / 3.0 + j * PI / 3.0
			var y := -0.085 + 0.1 * j
			var r := 0.157 if j == 0 else 0.141
			var out := Vector3(sin(a), 0.12 + 0.3 * j, cos(a)).normalized()
			var side := Vector3.UP.cross(out).normalized()
			var line := [Vector2(-0.042, -0.024), Vector2(-0.042, 0.002), Vector2(0.0, 0.05), Vector2(0.042, 0.002), Vector2(0.042, -0.024), Vector2(0.0, 0.02)]
			_up_mark(FK.s(k, "flame"), line, Transform3D(Basis(side, out.cross(side), out), Vector3(sin(a) * r, y, cos(a) * r)))
	# two horns round it, out of an iron cup with a thorned rim
	for sx: float in [-1.0, 1.0]:
		_horn(FK.s(k, "bone"), [Vector3(sx * 0.1, -0.2, 0), Vector3(sx * 0.215, -0.14, 0), Vector3(sx * 0.262, 0.0, 0.0), Vector3(sx * 0.225, 0.14, 0.0), Vector3(sx * 0.255, 0.265, 0.0)], 0.05, 14, 9)
		FK.into(FK.s(k, "metal"), Transform3D(Basis(Vector3.BACK, sx * 0.95), Vector3(sx * 0.148, -0.187, 0)), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.05, -0.02, METAL_IRON], [0.057, -0.016, METAL_IRON.lightened(0.15)], [0.057, 0.014], [0.05, 0.02, METAL_IRON]], 12))
	FK.into(FK.s(k, "metal"), Transform3D.IDENTITY, func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.0, -0.285, METAL_IRON.lightened(0.3)], [0.012, -0.268], [0.035, -0.254, METAL_IRON], [0.085, -0.236], [0.122, -0.2], [0.131, -0.165, METAL_IRON.lightened(0.2)], [0.124, -0.16], [0.112, -0.185, METAL_IRON.darkened(0.4)], [0.05, -0.22]], 18))
	_thorned(k, 0.126, Transform3D(Basis(), Vector3(0, -0.172, 0)), 8, 0.042)


# A flat mark (its corners in order, bent like an arrowhead: 0 1 2 3 4 5, joined 0-1-2-5 and 5-2-3-4), a little proud of what it lies on.
static func _up_mark(st: SurfaceTool, line: Array, at: Transform3D) -> void:
	var hot := Color(1, 1, 1, 1.0)
	var top := line.map(func(p): return at * Vector3(p.x * 0.9, p.y * 0.9, 0.011))
	var foot := line.map(func(p): return at * Vector3(p.x, p.y, -0.012))
	for q: Array in [[0, 1, 2, 5], [5, 2, 3, 4]]:
		_facet(st, q.map(func(i): return top[i]), at.basis.z, hot)
	for i in 6:
		var j := (i + 1) % 6
		var e: Vector2 = line[j] - line[i]
		_facet(st, [top[i], top[j], foot[j], foot[i]], at.basis * Vector3(-e.y, e.x, 0.2), Color(1, 1, 1, 0.6))


static func _fire_burst(k: Dictionary) -> void:
	# the twelve ways out of a ball that lie furthest apart, and the twenty between them
	var g := (1.0 + sqrt(5.0)) * 0.5
	var ways := []
	for a: float in [-1.0, 1.0]:
		for b: float in [-1.0, 1.0]:
			ways.append_array([Vector3(0, a, b * g).normalized(), Vector3(a, b * g, 0).normalized(), Vector3(b * g, 0, a).normalized()])
	# the core, white hot
	_round_stone(FK.s(k, "flame"), [[0.0, -0.115], [0.075, -0.09], [0.112, -0.03], [0.112, 0.03], [0.075, 0.09], [0.0, 0.115]], 9, Transform3D.IDENTITY, Color(1, 1, 1, 1.0))
	# flames: a long one each way, curling, with a short one licking off its foot
	for i in ways.size():
		var d: Vector3 = Basis(Vector3.UP, 0.3) * (ways[i] as Vector3)
		var side := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var bend := side * (0.035 if i % 2 == 0 else -0.035) + Vector3.UP * 0.02
		var long := 0.295 if i % 3 != 1 else 0.262
		_tongue(FK.s(k, "gem"), d * 0.07, d * long * 0.68 + bend, d * long, 0.058, i)
		var d2 := (d + side * 0.62 * (1.0 if i % 2 == 0 else -1.0) + d.cross(side) * 0.35).normalized()
		_tongue(FK.s(k, "flame"), d2 * 0.07, d2 * 0.155 + bend * 0.5, d2 * 0.225, 0.036, i + 20)
	# the iron shell it burst out of, in pieces, still flying
	var three := []
	for i in 12:
		for j in range(i + 1, 12):
			for l in range(j + 1, 12):
				if (ways[i] as Vector3).dot(ways[j]) > 0.4 and (ways[j] as Vector3).dot(ways[l]) > 0.4 and (ways[i] as Vector3).dot(ways[l]) > 0.4:
					three.append([ways[i], ways[j], ways[l]])
	for i in three.size():
		var mid: Vector3 = ((three[i][0] + three[i][1] + three[i][2]) as Vector3).normalized()
		if absf(mid.x) < 0.45 or absf(mid.y) < 0.45 or absf(mid.z) < 0.45:
			continue   # (eight of the twenty, evenly round: the flames come out between them)
		var spin := Basis(mid, 0.35 * (1.0 if i % 2 == 0 else -1.0)) * Basis(mid.cross(Vector3.UP if absf(mid.y) < 0.9 else Vector3.RIGHT).normalized(), 0.22)
		var out := []
		var back := []
		for p: Vector3 in three[i]:
			var q: Vector3 = Basis(Vector3.UP, 0.3) * (spin * ((mid * 0.8 + (p - mid * mid.dot(p)) * 0.52).normalized() * 0.186 + mid * (0.01 * (i % 3))))
			out.append(q)
			back.append(q * 0.86)
		var m2: Vector3 = Basis(Vector3.UP, 0.3) * mid
		var st := FK.s(k, "metal")
		_plate(st, out, back, m2)


# A broken piece of iron plate: three corners outside and inside, its edges torn bright.
static func _plate(st: SurfaceTool, out: Array, back: Array, up: Vector3) -> void:
	FK.grp(st)
	FK.tri(st, [out[0], METAL_IRON, Vector2.ZERO], [out[1], METAL_IRON, Vector2.RIGHT], [out[2], METAL_IRON, Vector2.DOWN], up)
	FK.grp(st)
	FK.tri(st, [back[0], METAL_IRON.darkened(0.3), Vector2.ZERO], [back[1], METAL_IRON.darkened(0.3), Vector2.RIGHT], [back[2], METAL_IRON.darkened(0.3), Vector2.DOWN], -up)
	var mid: Vector3 = (out[0] + out[1] + out[2] + back[0] + back[1] + back[2]) / 6.0
	for i in 3:
		var j := (i + 1) % 3
		FK.grp(st)
		var c := METAL_IRON.lightened(0.4)
		FK.quad(st, [out[i], c, Vector2.ZERO], [out[j], c, Vector2.RIGHT], [back[j], c, Vector2.ONE], [back[i], c, Vector2.DOWN], (out[i] + out[j] + back[i] + back[j]) / 4.0 - mid)


# A tongue of flame from a through b to its point c, six-sided and twisted, as if cut out of glass.
static func _tongue(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, r: float, seed: int) -> void:
	var rings := []
	var mids := []
	var n := 5
	for i in 5:
		var f := i / 4.0
		var p := a.lerp(b, f).lerp(b.lerp(c, f), f)
		var t := (b - a).lerp(c - b, f).normalized()
		var s := t.cross(Vector3(0.31, 0.9, 0.27)).normalized()
		var u := t.cross(s)
		var rr: float = r * [0.8, 1.0, 0.82, 0.45, 0.0][i]
		var ring := []
		for j in n:
			var an := TAU * (j + 0.5 * i) / n + seed * 1.3
			ring.append(p + (s * cos(an) + u * sin(an)) * rr)
		rings.append(ring)
		mids.append(p)
	for i in 4:
		_belt(st, rings[i], rings[i + 1], (mids[i] + mids[i + 1]) * 0.5, true, Color(0.15 + 0.28 * i, 1, 1, 0.8 - 0.2 * i), Color(0.3 + 0.28 * i, 1, 1, 0.7 - 0.2 * i))


static func _heal(k: Dictionary) -> void:
	# the heart: an emerald
	var line := []
	var n := 22
	for i in n:
		var a := TAU * (i + 0.5) / n
		var x := 16.0 * pow(sin(a), 3.0)
		var y := 13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)
		line.append(Vector2(x / 16.0 * 0.25, (y + 2.5) / 14.5 * 0.232 - 0.03))
	_shaped_stone(FK.s(k, "gem"), line, [[1.0, 0.03], [0.9, 0.085], [0.66, 0.122], [0.4, 0.136]])
	# its horns
	for sx: float in [-1.0, 1.0]:
		_horn(FK.s(k, "bone"), [Vector3(sx * 0.105, 0.13, 0), Vector3(sx * 0.15, 0.2, 0), Vector3(sx * 0.215, 0.232, 0), Vector3(sx * 0.243, 0.295, 0)], 0.04, 10, 8)
		FK.into(FK.s(k, "metal"), Transform3D(Basis(Vector3.BACK, -sx * 0.5), Vector3(sx * 0.118, 0.148, 0)), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.036, -0.014, METAL_IRON], [0.045, -0.01, METAL_IRON.lightened(0.15)], [0.045, 0.01], [0.036, 0.014, METAL_IRON]], 12))
	# the wound across it, closed, and the stitches that did it, on both faces
	for side: float in [1.0, -1.0]:
		var cut := [Vector2(0.075, 0.105), Vector2(0.0, 0.055), Vector2(0.04, -0.005), Vector2(-0.035, -0.07), Vector2(0.0, -0.14)]
		var pts := []
		for i in cut.size() - 1:
			for j in 3:
				var p: Vector2 = (cut[i] as Vector2).lerp(cut[i + 1], j / 3.0)
				pts.append(Vector3(p.x * side, p.y, side * _heart_z(p)))
		pts.append(Vector3(cut[-1].x * side, cut[-1].y, side * _heart_z(cut[-1])))
		FK.sweep(FK.s(k, "metal"), pts, range(pts.size()).map(func(i): return Vector2(0.0065, 0.0045) * (0.5 if i in [0, pts.size() - 1] else 1.0)), Color(0.05, 0.16, 0.07), 5)
		for q: Array in [[0.04, 0.082, -0.95], [0.018, 0.026, 0.75], [0.004, -0.036, -0.9], [-0.016, -0.1, 0.5]]:
			var c := Vector2(q[0], q[1])
			var d := Vector2(cos(float(q[2]) + PI * 0.5), sin(float(q[2]) + PI * 0.5)) * 0.036
			var thread := []
			for j in 6:
				var f := j / 5.0 * 2.0 - 1.0
				var p := c + d * f
				thread.append(Vector3(p.x * side, p.y, side * (_heart_z(p) + 0.013 * (1.0 - f * f) - 0.002)))
			FK.sweep(FK.s(k, "bone"), thread, [0.0055, 0.0068, 0.0068, 0.0068, 0.0068, 0.0055], BONE.lightened(0.15), 6, 0.4)
	_thorned(k, 0.2, Transform3D(Basis(Vector3.RIGHT, TILT) * Basis(Vector3.BACK, -0.16), Vector3(0, -0.055, 0)), 9, 0.055)


# How far out the heart's face stands there (its steps, near enough: the table and the slope round it).
static func _heart_z(p: Vector2) -> float:
	var far := Vector2(p.x / 0.25, (p.y + 0.01) / 0.22).length()
	return lerpf(0.137, 0.115, smoothstep(0.35, 0.72, far)) - 0.05 * smoothstep(0.66, 0.95, far)


static func _vanish(k: Dictionary) -> void:
	# the imp's head, horns and ears in one skin of violet mist, thinning to a wisp under its chin
	var st := FK.s(k, "ghost")
	var head := func(i: int, j: int) -> Array:
		var v := i / 18.0
		var a := TAU * (j % 22) / 22.0
		var y := lerpf(-0.27, 0.165, pow(v, 0.82))
		var f := (y + 0.27) / 0.435
		var r := 0.175 * sqrt(maxf(1.0 - pow(absf(f - 0.62) / (0.62 if f < 0.62 else 0.38), 1.9 if f < 0.62 else 2.2), 0.0))
		var drift := 0.05 * pow(1.0 - f, 2.0)   # (the wisp trails off to one side)
		var d := Vector3(cos(a), 0, sin(a))
		var p := Vector3(d.x * r * 1.05 + sin(f * 7.0) * drift, y, d.z * r * 0.9 + cos(f * 6.0) * drift * 0.7)
		if d.z > 0.0:   # (cheeks, brow, and a chin to a point)
			p.z += 0.02 * exp(-pow((y + 0.0) / 0.05, 2.0)) * exp(-pow((absf(p.x) - 0.075) / 0.05, 2.0))
			p.z -= 0.022 * exp(-pow((y - 0.045) / 0.035, 2.0)) * exp(-pow((absf(p.x) - 0.065) / 0.04, 2.0))
		return [p, Color(1, 1, 1, smoothstep(0.0, 0.5, f)), Vector2(float(j) / 22.0, f)]
	FK.sheet(st, 18, 22, head, true)
	for sx: float in [-1.0, 1.0]:
		var line := []
		var radii := []
		for i in 11:
			var f := i / 10.0
			line.append(Vector3(sx * (0.085 + 0.125 * sin(f * 1.9) - 0.02 * f), 0.105 + 0.185 * f, 0.02 - 0.02 * f))
			radii.append(maxf(0.042 * pow(1.0 - f, 0.8), 0.001))
		FK.sweep(st, line, radii, Color(1, 1, 1, 1), 9)
		# the ears: long, cupped, swept back
		var ear := []
		var er := []
		for i in 7:
			var f := i / 6.0
			ear.append(Vector3(sx * (0.15 + 0.14 * f), 0.03 + 0.075 * f * f + 0.01 * f, -0.01 - 0.05 * f))
			er.append(Vector2(0.014 * (1.0 - f * 0.7), maxf(0.042 * sin(PI * minf(0.25 + f * 0.75, 1.0)), 0.001)))
		FK.sweep(st, ear, er, Color(1, 1, 1, 0.95), 8, 0.0, Vector3(0, 0, 1))
	# its eyes and its grin are what is left of it
	for back: float in [1.0, -1.0]:   # (the same face behind: it turns, and is never without one)
		if back < 0.0:
			break
		for sx: float in [-1.0, 1.0]:
			var eye := [Vector2(-0.052, 0.036), Vector2(-0.02, 0.012), Vector2(0.034, -0.014), Vector2(0.03, -0.034), Vector2(-0.004, -0.036), Vector2(-0.036, -0.012)]
			_shaped_stone(FK.s(k, "flame"), eye.map(func(p): return Vector2(-sx * p.x, p.y)), [[1.0, 0.0], [0.55, 0.012]], Transform3D(Basis(Vector3.UP, sx * 0.4), Vector3(sx * 0.068, 0.028, 0.146)), Color(1, 1, 1, 1.0))
		var grin := []
		var gr := []
		for i in 9:
			var x := lerpf(-0.07, 0.07, i / 8.0)
			grin.append(Vector3(x, -0.052 + 5.5 * x * x, 0.132 - 5.0 * x * x))
			gr.append(Vector2(0.004 + 0.0075 * sin(PI * i / 8.0), 0.004))
		FK.sweep(FK.s(k, "flame"), grin, gr, Color(1, 1, 1, 0.9), 6, 0.0, Vector3.UP)
	# what is left of the ring it stood in, in dashes
	var at := Transform3D(Basis(Vector3.RIGHT, TILT), Vector3(0, -0.2, 0))
	for i in 9:
		var line := []
		for j in 5:
			var a := TAU * (i + 0.58 * j / 4.0) / 9.0
			line.append(at * (Vector3(cos(a), 0, sin(a)) * 0.215))
		FK.sweep(FK.s(k, "flame"), line, [0.0035, 0.0085, 0.0095, 0.0085, 0.0035], Color(1, 1, 1, 0.55), 6)


# ---------------------------------------------------------------- shaders

# part 0 a cut stone, lit from inside (UV.x metres in from its facet's edge); 1 metal (COLOR); 2 horn and thread (v root to
# tip); 3 a feather (u -1..1 across it, v root to tip; alpha its row); 4 fire and light (alpha 1 white hot, 0 the stone's color)
const SOLID := """
shader_type spatial;
render_mode diffuse_burley;
uniform int part = 0;
uniform vec3 hue : source_color = vec3(1.0, 0.75, 0.1);
varying vec3 lp;
varying vec3 ln;
NOISE
void vertex() { lp = VERTEX; ln = NORMAL; }

// what a look into the stone meets: the facets behind, each throwing back its own share of light (d: which way it looks out)
float shard(vec3 d, float n, float sd) {
	float a = atan(d.x, d.z) * n / 6.28318;
	float w = fwidth(a) + fwidth(d.y) * 3.0;
	float c = floor(a);
	float t = abs(a - c - 0.5) * 2.0;
	float e = d.y * 2.6 + t * 0.55 * (mod(c, 2.0) * 2.0 - 1.0);
	return mix(h3(vec3(c, floor(e) + 9.0, sd)), 0.5, smoothstep(0.35, 1.1, w));
}
// something bright to reflect (there is little outdoors in this game): sky, a dark horizon, a window
float room(vec3 rv, float blur) {
	float up = smoothstep(-0.15 - blur, 0.55 + blur, rv.y);
	float hor = exp(-pow(abs((rv.y - 0.02) / (0.16 + blur)), 2.0));
	float az = atan(rv.x, rv.z);
	float win = exp(-pow(abs((az + 0.75) / (0.16 + blur * 0.8)), 2.0)) * smoothstep(-0.1, 0.25, rv.y);
	win += 0.6 * exp(-pow(abs((az - 1.9) / (0.22 + blur * 0.8)), 2.0)) * smoothstep(-0.1, 0.25, rv.y);
	return mix(0.42, 1.0, up) - 0.34 * hor + 0.55 * win;
}

void fragment() {
	vec3 to_eye = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 col = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2));
	if (part == 0) {
		mat3 m = mat3(MODEL_MATRIX);
		vec3 e = normalize(transpose(m) * to_eye);                 // (from the stone to the eye, as the stone lies)
		vec3 n = normalize(ln);
		vec3 d = refract(-e, n, 0.55);
		vec3 hit = normalize(lp / 0.2 + d * 1.35);
		float s1 = shard(hit, 9.0, 1.0 + floor(UV2.y * 3.0));
		float s2 = shard(normalize(reflect(d, hit) + hit * 0.2), 7.0, 5.0);
		float s = 0.58 * s1 + 0.42 * s2;
		float near = length(cross(lp, d)) / 0.16;                   // (how close to its middle the look goes: the light in it sits there)
		float lit = exp(-near * near * 1.7) * (0.9 + 0.1 * sin(TIME * 2.3));
		vec3 deep = hue * hue * hue * 0.3 + hue * hue * 0.06 + hue * 0.03;
		vec3 pale = mix(hue, vec3(1.0), 0.3);
		float face = dot(n, normalize(vec3(0.35, 0.8, 0.45)));      // (each facet its own share of the sky, turning with it)
		vec3 c = mix(deep, hue * 0.95, smoothstep(0.32, 0.92, s + 0.16 * face));
		c = mix(c, pale * 1.7, smoothstep(0.74, 0.88, s) * 0.8);
		c += hue * lit * 0.42;
		vec3 hot = hue * 1.3 + vec3(0.95, 0.55, 0.12) * max(hue.r, max(hue.g, hue.b));
		c = mix(c, hot * (0.75 + 0.5 * s), clamp(1.0 - COLOR.r, 0.0, 1.0));   // (a flame's foot: COLOR.r under 1)
		float fw = fwidth(UV.x);
		float rim = (1.0 - smoothstep(0.0004, 0.0012 + fw * 0.8, UV.x)) * (1.0 - smoothstep(0.001, 0.004, fw));   // (its edges, polished)
		c += pale * rim * 0.2;
		float sky = max(room(normalize(rv), 0.06) - 0.75, 0.0);
		c += vec3(1.0, 0.98, 0.95) * (sky * (0.12 + 0.6 * fres) + fres * 0.05);
		ALBEDO = hue * hue * 0.12;
		EMISSION = c;
		ROUGHNESS = 0.12;
		SPECULAR = 0.2;
	} else if (part == 1) {
		float dark = 1.0 - smoothstep(0.03, 0.2, max(col.r, max(col.g, col.b)));   // (iron: hammered, black in its pits)
		float ham = n3(lp * 95.0) * 0.6 + n3(lp * 210.0) * 0.4;
		vec3 r = normalize(rv + (ham - 0.5) * vec3(0.5, 0.7, 0.5) * mix(0.18, 0.6, dark));
		float rm = room(r, mix(0.1, 0.3, dark));
		col *= mix(mix(0.55, 1.35, rm), 0.45 + 1.1 * rm * ham, dark);
		col += (rm - 0.6) * mix(vec3(0.16, 0.12, 0.05), vec3(0.05), dark);
		ALBEDO = max(col, vec3(0.0));
		EMISSION = max(col, vec3(0.0)) * mix(0.5, 0.35, dark) + hue * fres * mix(0.12, 0.35, dark);   // (a little light of its own: it is seen at night)
		METALLIC = 0.35;
		ROUGHNESS = mix(0.26, 0.5, dark);
		SPECULAR = 0.6;
	} else if (part == 2) {
		float ring = fract(UV.y * 9.0 + 0.25 * n3(lp * 40.0));
		float see = 1.0 - smoothstep(0.1, 0.4, fwidth(UV.y * 9.0));
		float grow = (smoothstep(0.0, 0.12, ring) * (1.0 - smoothstep(0.7, 1.0, ring)) * see + 0.6 * (1.0 - see)) * (1.0 - UV.y) + UV.y;
		float fib = n3(vec3(UV.x * 60.0, UV.y * 6.0, 3.0));
		col *= mix(0.6, 1.08, grow) * (0.88 + 0.2 * fib);
		ALBEDO = col;
		EMISSION = col * 0.22 + hue * fres * 0.4;
		ROUGHNESS = 0.42;
		SPECULAR = 0.5;
	} else if (part == 3) {
		float x = UV.x;
		float w = fwidth(UV.y * 26.0 + abs(x) * 7.0);
		float barb = abs(fract(UV.y * 26.0 - abs(x) * 7.0) - 0.5) * 2.0;
		barb = mix(0.5, smoothstep(0.0, 0.7, barb), 1.0 - smoothstep(0.25, 0.8, w));
		float shaft = 1.0 - smoothstep(0.05, 0.1 + fwidth(x), abs(x));
		float edge = smoothstep(0.55, 1.0, abs(x));
		vec3 gold = vec3(1.0, 0.68, 0.24);
		vec3 c = col * mix(0.72, 1.0, barb) * mix(0.8, 1.0, smoothstep(0.0, 0.45, UV.y));
		c = mix(c, c * gold, smoothstep(0.62, 1.0, UV.y) * 0.75 * (1.0 - COLOR.a * 0.4));   // (dipped in gold at the tips)
		c = mix(c, vec3(1.0, 0.93, 0.76), shaft * 0.5) * (1.0 - 0.3 * edge);
		ALBEDO = c;
		EMISSION = c * vec3(0.62, 0.56, 0.46) + hue * fres * 0.25;
		ROUGHNESS = 0.7;
		SPECULAR = 0.3;
	} else {
		float heat = COLOR.a * (0.9 + 0.2 * (n3(vec3(lp.xz * 22.0, lp.y * 14.0 - TIME * 1.6)) - 0.5));
		vec3 warm = mix(hue, vec3(1.0, 0.85, 0.5) * max(hue.r, max(hue.g, hue.b)) + hue * 0.3, 0.45);
		vec3 c = mix(hue * 1.5, warm * 2.0, smoothstep(0.1, 0.65, heat));
		c = mix(c, vec3(1.35) + hue * 0.75, smoothstep(0.62, 1.0, heat));
		c *= 0.72 + 0.42 * clamp(dot(normalize(ln), normalize(vec3(0.35, 0.8, 0.45))) + 0.35, 0.0, 1.0);
		ALBEDO = hue * 0.3;
		EMISSION = c;
		ROUGHNESS = 0.4;
	}
}
"""

# The imp: clear in the middle, bright where its skin turns away, coming and going in bands that drift up it.
const GHOST := """
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, diffuse_burley, shadows_disabled;
uniform vec3 hue : source_color = vec3(0.35, 0.1, 0.9);
varying vec3 lp;
NOISE
void vertex() { lp = VERTEX; }
void fragment() {
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - face, 1.6);
	float mist = n3(vec3(lp.x * 13.0, lp.y * 9.0 - TIME * 0.35, lp.z * 13.0)) * 0.6 + n3(vec3(lp.x * 31.0, lp.y * 22.0 - TIME * 0.6, lp.z * 31.0)) * 0.4;
	float band = smoothstep(0.35, 0.75, mist);
	vec3 pale = mix(hue, vec3(1.0), 0.55);
	vec3 c = hue * (0.75 + 0.7 * band) + pale * rim * 1.7;
	ALBEDO = hue * 0.3;
	EMISSION = c;
	ALPHA = clamp((0.5 + 0.32 * band + 0.6 * rim) * COLOR.a, 0.0, 1.0);
	ROUGHNESS = 0.5;
}
"""

# The light behind it: always facing you, faint from near by, stronger from far off, where the shape itself is a few dots.
const SHINE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 hue : source_color = vec3(1.0, 0.75, 0.1);
varying float far;
void vertex() {
	vec4 c = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	far = smoothstep(4.0, 18.0, -c.z);
	POSITION = PROJECTION_MATRIX * (c + vec4(VERTEX.xy * length(MODEL_MATRIX[0].xyz), 0.0, 0.0));
}
void fragment() {
	float r = length(UV);
	float glow = pow(max(1.0 - r, 0.0), 2.0) * 1.4;
	ALBEDO = hue * min(glow, 1.0) * mix(0.2, 1.0, far);
}
"""
