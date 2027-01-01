# A cascade in marble (Dec 23 2026: the map Cloud Nine): a stair split by falling water, the channel that feeds it, the pool it falls into.
#   cascade_stair  five steps on each side of a fall over three rounded lips, between carved cheeks with gilt waves; outer cheeks that
#                  swoop down from a pier with a golden ball to a pier with an urn of flowers. Top y 1.5, back z -1.2, foot z 1.2.
#   cascade_rill   a shallow channel that lies on a terrace and carries the water from one stair to the next.
#   cascade_pool   a half-round basin: a broad rim, a floor of glass tiles, clear water to wade in, water lilies.
#   cascade_pool_slim  the same, only as wide as the fall: the steps on both sides of it lead past the water, not into it (Jan 1 2027, for Cloud Nine).
# The pools' floor lies 3 cm up: paving round one must end under its rim, or it covers the tiles.
# They join: the stair's foot (z 1.2) on the pool's back (z -1.8) or a rill's end; a rill's far end on the next stair's back (z -1.2).
# The fall itself reaches 0.15 m past the stair's foot, into the pool or the rill.
# Looks: white marble and gold, rose marble and rose gold, basalt and lava (looks only: nobody is hurt).
# Shapes in cascade_shapes.gd, shaders in cascade_shaders.gd; marble, gilt and paint are cloud_houses.gd's, so it matches the Pearly Gates.
extends RefCounted

const PG = preload("res://scripts/playground.gd")
const FT = preload("res://scripts/fountains.gd")
const CH = preload("res://scripts/cloud_houses.gd")
const PC = preload("res://scripts/pearly_checkpoint.gd")
const CS = preload("res://scripts/cascade_shapes.gd")
const SH = preload("res://scripts/cascade_shaders.gd")
const Falls = preload("res://scripts/waterfall.gd")

const KINDS := {"cascade_stair": "Marble stair with a waterfall down the middle", "cascade_rill": "Marble water channel", "cascade_pool": "Turquoise pool (half round, wade in)", "cascade_pool_slim": "Turquoise pool (narrow: the steps go past it)"}
const SIZES := {"cascade_stair": Vector3(7.6, 2.5, 2.4), "cascade_rill": Vector3(2.34, 0.1, 2.3), "cascade_pool": Vector3(7.6, 0.5, 3.6), "cascade_pool_slim": Vector3(3.32, 0.5, 3.6)}   # x, y, z in metres; origin = bottom middle, front +z
const _L := ["White marble and gold", "Rose marble and rose gold", "Hellish: basalt and lava"]
const LOOKS := {"cascade_stair": _L, "cascade_rill": _L, "cascade_pool": _L}

const TOP := 1.5                       # one terrace
const LIPS := [-0.62, 0.18, 0.96]       # where the water leaves each lip (z)
const LEVELS := [1.53, 1.03, 0.53]     # the water on each ledge (y)
const FAR := 0.37                      # a drop of h metres carries the water FAR * sqrt(h) forward
const IN := 0.95                       # half the width between the inner cheeks
const RX := 3.8                        # the pool's outline: half an ellipse
const RZ := 3.6
const SLIM := Vector2(1.66, 3.3)        # ...the narrow one's: as wide as the fall, so the steps beside it come down past it

static var _built := {}
static var _mats := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	return LOOKS.get(kind, [])


static func cats(_kind: String) -> Array:
	return ["Heavenly garden", "Plants/landscaping", "Ground"]


# Every material a piece here may use (fx_warmup.gd draws each once behind the menus).
static func materials() -> Array:
	var out := []
	for b in ["marble", "gilt", "paint", "basalt", "run", "run_lava", "pool", "pool_lava", "pool_slim", "pool_slim_lava", "tiles", "tiles_lava"]:
		out.append(material(b))
	return out


static func material(bucket: String) -> Material:
	if bucket in ["marble", "gilt", "paint"]:
		return CH.material(bucket)
	if bucket == "basalt":
		return FT.mat(2)
	if not _mats.has(bucket):
		var m := ShaderMaterial.new()
		var what := bucket.trim_suffix("_lava").trim_suffix("_slim")
		if not _mats.has("sh_" + what):
			var s: Shader = load("res://scripts/shader_ahead.gd").of({"run": SH.RUN, "pool": SH.POOL, "tiles": SH.TILES}[what])
			_mats["sh_" + what] = s
		m.shader = _mats["sh_" + what]
		m.set_shader_parameter("lava", 1.0 if bucket.ends_with("_lava") else 0.0)
		if what == "pool":   # (where its edge is: foam and shallows go by it)
			m.set_shader_parameter("basin", (SLIM if bucket.contains("_slim") else Vector2(RX, RZ)) - Vector2(0.42, 0.42))
		_mats[bucket] = m
	return _mats[bucket]


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, _L.size() - 1)
	var key := "%s_%d" % [kind, look]
	if not _built.has(key):
		_built[key] = _build(kind, look)
	var d: Dictionary = _built[key]
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	for part: String in ["Mesh", "Water"]:
		var mi := MeshInstance3D.new()
		mi.name = part
		mi.mesh = d[part]
		if part == "Water":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_meta("no_collide", true)
			mi.set_meta("no_grime", true)
		root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	for s: Array in d["shapes"]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	if kind == "cascade_stair":   # (the waterfall's loop of rushing water, a good deal softer)
		var asp := AudioStreamPlayer3D.new()
		var how := {"name": "Rush", "stream": Falls._rush(look == 2), "bus": Falls.Sfx.BUS, "volume_db": -17.0, "unit_size": 4.0, "max_distance": 20.0, "position": Vector3(0, 0.6, 1.0), "autoplay": true}
		for p: String in how:
			asp.set(p, how[p])
		root.add_child(asp)
	return root


static func _build(kind: String, look: int) -> Dictionary:
	var k := PG.Kit.new()
	var P := _pal(look)
	var slim := kind == "cascade_pool_slim"
	P["out"] = SLIM if slim else Vector2(RX, RZ)
	P["slim"] = slim
	match kind:
		"cascade_stair": _stair(k, P)
		"cascade_rill": _rill(k, P)
		_: _pool(k, P)
	var solid := ArrayMesh.new()
	var wet := ArrayMesh.new()
	var names: Array = k.sts.keys()
	names.sort()
	for b: String in names:
		var st: SurfaceTool = k.sts[b]
		st.generate_normals()
		st.index()
		var mesh := wet if b.begins_with("run") or b.begins_with("pool") else solid
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(b))
	return {"Mesh": solid, "Water": wet, "shapes": k.shapes}


static func _pal(look: int) -> Dictionary:
	match look:
		1:
			return {"stone": PC.ROSE, "gold": Color(0.92, 0.63, 0.49), "bed": "marble", "lava": "", "petals": [Color("#fff4f2"), Color("#f6a9b8")], "tips": [Color("#ffd9de"), Color("#ffd6dc")],
					"heart": Color("#f7c948"), "leaf": Color("#5f9a57"), "pad": Color("#5fa765")}
		2:   # (alpha: how far the stone's cracks glow, 0 the most)
			return {"stone": Color(0.27, 0.235, 0.245, 0.72), "gold": Color(0.78, 0.45, 0.2), "bed": "basalt", "lava": "_lava", "petals": [Color("#7c1420"), Color("#c23a16")],
					"tips": [Color("#c4302a"), Color("#f59a2c")], "heart": Color("#ffb73d"), "leaf": Color("#2e2a30"), "pad": Color("#241f24")}
	return {"stone": PC.MARBLE, "gold": PC.GOLD, "bed": "marble", "lava": "", "petals": [Color("#fffdf6"), Color("#ffd23c")], "tips": [Color("#ffffff"), Color("#ffe88a")],
			"heart": Color("#f5b81f"), "leaf": Color("#5b9b46"), "pad": Color("#57a552")}


static func _hull(k, pts: Array) -> void:
	var sh := ConvexPolygonShape3D.new()
	sh.points = PackedVector3Array(pts)
	k.shapes.append([sh, Transform3D()])


# A solid with this outline in (z, y), from x0 to x1.
static func _prism(k, zy: Array, x0: float, x1: float) -> void:
	var pts := []
	for p: Vector2 in zy:
		pts.append(Vector3(x0, p.y, p.x))
		pts.append(Vector3(x1, p.y, p.x))
	_hull(k, pts)


# ---------------------------------------------------------------- the stair

static func _stair(k, P: Dictionary) -> void:
	_steps(k, P)
	_fall(k, P)
	for s: float in [-1.0, 1.0]:
		_inner_cheek(k, P, s)
		_outer_cheek(k, P, s)
		_pier(k, P, Vector3(s * 3.55, 0, 0.95), 0.92, s)
		_pier(k, P, Vector3(s * 3.55, 0, -0.95), 2.1, s)
		_urn(k, P, Vector3(s * 3.55, 0.92, 0.95), 5 if s > 0.0 else 47)
		_ball(k, P, Vector3(s * 3.55, 2.1, -0.95))
	# the back, flush with the terrace
	var st: SurfaceTool = k.st(P["bed"])
	k.grp(st)
	for q: Array in [[-3.4, -1.0, 1.498], [-1.0, 1.0, 1.485], [1.0, 3.4, 1.498]]:
		k.quad(st, Vector3(q[0], 0, -1.19), Vector3(q[1], 0, -1.19), Vector3(q[1], q[2], -1.19), Vector3(q[0], q[2], -1.19), CS.dim(P["stone"], 0.9), Vector3.FORWARD)


# Five steps on each side: a tread with a round nose over a riser, laid in stones, a gilt fillet under each nose.
static func _steps(k, P: Dictionary) -> void:
	var st: SurfaceTool = k.st(P["bed"])
	var g: SurfaceTool = k.st("gilt")
	var cuts := [[0.36, 0.7], [0.5], [0.28, 0.64], [0.52], [0.34, 0.68]]
	for i in 5:
		var y := 0.3 * i
		var z := 1.2 - 0.48 * i
		var back := z - 0.48 - 0.045 if i < 4 else -1.2   # (a centimetre into the next riser)
		var prof := [[z - 0.035, y - (0.01 if i > 0 else 0.0), 0.86], [z - 0.035, y + 0.2, 0.9], [z - 0.031, y + 0.228, 0.72], [z - 0.01, y + 0.243, 0.88, true], [z, y + 0.262, 0.98],
				[z - 0.004, y + 0.287, 1.0], [z - 0.02, y + 0.3, 1.0, true], [back, y + 0.3, 0.94]]
		for s: float in [-1.0, 1.0]:
			var xs := [0.0] + (cuts[i] as Array) + [1.0]
			for j in xs.size() - 1:
				var a := lerpf(1.12, 3.42, xs[j])
				var b := lerpf(1.12, 3.42, xs[j + 1])
				var tone := 0.965 + 0.035 * CS.h(i * 7 + j + (31 if s > 0.0 else 0))
				CS.run(k, st, prof, CS.along_x(minf(s * a, s * b), maxf(s * a, s * b)), CS.dim(P["stone"], tone), false)
			k.bar(g, Vector3(s * 1.13, y + 0.231, z - 0.021), Vector3(s * 3.41, y + 0.231, z - 0.021), 0.0085, P["gold"], 4, false)
			k.box_shape(Vector3(s * 2.25, y + 0.15, (z - 1.2) * 0.5), Vector3(2.3, 0.3, z + 1.2))


# How far the lips bow forward at x.
static func _bow(x: float) -> float:
	return 0.055 * (1.0 - pow(x / IN, 2.0)) + 0.012 * cos(x * 11.0)


# The water's way down: [z, y, bow, falling, how far down the drop, froth, seconds from the top, starts anew?] a row.
static func _course() -> Array:
	var rows := []
	var tau := 0.0
	var z0 := -1.2
	for i in 3:
		var lip: float = LIPS[i]
		var y: float = LEVELS[i]
		var froth := 1.0 if i > 0 else 0.0
		var last := z0
		for f: float in [0.0, 0.5, 1.0]:
			var z := lerpf(z0, lip, f)
			tau += (z - last) / lerpf(0.5, 0.95, f)
			last = z
			rows.append([z, y, 0.0 if i == 0 and f == 0.0 else (1.0 if f == 0.0 or f == 1.0 else 0.6), smoothstep(0.75, 1.0, f) * 0.15, 0.0, froth * (1.0 - f) * (1.0 - 0.4 * f), tau, f == 0.0])
		var drop: float = y - (LEVELS[i + 1] if i < 2 else 0.0)
		var at := Vector2(lip, y)
		for j in range(1, 9):
			var f := j / 8.0
			var h := drop * f * f
			var p := Vector2(lip + FAR * sqrt(h), y - h)
			tau += p.distance_to(at) / sqrt(0.95 * 0.95 + 7.0 * h)
			at = p
			rows.append([p.x, p.y, 1.0, 0.15 + 0.85 * smoothstep(0.0, 0.2, f), f, 0.75 * smoothstep(0.82, 1.0, f), tau, false])
		z0 = lip + FAR * sqrt(drop)
	return rows


static func _fall(k, P: Dictionary) -> void:
	var rows := _course()
	var w: SurfaceTool = k.st("run" + P["lava"])
	var st: SurfaceTool = k.st(P["bed"])
	var cols := 12
	# the sheet
	var along := 0.0
	var lip := []   # (its back edge turns down onto the marble)
	for e: Array in [[-0.86, 1.48], [0.86, 1.48], [0.86, 1.53], [-0.86, 1.53]]:
		lip.append([Vector3(e[0], e[1], -1.2), Color(0, 0, 0, 1), Vector2(e[0], 0), Vector2.ZERO])
	k.grp(w)
	_wet_quad(w, lip)
	for i in rows.size() - 1:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		if a[7]:
			k.grp(w)
		var step := Vector2(a[0], a[1]).distance_to(Vector2(b[0], b[1]))
		if not b[7]:
			for j in cols:
				var q := []
				for e: Array in [[a, j, along], [a, j + 1, along], [b, j + 1, along + step], [b, j, along + step]]:
					var x := lerpf(-0.86, 0.86, float(e[1]) / cols)
					var r: Array = e[0]
					q.append([Vector3(x, r[1], float(r[0]) + _bow(x) * float(r[2])), Color(r[3], r[5], 0.0, 1.0), Vector2(x, e[2]), Vector2(r[6], r[4])])
				_wet_quad(w, q)
		along += step
	# the lumps of froth where each drop lands
	for i in 3:
		var foot: float = LIPS[i] + FAR * sqrt(0.5 if i < 2 else 0.53)
		var r := Vector2(0.075, 0.05) if i < 2 else Vector2(0.11, 0.085)
		var y0: float = LEVELS[i + 1] if i < 2 else 0.05
		k.grp(w)
		for c in 13:
			for m in 4:
				var q := []
				for e: Array in [[c, m], [c, m + 1], [c + 1, m + 1], [c + 1, m]]:
					var u := float(e[0]) / 13
					var x := lerpf(-0.88, 0.88, u)
					var an := lerpf(-0.35, PI + 0.2, e[1] / 4.0)
					var fat := pow(maxf(sin(PI * lerpf(0.06, 0.94, u)), 0.0), 0.35) * (0.85 + 0.3 * CS.h(int(e[0]) * 5 + i))
					var up: float = foot + _bow(x) - 0.01
					q.append([Vector3(x, y0 + sin(an) * r.y * fat, up + cos(an) * r.x * fat), Color(1, 1, 1, 1), Vector2(x + i * 3.0, an * 0.1), Vector2(0, float(e[1]) / 4.0)])
				_wet_quad(w, q)
	# the marble under it: the same way down, a little behind, its lips showing at both ends
	var bed := []
	for ri in rows.size():
		var r: Array = rows[ri]
		var f: float = r[4]
		if f > 0.0 and is_equal_approx(fmod(f * 8.0, 2.0), 1.0):
			continue
		var into := lerpf(0.022, 0.075, smoothstep(0.0, 0.5, f)) if f > 0.0 else 0.0
		bed.append([minf(float(r[0]) - into, 1.18), float(r[1]) - 0.026 * (1.0 - f) - (0.012 if f == 0.0 else 0.0), r[2], 1.0 - 0.3 * smoothstep(0.1, 0.6, f), r[7]])
	for i in bed.size() - 1:
		var a: Array = bed[i]
		var b: Array = bed[i + 1]
		if a[4]:
			k.grp(st)
		for j in 10:
			var q := []
			for e: Array in [[a, j], [b, j], [b, j + 1], [a, j + 1]]:
				var x := lerpf(-0.98, 0.98, float(e[1]) / 10)
				var r: Array = e[0]
				q.append([Vector3(x, r[1], minf(float(r[0]) + _bow(x) * float(r[2]), 1.195)), CS.dim(P["stone"], r[3])])
			var out := Vector3(0, float(b[0]) - float(a[0]) + 0.001, float(a[1]) - float(b[1]))
			CS.quad(st, q[0][0], q[1][0], q[2][0], q[3][0], q[0][1], q[1][1], q[2][1], q[3][1], out)
	# solid right up to the water: nobody hides in the fall
	for i in 3:
		var low: float = LEVELS[i + 1] - 0.01 if i < 2 else 0.0
		var y: float = LEVELS[i] - 0.01
		_prism(k, [Vector2(-1.2, low), Vector2(-1.2, y), Vector2(LIPS[i] + 0.05, y), Vector2(minf(LIPS[i] + 0.21, 1.195), lerpf(y, low, 0.4)), Vector2(minf(LIPS[i] + 0.26, 1.195), low)], -0.97, 0.97)


# Four corners [place, color, uv, uv2] of the water, clockwise as you look at it.
static func _wet_quad(w: SurfaceTool, q: Array) -> void:
	for t: Array in [[0, 1, 2], [0, 2, 3]]:
		var a: Vector3 = q[t[0]][0]
		var n := (q[t[1]][0] as Vector3 - a).cross(q[t[2]][0] as Vector3 - a)
		if n.length_squared() < 1e-14:
			continue
		for i: int in t:
			w.set_color(q[i][1])
			w.set_uv(q[i][2])
			w.set_uv2(q[i][3])
			w.add_vertex(q[i][0])


# A coping: round-shouldered, its top on the path.
static func _coping(half: float, thick: float) -> Array:
	return [[-half + 0.03, -thick, 0.7], [half - 0.03, -thick, 0.7], [half, -thick * 0.62, 0.88, true], [half - 0.004, -0.014, 1.0], [half - 0.02, 0.0, 1.0, true],
			[-half + 0.02, 0.0, 1.0, true], [-half + 0.004, -0.014, 1.0], [-half, -thick * 0.62, 0.88]]


# Frames along a path in (z, y) at x, the molding's up being the side the path's left hand points to when it runs down toward +z.
static func _slope(path: Array, x: float) -> Array:
	var out := []
	for i in path.size():
		var d: Vector2 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		out.append([Vector3(x, path[i].y, path[i].x), Vector3.RIGHT, Vector3(0, d.x, -d.y), 0.0])
	return out


# The low wall between the water and the steps: its coping runs down with the steps and rolls up at the foot, gilt waves along its side.
static func _inner_cheek(k, P: Dictionary, s: float) -> void:
	var st: SurfaceTool = k.st(P["bed"])
	var g: SurfaceTool = k.st("gilt")
	var x := s * 1.06
	var line := func(z: float) -> float: return 0.3 + (1.2 - z) * 0.625 + 0.22
	var top := [Vector2(-1.2, 1.735), Vector2(-0.9, 1.735), Vector2(-0.8, 1.728), Vector2(-0.7, float(line.call(-0.7)) - 0.012), Vector2(-0.6, line.call(-0.6)), Vector2(-0.05, line.call(-0.05)),
			Vector2(0.5, line.call(0.5)), Vector2(1.06, line.call(1.06))]
	var c := Vector2(0.985, 0.46)
	var path := top.duplicate()
	for i in range(1, 16):
		var f := i / 15.0
		path.append(c + Vector2.from_angle(deg_to_rad(lerpf(58.0, -268.0, f))) * lerpf(0.17, 0.088, f))
	CS.run(k, st, _coping(0.11, 0.05), _slope(path, x), P["stone"], true, true)
	# the wall under it, and the drum its roll closes
	for f: float in [-1.0, 1.0]:
		var fx := x + f * 0.082
		k.grp(st)
		for i in top.size() - 1:
			var a: Vector2 = top[i] - Vector2(0, 0.045)
			var b: Vector2 = top[i + 1] - Vector2(0, 0.045)
			CS.quad(st, Vector3(fx, 0, a.x), Vector3(fx, 0, b.x), Vector3(fx, b.y, b.x), Vector3(fx, a.y, a.x), CS.dim(P["stone"], 0.8), CS.dim(P["stone"], 0.8), CS.dim(P["stone"], 0.93),
					CS.dim(P["stone"], 0.93), Vector3(f, 0, 0))
		k.grp(st)
		for i in 16:
			var a := c + Vector2.from_angle(TAU * i / 16.0) * 0.135
			var b := c + Vector2.from_angle(TAU * (i + 1) / 16.0) * 0.135
			var o := Vector3(x + f * 0.09, c.y, c.x)
			CS.tri(st, o, Vector3(o.x, a.y, a.x), Vector3(o.x, b.y, b.x), CS.dim(P["stone"], 0.95), CS.dim(P["stone"], 0.78), CS.dim(P["stone"], 0.78), Vector3(f, 0, 0))
		k.blob(g, Vector3(x + f * 0.092, c.y, c.x), Vector3(0.028, 0.05, 0.05), P["gold"], 3, 8)
	k.grp(st)   # (the wall's end at the back)
	k.quad(st, Vector3(x - 0.082, 0, -1.195), Vector3(x + 0.082, 0, -1.195), Vector3(x + 0.082, 1.69, -1.195), Vector3(x - 0.082, 1.69, -1.195), CS.dim(P["stone"], 0.9), Vector3.FORWARD)
	k.cbox(st, Vector3(x, 0.16, 1.0), Vector3(0.2, 0.32, 0.39), 0.014, CS.dim(P["stone"], 0.95))
	k.cbox(g, Vector3(x, 0.268, 1.0), Vector3(0.212, 0.02, 0.398), 0.006, P["gold"])
	var d := Vector3(x, 0.135, 1.196)   # a gilt lozenge on its front
	k.grp(g)
	for i in 4:
		var a := [Vector3(0.05, 0, 0), Vector3(0, 0.08, 0), Vector3(-0.05, 0, 0), Vector3(0, -0.08, 0)]
		k.grp(g)
		k.tri(g, d + a[i] - Vector3(0, 0, 0.004), d + a[(i + 1) % 4] - Vector3(0, 0, 0.004), d + Vector3(0, 0, 0.02), P["gold"], Vector3(0, 0, 1) + (a[i] + a[(i + 1) % 4]) * 4.0)
	# the waves, running down to the pool
	var fx2 := x + s * 0.084
	var u := Vector3(0, -0.625, 1.0).normalized()
	var v := Vector3(0, 1.0, 0.625).normalized()
	for i in 6:
		var z := lerpf(-0.74, 0.7, i / 5.0)
		var o := Vector3(fx2, float(line.call(z)) - 0.143, z)
		CS.trace(k, g, [Vector2(-0.17, -0.052), Vector2(-0.1, -0.046)] + CS.curl(0.056, 0.012, deg_to_rad(190), deg_to_rad(-230), 9), o, u, v, 0.0125, 0.006, P["gold"], 3, false)
	# solid: straight pieces under the coping
	for i in top.size() - 1:
		if i in [1, 2]:
			continue
		var a: Vector2 = top[i]
		var b: Vector2 = top[i + 1] if i != 3 else top[4]
		_prism(k, [Vector2(a.x, 0), a, b, Vector2(b.x, 0)], x - 0.11, x + 0.11)
	_prism(k, [Vector2(-0.9, 0), top[1], top[2], top[3], Vector2(-0.7, 0)], x - 0.11, x + 0.11)
	_prism(k, [Vector2(1.0, 0), Vector2(1.06, 0.6), Vector2(1.13, 0.54), Vector2(1.155, 0.46), Vector2(1.195, 0.32), Vector2(1.195, 0)], x - 0.11, x + 0.11)


# The outer wall: its coping swoops down from the tall pier to the low one, a big gilt scroll on its outer face.
static func _outer_cheek(k, P: Dictionary, s: float) -> void:
	var st: SurfaceTool = k.st(P["bed"])
	var g: SurfaceTool = k.st("gilt")
	var x := s * 3.55
	var top := []
	for i in 11:
		var z := lerpf(-0.76, 0.76, i / 10.0)
		top.append(Vector2(z, 0.80 + 1.12 * pow((0.76 - z) / 1.52, 1.5)))
	CS.run(k, st, _coping(0.17, 0.07), _slope(top, x), P["stone"])
	for f: float in [-1.0, 1.0]:
		var fx := x + f * 0.13
		k.grp(st)
		for i in top.size() - 1:
			var a: Vector2 = top[i] - Vector2(0, 0.06)
			var b: Vector2 = top[i + 1] - Vector2(0, 0.06)
			CS.quad(st, Vector3(fx, 0, a.x), Vector3(fx, 0, b.x), Vector3(fx, b.y, b.x), Vector3(fx, a.y, a.x), CS.dim(P["stone"], 0.82), CS.dim(P["stone"], 0.82), CS.dim(P["stone"], 0.95),
					CS.dim(P["stone"], 0.95), Vector3(f, 0, 0))
		var line := []   # a gilt fillet that follows the coping
		for q: Vector2 in top:
			line.append(Vector3(fx + f * 0.002, q.y - 0.105, q.x))
		FT._taper(k, g, line, [0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011], P["gold"], 3)
	# outside: an S from low in front to high behind, with two smaller curls springing from it
	var o := Vector3(x + s * 0.132, 0.42, 0.38)
	var to := Vector3(x + s * 0.132, 1.12, -0.48)
	var u := to - o
	var v := Vector3(0, u.z, -u.y) * 0.92
	var pts := CS.ess(32, 9.6, 1.1)
	CS.trace(k, g, pts, o, u, v, 0.03, 0.012, P["gold"], 5)
	for q: Array in [[14, 1.0, 0.12], [18, 1.0, 0.09]]:
		CS.trace(k, g, CS.sprig(pts, q[0], q[1], q[2], 0.018, 1.2, 11), o, u, v, 0.018, 0.009, P["gold"], 4, false)
	for e: Vector2 in [pts[0], pts[-1]]:
		k.blob(g, o + u * e.x + v * e.y, Vector3(0.022, 0.04, 0.04), P["gold"], 4, 8)
	for i in range(0, 10, 2):
		_prism(k, [Vector2(top[i].x, 0), top[i], top[i + 1], top[i + 2], Vector2(top[i + 2].x, 0)], x - 0.165, x + 0.165)


# A small pier: plinth, shaft with a gilt frame, cap. Its top at h.
static func _pier(k, P: Dictionary, at: Vector3, h: float, s: float) -> void:
	var st: SurfaceTool = k.st(P["bed"])
	var g: SurfaceTool = k.st("gilt")
	var c: Color = P["stone"]
	var y := func(v: float) -> Vector3: return at + Vector3(0, v, 0)
	k.cbox(st, y.call(0.08), Vector3(0.5, 0.16, 0.5), 0.018, CS.dim(c, 0.94))
	k.cbox(g, y.call(0.168), Vector3(0.445, 0.024, 0.445), 0.007, P["gold"])
	k.cbox(st, y.call((h + 0.05) * 0.5), Vector3(0.41, h - 0.23, 0.41), 0.022, c)
	k.cbox(g, y.call(h - 0.148), Vector3(0.44, 0.024, 0.44), 0.007, P["gold"])
	k.cbox(st, y.call(h - 0.108), Vector3(0.455, 0.06, 0.455), 0.016, CS.dim(c, 0.9))
	k.cbox(st, y.call(h - 0.042), Vector3(0.5, 0.084, 0.5), 0.022, c)
	k.box_shape(y.call(h * 0.5), Vector3(0.5, h, 0.5))
	# gilt frames on the faces people see, a halo with its rays (on the low pier's front, and on the tall one's outer side)
	var y0 := 0.24 if h < 1.5 else 1.06
	var y1 := h - 0.21
	for f: Array in [[Vector3(s, 0, 0), Vector3.BACK]] + ([[Vector3.BACK, Vector3.RIGHT]] if h < 1.5 else []):
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var o := at + n * 0.206
		for q: Array in [[Vector3(-0.15, y0, 0), Vector3(-0.15, y1, 0)], [Vector3(0.15, y0, 0), Vector3(0.15, y1, 0)], [Vector3(-0.158, y0, 0), Vector3(0.158, y0, 0)], [Vector3(-0.158, y1, 0), Vector3(0.158, y1, 0)]]:
			k.bar(g, o + u * q[0].x + Vector3(0, q[0].y, 0), o + u * q[1].x + Vector3(0, q[1].y, 0), 0.009, P["gold"], 3)
	var low := h < 1.5
	var mo := Vector3(0, (y0 + y1) * 0.5, 0.208) if low else Vector3(s * 0.208, y1 - 0.24, 0)
	var m := at + mo
	k.torus(g, m, Vector3.BACK if low else Vector3.RIGHT, 0.062, 0.011, P["gold"], 16, 4)
	k.blob(g, m, Vector3(0.028, 0.028, 0.02) if low else Vector3(0.02, 0.028, 0.028), P["gold"], 3, 8)
	for i in 12:
		var d := Vector3(cos(TAU * i / 12.0), sin(TAU * i / 12.0), 0) if low else Vector3(0, sin(TAU * i / 12.0), cos(TAU * i / 12.0))
		FT._taper(k, g, [m + d * 0.078, m + d * (0.15 if i % 3 == 0 else 0.115)], [0.0105, 0.0], P["gold"], 3)


# An urn of flowers on the low pier.
static func _urn(k, P: Dictionary, at: Vector3, seed: int) -> void:
	var c: Color = P["stone"]
	var lobes := func(a: float) -> float: return absf(sin(a * 4.0)) - 0.5
	k.lathe(k.st(P["bed"]), [[0.0, 0.0, CS.dim(c, 0.9)], [0.12, 0.0, null, true], [0.12, 0.025, null, true], [0.05, 0.06], [0.046, 0.085, CS.dim(c, 0.95)], [0.075, 0.11, null, false, 0.05], [0.145, 0.165, null, false, 0.09],
			[0.17, 0.225, null, false, 0.09], [0.16, 0.268, c, true], [0.195, 0.295], [0.2, 0.312, null, true], [0.17, 0.318], [0.0, 0.3]], 16, at, lobes)
	k.torus(k.st("gilt"), at + Vector3(0, 0.274, 0), Vector3.UP, 0.166, 0.011, P["gold"], 18, 4)
	k.cyl_shape(at + Vector3(0, 0.16, 0), 0.19, 0.32)
	var p: SurfaceTool = k.st("paint")
	k.blob(p, at + Vector3(0, 0.33, 0), Vector3(0.17, 0.085, 0.17), CS.dim(P["leaf"], 0.8), 4, 9, 0.12)
	for i in 9:   # leaves, some hanging over the lip
		var a := TAU * (i + 0.5 * CS.h(seed + i)) / 9.0
		var d := Vector3(cos(a), 0, sin(a))
		var tilt := -0.35 + 0.8 * CS.h(seed + i * 3)
		CS.petal(k, p, at + Vector3(0, 0.335 + 0.05 * CS.h(seed + i * 5), 0) + d * 0.13, (d * cos(tilt) + Vector3.UP * sin(tilt)).normalized(), Vector3.UP, 0.13, 0.065, 0.012, P["leaf"], P["leaf"].lightened(0.2))
	for i in 7:   # and some standing among the blossoms
		var d := Vector3(cos(TAU * i / 7.0 + 0.3), 0, sin(TAU * i / 7.0 + 0.3))
		CS.petal(k, p, at + Vector3(0, 0.385, 0) + d * 0.07, (d * 0.8 + Vector3.UP * 0.6).normalized(), Vector3.UP, 0.12, 0.06, 0.012, CS.dim(P["leaf"], 0.9), P["leaf"].lightened(0.12))
	for i in 9:
		var a := i * 2.39996 + seed
		var out := sqrt((i + 0.4) / 9.0)
		var n := Vector3(cos(a) * out, 1.15 - 0.55 * out, sin(a) * out).normalized()
		var which := 0 if CS.h(seed + i * 11) < 0.45 else 1
		CS.blossom(k, p, at + Vector3(0, 0.33, 0) + n * Vector3(0.175, 0.13 + 0.03 * CS.h(i * 7 + seed), 0.175), n, [[5, 0.074 + 0.016 * CS.h(i + seed), 0.064, 0.3, 0.01]], P["petals"][which], P["tips"][which], P["heart"], 0.017, a)


# The golden ball on the tall pier.
static func _ball(k, P: Dictionary, at: Vector3) -> void:
	var g: SurfaceTool = k.st("gilt")
	k.lathe(g, [[0.14, 0.0, P["gold"], true], [0.14, 0.022, null, true], [0.085, 0.05], [0.06, 0.075], [0.075, 0.095]], 12, at)
	k.blob(g, at + Vector3(0, 0.235, 0), Vector3(0.15, 0.15, 0.15), P["gold"], 7, 14)
	k.torus(g, at + Vector3(0, 0.235, 0), Vector3.UP, 0.151, 0.01, CS.dim(P["gold"], 0.92), 16, 3)
	k.cyl_shape(at + Vector3(0, 0.19, 0), 0.13, 0.38)


# ---------------------------------------------------------------- the channel

static func _rill(k, P: Dictionary) -> void:
	var st: SurfaceTool = k.st(P["bed"])
	var g: SurfaceTool = k.st("gilt")
	var prof := [[0.11, 0.0, 0.85], [0.11, 0.042, 0.95], [0.104, 0.054, 1.0], [0.09, 0.06, 1.0, true], [-0.085, 0.06, 1.0, true], [-0.104, 0.052, 1.0], [-0.11, 0.036, 0.9], [-0.11, 0.0, 0.75]]
	for s: float in [-1.0, 1.0]:
		for i in 4:
			var a := lerpf(-1.15, 1.15, i / 4.0)
			var b := lerpf(-1.15, 1.15, (i + 1) / 4.0)
			var fr := []
			for q: Array in [[a, 0.005], [a + 0.005, 0.0], [b - 0.005, 0.0], [b, 0.005]]:
				fr.append([Vector3(s * 1.06, 0, q[0]), Vector3.RIGHT, Vector3.UP, 0.0 if (i == 0 and q[0] < -1.149) or (i == 3 and q[0] > 1.149) else q[1]])
			CS.run(k, st, prof, fr, CS.dim(P["stone"], 0.965 + 0.035 * CS.h(i + (9 if s > 0.0 else 0))), true, i in [0, 3])
		for x: float in [1.02, 1.1]:
			k.bar(g, Vector3(s * x, 0.0585, -1.149), Vector3(s * x, 0.0585, 1.149), 0.0065, P["gold"], 6)
	var w: SurfaceTool = k.st("run" + P["lava"])
	k.grp(w)
	var rows := [[-1.15, 1.0], [-0.98, 0.8], [-0.72, 0.42], [-0.35, 0.12], [0.1, 0.0], [1.15, 0.0]]
	for i in 5:
		var q := []
		for e: Array in [[-0.955, rows[i]], [0.955, rows[i]], [0.955, rows[i + 1]], [-0.955, rows[i + 1]]]:
			var r: Array = e[1]
			q.append([Vector3(e[0], 0.03, r[0]), Color(0.0, r[1], 0.0, 0.0), Vector2(e[0], float(r[0]) + 1.15), Vector2((float(r[0]) + 1.15) / 0.55, 0.0)])
		_wet_quad(w, q)
	k.box_shape(Vector3(0, 0.025, 0), Vector3(2.34, 0.05, 2.3))


# ---------------------------------------------------------------- the pool

# A point of the basin's outline, u metres in (minus) from it, at an angle 0 (right end) .. PI (left end).
static func _rim(o: Vector2, a: float, u := 0.0) -> Vector3:
	return Vector3(cos(a) * o.x, 0, sin(a) * o.y - 1.8) + _rim_out(o, a) * u


static func _rim_out(o: Vector2, a: float) -> Vector3:
	return Vector3(cos(a) / o.x, 0, sin(a) / o.y).normalized()


static func _pool(k, P: Dictionary) -> void:
	var st: SurfaceTool = k.st(P["bed"])
	var g: SurfaceTool = k.st("gilt")
	var prof := [[-0.42, 0.0, 0.8], [0.0, 0.0, 0.8], [0.0, 0.045, 0.9, true], [-0.012, 0.062, 0.95], [-0.044, 0.074, 0.8], [-0.055, 0.098, 0.8], [-0.055, 0.168, 0.9], [-0.04, 0.192, 0.75], [-0.012, 0.206, 0.85],
			[0.0, 0.222, 0.97], [0.0, 0.258, 1.0], [-0.007, 0.272, 1.0], [-0.022, 0.28, 1.0, true], [-0.438, 0.28, 1.0, true], [-0.453, 0.272, 1.0], [-0.46, 0.255, 0.97], [-0.455, 0.232, 0.9], [-0.42, 0.21, 0.8]]
	var stones := 9 if P["slim"] else 11
	for i in stones:
		var a := PI * i / stones
		var b := PI * (i + 1) / stones
		var bev := 0.006 / float(P["out"].x)
		var fr := []
		for q: Array in [[a, 0.006 if i > 0 else 0.0], [a + bev, 0.0], [lerpf(a, b, 0.25), 0.0], [lerpf(a, b, 0.5), 0.0], [lerpf(a, b, 0.75), 0.0], [b - bev, 0.0], [b, 0.006 if i < stones - 1 else 0.0]]:
			fr.append([_rim(P["out"], q[0]), _rim_out(P["out"], q[0]), Vector3.UP, q[1]])
		CS.run(k, st, prof, fr, CS.dim(P["stone"], 0.965 + 0.035 * CS.h(i * 3 + 2)), true, i in [0, stones - 1])
		_shell(k, P, lerpf(a, b, 0.5))
		for h in 2:   # (two solids a stone: their straight edges stay within a centimetre of the curve)
			var hull := []
			for f: float in [0.0, 0.25, 0.5]:
				for y: float in [0.0, 0.28]:
					hull.append(_rim(P["out"], lerpf(a, b, 0.5 * h + f)) + Vector3(0, y, 0))
					if f != 0.25:
						hull.append(_rim(P["out"], lerpf(a, b, 0.5 * h + f), -0.455) + Vector3(0, y, 0))
			_hull(k, hull)
	# gold let into the rim: a broad band between two lines
	for e: Array in [[-0.23, 0.016], [-0.1, 0.006], [-0.36, 0.006]]:
		var w: float = e[1]
		var line := []
		for i in 45:
			var a := PI * i / 44.0
			line.append([_rim(P["out"], a, e[0]) + Vector3(0, 0.28, 0), _rim_out(P["out"], a), Vector3.UP, 0.0])
		CS.run(k, g, [[-w, -0.01, 1.0], [w, -0.01, 1.0], [w, 0.002, 1.0], [w - 0.003, 0.005, 1.0, true], [-w + 0.003, 0.005, 1.0, true], [-w, 0.002, 1.0]], line, P["gold"], true, true)
	# the back: a low curb in front of the stair's first step on each side, a sill under the water where the fall comes in
	for s: float in [-1.0, 1.0]:
		var curb := [[-1.8, 0.0, 0.8], [-1.63, 0.0, 0.8], [-1.63, 0.252, 0.95], [-1.636, 0.266, 1.0], [-1.65, 0.274, 1.0, true], [-1.8, 0.274, 1.0, true]]
		var end: float = P["out"].x - 0.44   # (into the rim)
		var xs := [1.0, lerpf(1.0, end, 0.34), lerpf(1.0, end, 0.68), end] if not P["slim"] else [1.0, end]
		for i in xs.size() - 1:
			CS.run(k, st, curb, CS.along_x(minf(s * xs[i], s * xs[i + 1]), maxf(s * xs[i], s * xs[i + 1])), CS.dim(P["stone"], 0.965 + 0.035 * CS.h(i + 60)), true, i == 0)
		k.bar(g, Vector3(s * 1.02, 0.2735, -1.7), Vector3(s * (end - 0.01), 0.2735, -1.7), 0.0065, P["gold"], 6)
		k.box_shape(Vector3(s * (end + 1.04) * 0.5, 0.137, -1.715), Vector3(end - 0.96, 0.274, 0.17))
	CS.run(k, st, [[-1.8, 0.0, 0.7], [-1.64, 0.0, 0.7], [-1.64, 0.13, 0.85], [-1.66, 0.15, 0.9, true], [-1.8, 0.15, 0.9, true]], [[Vector3(-1.0, 0, 0), Vector3.BACK, Vector3.UP, 0.0], [Vector3(1.0, 0, 0), Vector3.BACK, Vector3.UP, 0.0]],
			CS.dim(P["stone"], 0.95))
	k.box_shape(Vector3(0, 0.075, -1.72), Vector3(2.02, 0.15, 0.16))
	# the floor and the water
	var floor_st: SurfaceTool = k.st("tiles" + P["lava"])
	var w_st: SurfaceTool = k.st("pool" + ("_slim" if P["slim"] else "") + P["lava"])
	k.grp(floor_st)
	k.grp(w_st)
	var slab := []
	for i in 40:
		var a := PI * i / 40.0
		var b := PI * (i + 1) / 40.0
		for e: Array in [[floor_st, 0.03, -0.41, -1.65], [w_st, 0.2, -0.412, -1.8]]:
			var c := Vector3(0, e[1], e[3])
			var p := _rim(P["out"], a, e[2]) + Vector3(0, e[1], 0)
			var q := _rim(P["out"], b, e[2]) + Vector3(0, e[1], 0)
			k.tri(e[0], c, p, q, Color.WHITE, Vector3.UP, Vector2(c.x, c.z), Vector2(p.x, p.z), Vector2(q.x, q.z))
		if i % 2 == 0:
			for y: float in [0.0, 0.03]:
				slab.append(_rim(P["out"], a, -0.4) + Vector3(0, y, 0))
	for y: float in [0.0, 0.03]:
		slab.append(_rim(P["out"], PI, -0.4) + Vector3(0, y, 0))
	_hull(k, slab)
	# lilies along the edge
	var lilies := [[1.05, -0.64, 0.14, -1, 1], [1.2, -0.56, 0.09, 0, 2], [2.0, -0.62, 0.13, 1, 4], [1.86, -0.54, 0.085, -1, 7], [2.6, -0.58, 0.09, -1, 9]] if P["slim"] else [[0.62, -0.78, 0.17, -1, 1], [0.72, -0.66, 0.11, 0, 2], [0.53, -0.62, 0.1, -1, 3], [2.3, -0.72, 0.16, 1, 4], [2.42, -0.6, 0.1, -1, 5], [2.2, -0.62, 0.12, 0, 6], [1.86, -0.6, 0.1, -1, 7], [2.86, -0.7, 0.12, 1, 8],
			[2.78, -0.58, 0.085, -1, 9]]
	for e: Array in lilies:
		_lily(k, P, _rim(P["out"], e[0], e[1]) + Vector3(0, 0.2, 0), e[2], e[3], e[4])


# A little gilt shell on the face of one of the rim's stones.
static func _shell(k, P: Dictionary, a: float) -> void:
	var g: SurfaceTool = k.st("gilt")
	var n := _rim_out(P["out"], a)
	var u := Vector3.UP.cross(n).normalized()
	var o := _rim(P["out"], a, -0.052) + Vector3(0, 0.084, 0)
	for i in 5:
		var t := (i - 2) * 0.52
		var d := u * sin(t) + Vector3.UP * cos(t)
		var l := 0.112 - 0.01 * absf(i - 2.0)
		FT._taper(k, g, [o + d * 0.008, o + d * l * 0.7 + n * 0.006, o + d * l], [0.006, 0.0175, 0.009], P["gold"], 5)
	k.blob(g, o + n * 0.004, Vector3(0.019, 0.015, 0.015), P["gold"], 4, 6)


# A lily pad on the water, and a blossom on it if `flower` >= 0 (which of the look's two colors).
static func _lily(k, P: Dictionary, at: Vector3, r: float, flower: int, seed: int) -> void:
	var p: SurfaceTool = k.st("paint")
	var pad: Color = CS.dim(P["pad"], 0.88 + 0.2 * CS.h(seed))
	var turn := CS.h(seed + 20) * TAU
	var c := at + Vector3(0, 0.007, 0)
	var n := 12
	var ring := []
	for i in n + 1:   # (a round leaf with one notch)
		var a := turn + lerpf(0.22, TAU - 0.22, float(i) / n)
		var up := 0.009 + 0.006 * CS.h(seed + i)
		ring.append(at + Vector3(cos(a) * r, up, sin(a) * r))
	k.grp(p)
	for i in n:
		CS.tri(p, c, ring[i], ring[i + 1], CS.dim(pad, 0.85), pad.lightened(0.12), pad.lightened(0.12), Vector3.UP)
	k.grp(p)
	for i in n:   # its edge, down into the water
		var m: Vector3 = (ring[i] + ring[i + 1]) * 0.5 - at
		k.quad(p, ring[i], ring[i + 1], ring[i + 1] - Vector3(0, 0.03, 0), ring[i] - Vector3(0, 0.03, 0), CS.dim(pad, 0.7), Vector3(m.x, 0, m.z))
	for e: Array in [[ring[0], ring[1]], [ring[n], ring[n - 1]]]:
		k.grp(p)
		k.quad(p, c, e[0], (e[0] as Vector3) - Vector3(0, 0.03, 0), c - Vector3(0, 0.03, 0), CS.dim(pad, 0.7), (e[0] as Vector3) - (e[1] as Vector3))
	if flower >= 0:
		CS.blossom(k, p, at + Vector3(0, 0.014, 0), Vector3.UP, [[8, 0.085, 0.045, 0.28, 0.01], [7, 0.068, 0.036, 0.8, 0.008]], P["petals"][flower], P["tips"][flower], P["heart"], 0.017, turn)
