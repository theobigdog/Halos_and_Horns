# A waterfall (Ted, Dec 2: "water fall(s)" for the lake and river lands; queued with the rainbow, built Dec 8).
# A "building" kind (HollowBuildings.WATERFALLS), placed, turned and resized in Creative like the trees:
#   a rock cliff 6 m high with a notch at the top, a stream running to its lip, a curtain of water falling clear of
#   the face into a round pool (wading depth: no collision, you walk through it), mist rising off the pool that
#   shows a little rainbow when the sun is behind you, and a loop of rushing water.
# There is room to stand BETWEEN the cliff and the falling water (a shallow alcove under the lip): a hiding place,
#   walked into from either side.
# Looks ("look" 0..3): clear water, glacier blue, heavenly (pale gold, glowing a little), and lava (a lavafall:
#   looks only, nobody is hurt; the mist is smoke and the rock basalt).
# Front is +z (the pool); the cliff's back is at z = -2.6. Everything is built once per look and cached.
# No particles and no instance uniforms: the water, the pool and the mist move in their shaders from TIME.
extends RefCounted

const Sfx = preload("res://scripts/sfx.gd")
const FoamBank = preload("res://scripts/foam_bank.gd")
const F16 = preload("res://scripts/finish2_b16.gd")   # (Dec 24: the rock)

const KINDS := {"waterfall": "Waterfall"}
const LOOKS := ["Clear water", "Glacier", "Heavenly", "Lava"]
const H := 6.0            # cliff height
const HALF_W := 2.8       # cliff half width
const BACK := -2.6        # the cliff's back face
const LIP := 0.05         # where the water leaves the lip (z)
const LIP_Y := H - 0.28   # ...and at what height
const POUR := 1.0         # half the width of the notch the water pours through
const POOL_R := 2.7       # the pool's radius
const POOL_Z := 1.75      # the pool's middle (z)
const OUT_SPEED := 1.7    # how fast the water leaves the lip (m/s, forward)
# The stream's surface. The falling sheet starts back ON the stream (RUN metres before the lip, just over its surface)
# and fades in there as the stream fades out, then bends over the lip along the same path the water takes (level at
# the lip, so the turn has no corner): Ted, Dec 10 (T16), there was a gap between the stream and the fall.
const WATER_Y := LIP_Y + 0.02
const RUN := 0.5
const RUN_T := 0.08       # how much of the sheet's UV.y the run-up takes (it runs -RUN_T..0, the fall 0..1)

# per look: [deep, light, foam, glow, rock dark, rock light, moss]
const PALETTE := [
	[Color(0.14, 0.34, 0.45), Color(0.55, 0.78, 0.86), Color(0.95, 0.98, 1.0), 0.0,
		Color(0.32, 0.3, 0.29), Color(0.55, 0.52, 0.48), Color(0.3, 0.44, 0.2)],
	[Color(0.12, 0.48, 0.55), Color(0.6, 0.9, 0.9), Color(0.94, 1.0, 1.0), 0.0,
		Color(0.4, 0.42, 0.46), Color(0.66, 0.68, 0.72), Color(0.42, 0.5, 0.42)],
	[Color(0.36, 0.56, 0.84), Color(0.78, 0.88, 0.97), Color(1.0, 0.98, 0.9), 0.3,
		Color(0.74, 0.71, 0.64), Color(0.93, 0.9, 0.83), Color(0.62, 0.7, 0.42)],
	[Color(0.55, 0.06, 0.02), Color(1.0, 0.42, 0.06), Color(1.0, 0.86, 0.38), 1.6,
		Color(0.09, 0.08, 0.09), Color(0.22, 0.19, 0.19), Color(0.3, 0.12, 0.06)],
]

# Foam where the water lands (Dec 21, foam_bank.gd): low and only round that spot. None on the lava.
const FOAM := Vector3(3.1, 0.15, 2.1)

static var _cache := {}
static var _foam := {}    # "look|low" -> parts
static var _sounds := {}


static func size(_kind := "waterfall") -> Vector3:
	return Vector3(HALF_W * 2.0, H + 0.45, POOL_Z + POOL_R - BACK)


# Where the falling water is at height y (its front face, z), as it falls from the lip.
static func fall_z(y: float) -> float:
	var t := sqrt(maxf(WATER_Y - y, 0.0) * 2.0 / 9.8)
	return LIP + OUT_SPEED * t


static func make(_kind := "waterfall", look := 0) -> Node3D:
	look = clampi(look, 0, LOOKS.size() - 1)
	if not _cache.has(look):
		_cache[look] = _build(look)
	var parts: Dictionary = _cache[look]
	var root := Node3D.new()
	root.name = "Waterfall"
	for key in ["Rock", "Stream", "Fall", "FallFront", "Pool", "Mist"]:
		var mi := MeshInstance3D.new()
		mi.name = key
		mi.mesh = parts[key]
		if key in ["Stream", "Fall", "FallFront", "Pool", "Mist"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_meta("no_collide", true)
		root.add_child(mi)
	root.get_node("Mist").set_meta("no_collide", true)
	if look != 3:
		var q: int = mini(int(load("res://scripts/graphics.gd").quality), 1)
		var fk := "%d|%d" % [look, q]
		if not _foam.has(fk):
			_foam[fk] = FoamBank.parts("foam_falls", FOAM, [Color.WHITE, Color(0.95, 1.0, 1.0), Color(1.0, 0.975, 0.92)][look], q)
		for part: Array in _foam[fk]:
			var fm := MeshInstance3D.new()
			fm.name = "Foam" if part == _foam[fk][0] else "FoamBubbles"
			fm.mesh = part[0]
			fm.material_override = part[1]
			fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fm.position = Vector3(0, 0.05, fall_z(0.0) + 0.12)
			fm.set_meta("no_collide", true)
			root.add_child(fm)
	# what you bump into: the cliff, in blocks, leaving the alcove under the lip and the pool open
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	var side := HALF_W - POUR
	for b in [
			[Vector3(-POUR - side * 0.5, H * 0.5, BACK * 0.5), Vector3(side, H, -BACK)],     # left
			[Vector3(POUR + side * 0.5, H * 0.5, BACK * 0.5), Vector3(side, H, -BACK)],      # right
			[Vector3(0, H * 0.5, (BACK - 0.85) * 0.5), Vector3(POUR * 2.0, H, -BACK - 0.85)],   # behind the alcove
			[Vector3(0, (2.45 + LIP_Y) * 0.5, -0.425), Vector3(POUR * 2.0, LIP_Y - 2.45, 0.85)]]:   # the lip over it
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = b[1]
		cs.shape = box
		cs.position = b[0]
		body.add_child(cs)
	# the sound of it (a loop of rushing water; a deep rumble for lava)
	var asp := AudioStreamPlayer3D.new()
	asp.name = "Rush"
	asp.stream = _rush(look == 3)
	asp.bus = Sfx.BUS
	asp.volume_db = -9.0
	asp.unit_size = 6.0
	asp.max_distance = 34.0
	asp.position = Vector3(0, 1.2, fall_z(0.0))
	asp.autoplay = true
	root.add_child(asp)
	return root


# ---------------------------------------------------------------- building it

static func _build(look: int) -> Dictionary:
	var pal: Array = PALETTE[look]
	var out := {}
	out["Rock"] = _rock_mesh(look, pal)
	out["Stream"] = _stream_mesh(_water_mat(look, 0))
	var fall := _fall_mesh(0.0)
	fall.surface_set_material(0, _water_mat(look, 1))
	out["Fall"] = fall
	var front := _fall_mesh(0.07)
	front.surface_set_material(0, _water_mat(look, 2))
	out["FallFront"] = front
	out["Pool"] = _pool_mesh(_water_mat(look, 3))
	out["Mist"] = _mist_mesh(look)
	return out


# The cliff: lumpy rock in four stacks (left, right, the back of the alcove, the lip over it), plus a ring of low
# stones round the pool. Shaped with seeded noise, so it is the same on every screen.
static func _rock_mesh(look: int, pal: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv(Vector2.ZERO)
	st.set_uv2(Vector2.ZERO)
	var noise := FastNoiseLite.new()
	noise.seed = 7 + look
	noise.frequency = 0.9
	noise.fractal_octaves = 3
	# (Dec 24: ledges of split rock and boulders with flat broken faces, in finish2_b16.gd's rock; it was one smooth lump in a
	# texture that looked like scales)
	var c := Vector3(0, (H + 0.45) * 0.5, BACK * 0.5)   # (the banks stand 0.45 m over the water)
	var r := Vector3(HALF_W, (H + 0.45) * 0.5, -BACK * 0.5)
	F16.cliff(st, c, r, func(way: Vector3) -> Vector3: return _cliff_at(way.normalized(), c, r, noise),
			func(p: Vector3, id: int) -> Color: return _rock_colour(p, c + Vector3(0, -1.0, 0), pal, noise, id),
			func(p: Vector3) -> float: return 0.3 if absf(p.x) < POUR * 1.45 and p.y > 2.3 and p.z > -1.2 else (0.08 if absf(p.x) < POUR * 1.3 and p.y > LIP_Y - 0.4 else 1.0))
	# a few boulders fallen at its foot, breaking up the outline
	for b in [[Vector3(-HALF_W + 0.2, 0.0, 0.15), Vector3(0.75, 0.6, 0.65), 11], [Vector3(HALF_W - 0.35, 0.0, 0.25), Vector3(0.6, 0.45, 0.55), 12],
			[Vector3(-HALF_W - 0.1, 0.0, -1.6), Vector3(0.55, 1.1, 0.7), 13], [Vector3(HALF_W + 0.05, 0.0, -0.9), Vector3(0.5, 1.4, 0.8), 14]]:
		_boulder(st, noise, b[0], b[1], int(b[2]), pal, 17, 0.09)
	# stones round the front of the pool (low: you step over them)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31 + look
	for i in 15:
		var a := lerpf(-0.18, PI + 0.18, float(i) / 14.0)
		var rr := POOL_R + rng.randf_range(0.05, 0.3)
		var bc := Vector3(cos(a) * rr, 0.05, POOL_Z + sin(a) * rr)
		if bc.z < 0.2:
			continue
		var s := rng.randf_range(0.28, 0.48)
		_boulder(st, noise, bc, Vector3(s, s * 0.5, s * rng.randf_range(0.6, 0.95)), 100 + i, pal, 22, 0.2)
	st.index()
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, _rock_mat(look))
	return mesh


static func _rock_mat(look: int) -> Material:   # (map_cache.gd asks for it by its look)
	return F16.material("n_rock", PALETTE[look][6])


# The cliff's skin, `d` out from its middle: ONE mass of rock (a rounded box pushed about by noise, with layers of strata), the
# channel cut down into its top where the water runs, and the alcove pushed into its face under the lip.
static func _cliff_at(d: Vector3, c: Vector3, r: Vector3, noise: FastNoiseLite) -> Vector3:
	var e := pow(pow(absf(d.x), 5.0) + pow(absf(d.y), 5.0) + pow(absf(d.z), 5.0), 1.0 / 5.0)
	var p := c + Vector3(d.x * r.x, d.y * r.y, d.z * r.z) / e
	# crags and strata (a little deeper on the sides than the top, so the top stays walkable)
	var n1 := noise.get_noise_3d(p.x * 0.55, p.y * 0.55, p.z * 0.55)
	var n2 := noise.get_noise_3d(p.x * 1.6 + 20.0, p.y * 1.6, p.z * 1.6)
	var push := (0.3 * n1 + 0.1 * n2 - 0.05) * (1.0 - 0.6 * smoothstep(0.6, 0.95, d.y))
	var out := Vector3(d.x, 0.15 * d.y, d.z).normalized()
	p += out * push
	# the channel along the top where the water runs
	var ch := 1.0 - smoothstep(POUR * 0.85, POUR * 1.25, absf(p.x))
	if d.y > 0.0 and p.y > LIP_Y - 1.0 and p.z > BACK + 0.35:
		p.y = lerpf(p.y, LIP_Y - 0.13, ch)   # (a square lip: the rounded edge would dip under the water)
	# the alcove under the lip
	var front := smoothstep(-0.6, -0.2, p.z - c.z - r.z * 0.4)
	var al := (1.0 - smoothstep(POUR * 0.7, POUR * 1.0, absf(p.x))) * (1.0 - smoothstep(2.2, 2.55, p.y)) * front
	p.z -= 0.9 * al
	p.y = maxf(p.y, 0.0)
	return p


# One rock, sat on the ground: mossy where it faces up, darker and wet near the falling water.
static func _boulder(st: SurfaceTool, noise: FastNoiseLite, c: Vector3, r: Vector3, seed: int, pal: Array, faces: int, worn: float) -> void:
	var bas := Basis(Vector3.UP, seed * 1.7)
	var turned := bas * Vector3(r.x, 0, 0)
	if absf(turned.z) > absf(turned.x):      # (it keeps to the ground it always covered)
		r = Vector3(r.z, r.y, r.x)
	F16.boulder(st, c, r * 1.08, bas, func(p: Vector3, _f: int) -> Color: return _rock_colour(c + bas * (p * r), c, pal, noise, seed), seed, faces, Vector2(2.0, float(seed % 10) / 10.0), worn, 0.0)


# (alpha under 1: moss. id: a stone's own number)
static func _rock_colour(p: Vector3, c: Vector3, pal: Array, noise: FastNoiseLite, id := 0) -> Color:
	var v := noise.get_noise_3d(p.x * 2.3, p.y * 2.3, p.z * 2.3) * 0.5 + 0.5
	var col: Color = (pal[4] as Color).lerp(pal[5], clampf(v * 0.7 + 0.45 * F16._at_rand(Vector2(id, 21), 5), 0.0, 1.0)).lightened(0.12)
	var up := (p - c).normalized().y
	var moss := smoothstep(0.35, 0.8, up) * smoothstep(0.3, 0.6, noise.get_noise_3d(p.x * 1.4 + 9.0, p.y, p.z * 1.4) * 0.5 + 0.5)
	# wet: darker beside and under the water
	var wet := (1.0 - smoothstep(POUR - 0.2, POUR + 0.7, absf(p.x))) * smoothstep(-1.2, 0.2, p.z)
	wet = maxf(wet, (1.0 - smoothstep(0.0, 0.5, p.y)) * smoothstep(0.0, 1.0, p.z))
	col = col.darkened(0.4 * wet)
	col.a = 1.0 - 0.85 * moss
	return col


# The stream on top, running from the back to the lip.
static func _stream_mesh(mat: ShaderMaterial) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y := WATER_Y
	var z0 := BACK + 0.3
	var quad := [Vector3(-POUR * 0.85, y, z0), Vector3(POUR * 0.85, y, z0), Vector3(POUR, y, LIP), Vector3(-POUR, y, LIP)]
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for k in [0, 1, 2, 0, 2, 3]:
		st.set_uv(uvs[k])
		st.set_normal(Vector3.UP)
		st.add_vertex(quad[k])
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


# The falling curtain: a ribbon along the water's path from the lip to the pool, widening as it falls.
# UV.x across (0..1), UV.y down the fall (0 at the lip, 1 in the pool). `out` pushes a second layer forward.
# Its rows: three on the run-up (on the stream, before the lip), then down the fall spaced by distance along the
# water's path, close together over the lip (the bend there is about 0.3 m round) and wider apart lower down.
static func _fall_mesh(out: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := 10
	var lift := 0.004   # (just over the stream's surface)
	# the path: [y, z, t] finely, then picked out by distance along it
	var fine := []
	var n := 400
	for i in n + 1:
		var y := lerpf(WATER_Y + lift, 0.02, pow(float(i) / n, 2.0))
		fine.append(Vector3(y, LIP + OUT_SPEED * sqrt((WATER_Y + lift - y) * 2.0 / 9.8), (WATER_Y + lift - y) / (WATER_Y + lift - 0.02)))
	var dist := [0.0]
	for i in n:
		dist.append(float(dist[-1]) + Vector2(fine[i].x, fine[i].y).distance_to(Vector2(fine[i + 1].x, fine[i + 1].y)))
	var length: float = dist[-1]
	var path := []   # [y, z, t]
	for i in 3:
		var k := float(i) / 3.0
		path.append(Vector3(WATER_Y + lift, LIP - RUN * (1.0 - k), -RUN_T * (1.0 - k)))
	var rows := 34
	var at := 0
	for i in rows + 1:
		var want := length * pow(float(i) / rows, 1.6)
		while at < n - 1 and float(dist[at + 1]) < want:
			at += 1
		var f := clampf((want - float(dist[at])) / maxf(float(dist[at + 1]) - float(dist[at]), 1e-6), 0.0, 1.0)
		path.append((fine[at] as Vector3).lerp(fine[at + 1], f))
	var grid := []
	for pv: Vector3 in path:
		var t := maxf(pv.z, 0.0)
		var y := pv.x
		# the front layer stands off the sheet only once the water has fallen clear of the lip
		var o := out * smoothstep(0.0, 0.12, t)
		var z := pv.y + o
		var w := POUR * (0.97 + 0.23 * t) + o * 0.5
		var bow := 0.08 * smoothstep(0.0, 0.15, t)
		var row := []
		for j in cols + 1:
			var u := float(j) / cols
			var x := lerpf(-w, w, u)
			# (the sheet bows a little: fuller in the middle, from a little below the lip)
			row.append([Vector3(x, y, z + bow * (1.0 - pow(2.0 * u - 1.0, 2.0))), Vector2(u, pv.z)])
		grid.append(row)
	var rows_all := grid.size() - 1
	for i in rows_all:
		for j in cols:
			var q := [grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]]
			for k in [0, 2, 1, 0, 3, 2]:
				st.set_uv(q[k][1])
				st.add_vertex(q[k][0])
	st.generate_normals()
	return st.commit()


# The pool: a disc of water a few centimetres over the ground.
static func _pool_mesh(mat: ShaderMaterial) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 40
	var c := Vector3(0, 0.045, POOL_Z)
	for i in seg:
		var a0 := TAU * float(i) / seg
		var a1 := TAU * float(i + 1) / seg
		var p0 := c + Vector3(cos(a0), 0, sin(a0)) * POOL_R
		var p1 := c + Vector3(cos(a1), 0, sin(a1)) * POOL_R
		for p in [c, p0, p1]:
			var pv: Vector3 = p
			st.set_uv(Vector2(pv.x, pv.z - POOL_Z) / POOL_R)
			st.set_normal(Vector3.UP)
			st.add_vertex(pv)
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


# Mist: quads round the foot of the fall, each turned to face the camera and drifting up in the shader.
# (One mesh, many quads; UV2.x is each quad's own number for its timing, UV2.y its size.)
static func _mist_mesh(look: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 501
	var foot := Vector3(0, 0.1, fall_z(0.0))
	for i in 26:
		var c := foot + Vector3(rng.randf_range(-POUR * 1.2, POUR * 1.2), rng.randf_range(0.0, 0.6), rng.randf_range(-0.4, 0.9))
		var s := rng.randf_range(0.7, 1.3)
		var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
		for k in [0, 2, 1, 0, 3, 2]:
			var cv: Vector2 = corners[k]
			st.set_uv(cv * 0.5 + Vector2(0.5, 0.5))
			st.set_uv2(Vector2(float(i), s))
			st.set_normal(Vector3.UP)
			st.add_vertex(c)   # (every corner at the middle; the shader spreads them out facing the camera)
	var mesh := st.commit()
	mesh.surface_set_material(0, _water_mat(look, 4))
	mesh.custom_aabb = AABB(foot - Vector3(4, 1, 4), Vector3(8, 6, 8))
	return mesh


static func _lin(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


static var _shaders := {}
static var _mats := {}


static func _shader(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
		_shaders[key] = sh
	return _shaders[key]


# part: 0 the stream on top, 1 the curtain, 2 its front layer (streaks and foam only), 3 the pool, 4 the mist
static func _water_mat(look: int, part: int) -> ShaderMaterial:
	if not _mats.has([look, part]):
		_mats[[look, part]] = _make_mat(look, part)
	return _mats[[look, part]]


static func _make_mat(look: int, part: int) -> ShaderMaterial:
	var pal: Array = PALETTE[look]
	var m := ShaderMaterial.new()
	if part == 4:
		m.shader = _shader("mist", MIST_SHADER)
		m.set_shader_parameter("tint", _lin(Color(0.25, 0.2, 0.2) if look == 3 else (pal[2] as Color)))
		m.set_shader_parameter("smoke", 1.0 if look == 3 else 0.0)
		m.set_shader_parameter("bow", 0.0 if look == 3 else 1.0)
		return m
	m.shader = _shader("pool" if part == 3 else "fall", POOL_SHADER if part == 3 else FALL_SHADER)
	m.set_shader_parameter("deep", _lin(pal[0]))
	m.set_shader_parameter("light", _lin(pal[1]))
	m.set_shader_parameter("foam", _lin(pal[2]))
	m.set_shader_parameter("glow", float(pal[3]))
	if part != 3:
		m.set_shader_parameter("layer", part)
		m.set_shader_parameter("speed", 0.45 if part == 0 else (1.1 if part == 1 else 1.5))
		m.set_shader_parameter("lava", 1.0 if look == 3 else 0.0)
		m.set_shader_parameter("runup", RUN_T)
		m.set_shader_parameter("fade_from", 1.0 - RUN / (LIP - BACK - 0.3) if part == 0 else 2.0)
	else:
		m.set_shader_parameter("foot", Vector2(0, fall_z(0.0) - POOL_Z) / POOL_R)
		m.set_shader_parameter("lava", 1.0 if look == 3 else 0.0)
	m.render_priority = part
	return m


# Colours come in as seen; each shader turns them linear once (pow 2.2) at the end.
const _NOISE := """
float hh(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hh(i), hh(i + vec2(1.0, 0.0)), f.x), mix(hh(i + vec2(0.0, 1.0)), hh(i + vec2(1.0, 1.0)), f.x), f.y);
}
"""

const FALL_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform vec3 deep;
uniform vec3 light;
uniform vec3 foam;
uniform float glow = 0.0;
uniform float lava = 0.0;
uniform int layer = 1;       // 0 the stream on top, 1 the curtain, 2 its front layer
uniform float speed = 1.0;
uniform float runup = 0.08;      // the curtain: UV.y below 0 is its run-up on the stream, fading in toward the lip
uniform float fade_from = 2.0;   // the stream: it fades out from here (UV.y) to its end at the lip, under the curtain
""" + _NOISE + """
void fragment() {
	vec2 uv = UV;
	float t = TIME * speed;
	// streaks running down: noise stretched along the fall, moving faster lower down (the water speeds up); on the
	// run-up (UV.y < 0) the same streaks, level, as the stream slides toward the lip
	float down = uv.y > 0.0 ? uv.y * uv.y * 2.5 + uv.y : uv.y;
	float s1 = vn(vec2(uv.x * 16.0, down * 3.0 - t * 3.2));
	float s2 = vn(vec2(uv.x * 37.0 + 5.0, down * 6.0 - t * 4.6));
	float streak = s1 * 0.6 + s2 * 0.4;
	float edge = min(uv.x, 1.0 - uv.x);
	float ragged = smoothstep(0.0, 0.06 + 0.05 * vn(vec2(uv.y * 9.0 - t * 2.0, 3.0)), edge);
	vec3 col = mix(deep, light, smoothstep(0.25, 0.85, streak));
	float white = smoothstep(0.62, 0.9, streak) * 0.6;
	white += smoothstep(0.7, 1.0, uv.y) * (0.5 + 0.5 * s2);          // churned white where it hits the pool
	// over the lip the water is a smooth glassy tongue; it starts to break up white a little way down
	white += smoothstep(0.015, 0.07, uv.y) * (1.0 - smoothstep(0.07, 0.2, uv.y)) * 0.3 * (0.6 + 0.8 * s1);
	white *= smoothstep(-0.02, 0.03, uv.y) * 0.75 + 0.25;
	white += (1.0 - smoothstep(0.0, 0.12, edge)) * 0.4 * s1;          // thin and broken at the sides
	if (layer == 0) { white = smoothstep(0.7, 0.95, streak) * 0.35; }
	white = clamp(white, 0.0, 1.0);
	col = mix(col, foam, white);
	// the glassy tongue catches the sky as it rolls over
	col = mix(col, light, (1.0 - smoothstep(0.0, 0.06, abs(uv.y - 0.005))) * 0.25);
	float a = (layer == 2) ? white * 0.85 * ragged : (0.62 + 0.3 * streak) * ragged;
	if (layer == 0) { a = 0.8 * ragged; }
	// the stream fades out toward the lip as the curtain fades in over it
	float fade = (layer == 0) ? 1.0 - smoothstep(fade_from, 1.0, uv.y) : smoothstep(-runup, 0.0, uv.y);
	if (lava > 0.5) {
		// a lavafall: dark crust in the streaks, the hot stuff showing between
		float crust = smoothstep(0.55, 0.8, vn(vec2(uv.x * 9.0, down * 2.0 - t * 1.6)));
		col = mix(col, vec3(0.12, 0.05, 0.04), crust * 0.75);
		a = (layer == 2) ? a * 0.6 : max(a, 0.92 * ragged);
	}
	a *= fade;
	col = pow(max(col, vec3(0.0)), vec3(2.2));
	ALBEDO = col;
	EMISSION = col * glow * (lava > 0.5 ? (0.6 + 0.6 * streak) : 1.0);
	ALPHA = clamp(a, 0.0, 1.0);
	ROUGHNESS = 0.08 + white * 0.5;
	SPECULAR = 0.6;
	NORMAL_MAP = normalize(vec3((s1 - vn(vec2(uv.x * 16.0 + 0.3, down * 3.0 - t * 3.2))) * 3.0, 0.0, 1.0)) * 0.5 + 0.5;
}
"""

const POOL_SHADER := """
shader_type spatial;
render_mode cull_back, depth_draw_never;
uniform vec3 deep;
uniform vec3 light;
uniform vec3 foam;
uniform float glow = 0.0;
uniform float lava = 0.0;
uniform vec2 foot;           // where the water lands, in the pool's own -1..1
""" + _NOISE + """
void fragment() {
	vec2 p = UV;
	float r = length(p);
	float d = length(p - foot);
	// rings running out from where the water lands, broken up by noise; foam churning round that spot
	float ring = sin(d * 26.0 - TIME * 5.0) * 0.5 + 0.5;
	ring *= (1.0 - smoothstep(0.1, 0.9, d)) * (0.6 + 0.4 * vn(p * 7.0 + TIME * 0.4));
	float churn = (1.0 - smoothstep(0.08, 0.45, d)) * smoothstep(0.35, 0.75, vn(p * 9.0 - vec2(0.0, TIME * 1.3)));
	float lap = (smoothstep(0.88, 0.98, r)) * (0.5 + 0.5 * vn(vec2(atan(p.y, p.x) * 6.0, TIME * 0.6)));
	vec3 col = mix(light, deep, smoothstep(0.05, 0.7, 1.0 - r) * 0.92);
	col = mix(col, light, ring * 0.25);
	col = mix(col, foam, clamp(churn * 0.9 + lap * 0.45, 0.0, 1.0));
	if (lava > 0.5) {
		vec2 w = p * 7.0 + vec2(vn(p * 3.0 + 4.0), vn(p * 3.0 - 2.0)) * 2.5 + vec2(TIME * 0.04, 0.0);
		float cell = vn(w);
		float crust = smoothstep(0.42, 0.5, cell) * (1.0 - smoothstep(0.7, 0.9, cell) * 0.3);
		col = mix(col, vec3(0.1, 0.05, 0.04), crust * 0.9 * smoothstep(0.15, 0.5, d));
	}
	col = pow(max(col, vec3(0.0)), vec3(2.2));
	ALBEDO = col;
	EMISSION = col * glow;
	ALPHA = (lava > 0.5 ? 0.97 : 0.72 + 0.2 * churn) * (1.0 - smoothstep(0.985, 1.0, r));
	ROUGHNESS = 0.05 + churn * 0.4;
	SPECULAR = 0.7;
	vec2 g = vec2(vn(p * 11.0 + TIME * 0.3) - vn(p * 11.0 + vec2(0.4, 0.0) + TIME * 0.3), vn(p * 11.0 + vec2(0.0, 0.4) - TIME * 0.2) - 0.5);
	NORMAL_MAP = normalize(vec3(g * 0.6 + vec2(ring - 0.5) * 0.25, 1.0)) * 0.5 + 0.5;
}
"""

# Mist puffs, each turned to the camera. Premultiplied alpha and no fog (premultiplied sprites pick up fog over
# their whole quad: map_fx's v0.9.6 lesson). The light() pass adds a faint rainbow at about 42 degrees from the
# point opposite the sun, as real spray shows one: it is there only with the sun behind you.
const MIST_SHADER := """
shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, specular_disabled, ambient_light_disabled;
uniform vec3 tint;
uniform float smoke = 0.0;
uniform float bow = 1.0;
varying float fade;
""" + _NOISE + """
void vertex() {
	float id = UV2.x;
	float life = fract(TIME * 0.22 + hh(vec2(id, 3.0)));
	vec2 corner = (UV - 0.5) * 2.0;
	float size = UV2.y * (0.6 + life * 0.9) * (smoke > 0.5 ? 1.4 : 1.0);
	vec3 centre = VERTEX + vec3((hh(vec2(id, 5.0)) - 0.5) * life * 0.8, life * (smoke > 0.5 ? 4.0 : 1.6), (hh(vec2(id, 7.0)) - 0.2) * life * 1.2);
	mat3 to_model = inverse(mat3(MODEL_MATRIX));
	vec3 right = normalize(to_model * INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(to_model * INV_VIEW_MATRIX[1].xyz);
	VERTEX = centre + (right * corner.x + up * corner.y) * size;
	fade = sin(life * 3.14159);
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float puff = (1.0 - smoothstep(0.25, 0.95, r)) * (0.55 + 0.45 * vn(UV * 4.0 + UV2.x * 1.7 + TIME * 0.1));
	float a = puff * fade * (smoke > 0.5 ? 0.26 : 0.16);
	vec3 c = pow(max(tint, vec3(0.0)), vec3(2.2));
	ALBEDO = c * a;
	ALPHA = a;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;   // (the sky's reflection lit each puff's whole square: boxes round the fall)
	EMISSION = c * a * 0.35;   // (its own soft light instead of the ambient, which is per quad too)
}
void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * ALBEDO * 0.35;
	if (LIGHT_IS_DIRECTIONAL && bow > 0.5) {
		float ang = degrees(acos(clamp(dot(VIEW, LIGHT), -1.0, 1.0)));
		vec3 peak = vec3(42.0, 41.1, 40.3);
		vec3 b = exp(-pow(abs((vec3(ang) - peak) / 0.9), vec3(2.0)));
		DIFFUSE_LIGHT += b * LIGHT_COLOR * ATTENUATION * ALPHA * 0.9;
	}
}
"""


# ---------------------------------------------------------------- the sound

# A two-second loop of rushing water: pink-ish noise, low-passed, with a slow surge; the ends crossfaded so it
# loops without a click. The lava's is lower and slower (a deep, bubbling rumble).
static func _rush(lava: bool) -> AudioStreamWAV:
	if _sounds.has(lava):
		return _sounds[lava]
	var rate := 22050
	var n := rate * 2
	var fade := rate / 5
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242 if lava else 2424
	var raw := PackedFloat32Array()
	raw.resize(n + fade)
	var b0 := 0.0
	var b1 := 0.0
	var b2 := 0.0
	var lp := 0.0
	var cut := 0.035 if lava else 0.22
	for i in raw.size():
		var w := rng.randf_range(-1.0, 1.0)
		b0 = 0.99765 * b0 + w * 0.099
		b1 = 0.963 * b1 + w * 0.2965
		b2 = 0.57 * b2 + w * 1.0527
		var pink := (b0 + b1 + b2 + w * 0.1848) * 0.2
		lp += (pink - lp) * cut
		var surge := 0.8 + 0.2 * sin(TAU * float(i) / n * (1.0 if lava else 2.0))
		raw[i] = lp * surge * (2.6 if lava else 1.4)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var v := raw[i]
		if i < fade:
			var k := float(i) / fade
			v = raw[i] * k + raw[n + i] * (1.0 - k)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.data = data
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = n
	_sounds[lava] = s
	return s
