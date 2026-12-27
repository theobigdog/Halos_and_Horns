# The flat screen TV (Dec 25), two props: tv_flat_stand on its foot, tv_flat_mounted on its bracket (paint the wall round it: it hangs
# there like a painting, prop_library.gd hangs). E, or anything it is linked to, turns it on and off.
# How it starts says two things at once, its "state" (0 to 7): the program * 2, + 1 if it is on. What one presses is on and off only;
# the program is whatever the map gave it (prop_animator.gd "v_tv"). The pictures are worked out by the shader (PICTURE): the heavenly
# weather, a demon's cooking show, a goal and its replay, and a set nobody has tuned. No lettering in them, ever: made-up letters look like runes.
# A demon in one looks and lights up as the real one does, in the same moment of the same program (the clock's), on every setting.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const CP = preload("res://scripts/classic_props.gd")

const W := 1.24          # the set itself (a 55 inch one)
const H := 0.722
const D := 0.026
const GLASS := Vector2(1.224, 0.6885)   # 16 : 9
const CHIN := 0.0245                    # under the glass
const FOOT := 0.082                     # how far off the ground the one on a foot is
const PLUS := Vector3(0, 0, 1)

# id: [label, size, E kind, its palette sections]
const SPECS := {
	"tv_flat_stand": ["Flat screen TV", Vector3(1.24, 0.804, 0.25), "v_tv", ["Furniture", "Decorations", "Electronics"]],
	"tv_flat_mounted": ["Flat screen TV (wall)", Vector3(1.24, 0.722, 0.084), "v_tv", ["Furniture", "Decorations", "Electronics"]],
}
const TIME := {"v_tv": 0.55}
const VERBS := {"v_tv": "turn it on / off"}
const PROGRAMS := ["the weather", "the cooking show", "the goal", "static"]
# what each throws on the room: one steady color (one that changed would need the clock)
const LIGHT := [Color(0.62, 0.80, 1.0), Color(1.0, 0.60, 0.38), Color(0.66, 0.95, 0.62), Color(0.78, 0.82, 0.90)]
const BRIGHT := 0.8      # (first guess)

static var _mats := {}


static func has(t: String) -> bool:
	return SPECS.has(t)


static func act(id: String) -> String:
	return SPECS[id][2]


static func cats(id: String) -> Array:
	return (SPECS[id][3] as Array).duplicate() if SPECS.has(id) else []


static func types() -> Dictionary:
	var out := {}
	for id: String in SPECS:
		var s: Vector3 = SPECS[id][1]
		var k := pow(s.x * s.y * s.z, 1.0 / 3.0)   # (health, speed and weight as every model prop's: prop_library.gd _by_size)
		out[id] = {"shape": "box", "size": s, "label": SPECS[id][0], "cat": SPECS[id][3][0], "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
	return out


static func state_count() -> int:
	return PROGRAMS.size() * 2


static func state_name(n: int) -> String:
	n = posmod(n, state_count())
	return ("showing " if n % 2 == 1 else "off, set to ") + PROGRAMS[n / 2]


static func make(id: String) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Act_Body"
	root.add_child(body)
	FK.build(body, id, func(k: Dictionary) -> void: _build(k, id == "tv_flat_stand"))
	var at := _set_at(id == "tv_flat_stand")
	var glass := MeshInstance3D.new()
	glass.name = "Act_Screen"
	glass.mesh = _screen()
	glass.position = at
	glass.material_override = material()
	glass.set_meta("no_grime", true)
	body.add_child(glass)
	# what it throws on the room: forward only (a lamp would shine through the wall it hangs on), no shadow, out until it is on
	var l := SpotLight3D.new()
	l.name = "Act_Glow"
	l.position = at + Vector3(0, H * 0.5, 0.03)
	l.rotation.y = PI
	l.spot_range = 4.5
	l.spot_angle = 84.0
	l.spot_angle_attenuation = 0.7
	l.spot_attenuation = 1.1
	l.light_energy = 0.0
	l.light_specular = 0.25
	l.shadow_enabled = false
	l.visible = false
	body.add_child(l)
	return root


# Where the middle of the set's bottom edge is, on the face of the glass.
static func _set_at(stand: bool) -> Vector3:
	return Vector3(0, FOOT, 0.03) if stand else Vector3(0, 0, 0.084 * 0.5 - 0.0008)


# ---------------------------------------------------------------- on and off

static func toggle_sounds(_kind: String, opening: bool) -> Array:
	return [[0.0, "v_off", -16.0]] if opening else [[0.0, "v_on", -16.0]]


static func ease_of(_kind: String, _opening: bool, x: float) -> float:
	return x


static func pose(_id: String, _acts: Dictionary, _t: float) -> void:
	pass


# u: 1 off .. 0 on. (The program: prop_animator.gd puts it on the body.)
static func toggle(_id: String, acts: Dictionary, u: float) -> void:
	var on := 1.0 - u
	var glass: MeshInstance3D = acts["Screen"]
	var program := posmod(int((acts["Body"] as Node3D).get_meta("program", 0)), PROGRAMS.size())
	if not glass.has_meta("own"):   # (one that was never on shares the dark one)
		if on <= 0.0:
			return
		glass.set_meta("own", true)
		glass.material_override = material().duplicate()
		(glass.material_override as ShaderMaterial).set_shader_parameter("program", program)
	(glass.material_override as ShaderMaterial).set_shader_parameter("on", on)
	var l: SpotLight3D = acts["Glow"]
	l.visible = on > 0.02
	l.light_color = LIGHT[program]
	l.light_energy = BRIGHT * smoothstep(0.1, 1.0, on)


# ---------------------------------------------------------------- the shapes

const GRAPHITE := Color(0.20, 0.205, 0.22, 0.25)
const BACK := Color(0.060, 0.062, 0.068, 0.12)
const DARK := Color(0.018, 0.018, 0.021, 0.0)
const STEEL := Color(0.62, 0.63, 0.66, 0.35)


# The glass, and in the frame's chin a little ring with two horns: gold while it is on, a dull ember while it isn't (UV.x 2 and up says so).
static func _screen() -> ArrayMesh:
	if _mats.has("mesh"):
		return _mats["mesh"]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var add := func(p: Vector3, uv: Vector2) -> void:
		v.append(p)
		n.append(PLUS)
		u.append(uv)
	var h := GLASS * 0.5
	var y := CHIN + h.y
	for c: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
		add.call(Vector3(c.x * h.x, y + c.y * h.y, -0.002), Vector2(c.x * 0.5 + 0.5, 0.5 - c.y * 0.5))
	var at := Vector3(0, CHIN * 0.46, 0.0006)
	var ring := 20
	for i in ring:
		var a0 := TAU * i / ring
		var a1 := TAU * (i + 1) / ring
		var q := []
		for e: Array in [[a0, 0.0032], [a1, 0.0032], [a1, 0.0044], [a0, 0.0044]]:
			q.append(at + Vector3(sin(e[0]) * e[1], cos(e[0]) * e[1], 0.0))
		for j: int in [0, 3, 2, 0, 2, 1]:
			add.call(q[j], Vector2(2.0, 0.0))
	for s: float in [-1.0, 1.0]:
		var tri := [Vector3(s * 0.0016, 0.0046, 0), Vector3(s * 0.0040, 0.0025, 0), Vector3(s * 0.0044, 0.0072, 0)]
		for j: int in ([0, 1, 2] if s < 0.0 else [0, 2, 1]):
			add.call(at + tri[j], Vector2(2.0, 0.0))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = u
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_mats["mesh"] = m
	return m


static func _build(k: Dictionary, stand: bool) -> void:
	var o := _set_at(stand)          # (z: the front)
	var metal := FK.s(k, "x_steel")
	var shell := FK.s(k, "x_plastic")
	var c := o + Vector3(0, H * 0.5, -D * 0.5)
	# the set: a thin frame of dark metal, its front open for the glass, a lip in to it
	var gc := Vector2(0, CHIN + GLASS.y * 0.5 - H * 0.5)
	FK.casing(metal, c, Vector3(W, H, D), 0.0045, GRAPHITE, Basis(), GLASS, gc)
	var hx := GLASS.x * 0.5
	var y0 := o.y + CHIN
	var y1 := y0 + GLASS.y
	for e: Array in [[Vector3(-hx, y0, 0), Vector3(hx, y0, 0), Vector3.UP], [Vector3(hx, y1, 0), Vector3(-hx, y1, 0), Vector3.DOWN],
			[Vector3(-hx, y1, 0), Vector3(-hx, y0, 0), Vector3.RIGHT], [Vector3(hx, y0, 0), Vector3(hx, y1, 0), Vector3.LEFT]]:
		FK.grp(metal)
		var a: Vector3 = e[0] + Vector3(0, 0, o.z)
		var b: Vector3 = e[1] + Vector3(0, 0, o.z)
		var deep := Vector3(0, 0, -0.0026)
		FK.quad(metal, [a, GRAPHITE, Vector2(0, 0)], [b, GRAPHITE, Vector2(1, 0)], [b + deep, GRAPHITE, Vector2(1, 0.003)], [a + deep, GRAPHITE, Vector2(0, 0.003)], e[2])
	# behind it: a flat back, and the works in a shallow box across its lower half
	var back := o.z - D
	FK.chunk(shell, Vector3(0, o.y + H * 0.5, back - 0.001), Vector3(W - 0.03, H - 0.03, 0.005), 0.002, BACK, Basis(), 0.3)
	var box := Vector3(0.94, 0.40, 0.034)
	var bc := Vector3(0, o.y + 0.055 + box.y * 0.5, back - box.z * 0.5)
	FK.chunk(shell, bc, box, 0.016, BACK, Basis(), 0.7, 5)
	var bz := bc.z - box.z * 0.5
	# slots it breathes through: two rows along the top of the box, ribs with the dark between them
	for r in 2:
		for i in 40:
			var x := lerpf(-0.40, 0.40, i / 39.0)
			_slot(shell, Vector3(x, bc.y + 0.128 - r * 0.034, bz), Vector2(0.0085, 0.024), 0.0014, DARK)
	# where things plug in, sunk in a panel of its own
	var pc := Vector3(-0.30, bc.y - 0.10, bz)
	FK.chunk(shell, pc, Vector3(0.20, 0.072, 0.0035), 0.0015, BACK.lightened(0.05), Basis(), 0.2)
	for i in 4:
		var px := pc.x + 0.068 - i * 0.041
		FK.chunk(metal, Vector3(px, pc.y + 0.008, bz - 0.0016), Vector3(0.027, 0.017, 0.0044), 0.0015, STEEL, Basis(), 0.4, 1)
		FK.chunk(shell, Vector3(px, pc.y + 0.008, bz - 0.0036), Vector3(0.021, 0.010, 0.0016), 0.0006, DARK, Basis(), 0.4, 1)
	for i in 3:
		_round(metal, Vector3(pc.x + 0.05 - i * 0.026, pc.y - 0.021, bz - 0.0016), 0.0065, 0.004, STEEL)
		_round(shell, Vector3(pc.x + 0.05 - i * 0.026, pc.y - 0.021, bz - 0.0054), 0.0032, 0.0008, DARK)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		_round(metal, Vector3(s.x * 0.44, bc.y + s.y * 0.172, bz - 0.0002), 0.0055, 0.0018, STEEL.darkened(0.45))
	if stand:
		_foot(metal, shell, o, back, bz)
	else:
		_bracket(metal, shell, bc, bz)


# A rib standing up from the back: five plain faces.
static func _slot(st: SurfaceTool, at: Vector3, s: Vector2, h: float, col: Color) -> void:
	var p := func(x: float, y: float, z: float) -> Array:
		return [at + Vector3(x * s.x * 0.5, y * s.y * 0.5, -h * z + 0.0002), col, Vector2(x * s.x, y * s.y)]
	FK.grp(st, 0.1)
	FK.quad(st, p.call(-0.8, -0.93, 1), p.call(0.8, -0.93, 1), p.call(0.8, 0.93, 1), p.call(-0.8, 0.93, 1), Vector3.FORWARD)
	for e: Array in [[-1, -1, 1, -1, Vector3.DOWN], [1, 1, -1, 1, Vector3.UP], [-1, 1, -1, -1, Vector3.LEFT], [1, -1, 1, 1, Vector3.RIGHT]]:
		FK.grp(st, 0.1)
		FK.quad(st, p.call(e[0], e[1], 0), p.call(e[2], e[3], 0), p.call(e[2] * 0.8, e[3] * 0.93, 1), p.call(e[0] * 0.8, e[1] * 0.93, 1), e[4])


# A disc with a rounded rim facing the back.
static func _round(st: SurfaceTool, at: Vector3, r: float, h: float, col: Color) -> void:
	FK.into(st, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), at), func(t: SurfaceTool) -> void:
		FK.turn(t, [[r, -0.001, col], [r, h * 0.6, col], [r * 0.86, h, col], [0.0, h, col]], 18))


# One slim neck, leaning back a little, on a plate with soft corners, felt under it.
static func _foot(metal: SurfaceTool, shell: SurfaceTool, o: Vector3, back: float, bz: float) -> void:
	_plate(metal, Vector3(0, 0.0025, 0), Vector2(0.25, 0.125), 0.055, 0.011, GRAPHITE)
	_plate(shell, Vector3(0, 0.0, 0), Vector2(0.235, 0.11), 0.045, 0.0028, DARK)
	var z0 := back - 0.019
	var hold := Vector3(0, o.y + 0.13, bz - 0.006)
	FK.chunk(metal, hold, Vector3(0.20, 0.13, 0.013), 0.004, GRAPHITE, Basis(), 0.6)
	var a := Vector3(0, 0.0125, z0 - 0.026)
	var b := Vector3(0, o.y + 0.10, bz - 0.0055)
	var up := (b - a).normalized()
	var bas := Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up))
	FK.chunk(metal, (a + b) * 0.5, Vector3(0.115, a.distance_to(b) + 0.006, 0.012), 0.0045, GRAPHITE, bas, 0.5)
	FK.chunk(metal, a + Vector3(0, 0.003, 0), Vector3(0.150, 0.010, 0.036), 0.004, GRAPHITE, Basis(), 0.5)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		_round(metal, hold + Vector3(s.x * 0.075, s.y * 0.045, -0.0064), 0.006, 0.002, STEEL)


# A flat plate with round corners and a rolled top edge, its underside at `at`.
static func _plate(st: SurfaceTool, at: Vector3, half: Vector2, r: float, h: float, col: Color) -> void:
	var line := func(inset: float) -> Array:
		var q := []
		for c in 4:
			var mid := Vector2([1, -1, -1, 1][c] * (half.x - r), [1, 1, -1, -1][c] * (half.y - r))
			for i in 9:
				var a := PI * 0.5 * (c + i / 8.0)
				q.append(mid + Vector2(cos(a), sin(a)) * (r - inset))
		return q
	var e := minf(0.004, h * 0.45)
	var rows := [[0.0, 0.0], [0.0, h - e]]
	for i in range(1, 5):
		var a := PI * 0.5 * i / 4.0
		rows.append([e * (1.0 - cos(a)), h - e + e * sin(a)])
	FK.grp(st)
	for j in rows.size() - 1:
		var p: Array = line.call(rows[j][0])
		var q: Array = line.call(rows[j + 1][0])
		for i in p.size():
			var i1 := (i + 1) % p.size()
			var out: Vector2 = p[i] - Vector2(clampf(p[i].x, -half.x + r, half.x - r), clampf(p[i].y, -half.y + r, half.y - r))
			var u0 := 0.03 * i
			FK.quad(st, _on(at, p[i], rows[j][1], col, u0), _on(at, p[i1], rows[j][1], col, u0 + 0.03), _on(at, q[i1], rows[j + 1][1], col, u0 + 0.03), _on(at, q[i], rows[j + 1][1], col, u0),
					Vector3(out.x, 0.02 * j, out.y))
	for top: bool in [true, false]:
		if top:
			pass   # (its smooth edge runs on into the top)
		else:
			FK.grp(st)
		var y: float = rows[-1][1] if top else 0.0
		var q: Array = line.call(rows[-1][0] if top else 0.0)
		for i in q.size():
			var i1 := (i + 1) % q.size()
			FK.tri(st, [at + Vector3(0, y, 0), col, Vector2.ZERO], [at + Vector3(q[i].x, y, q[i].y), col, q[i]], [at + Vector3(q[i1].x, y, q[i1].y), col, q[i1]], Vector3.UP if top else Vector3.DOWN)


static func _on(at: Vector3, p: Vector2, y: float, col: Color, u: float) -> Array:
	return [at + Vector3(p.x, y, p.y), col, Vector2(u, y)]


# What it hangs by: a plate on the wall, two rails down the back of the set.
static func _bracket(metal: SurfaceTool, shell: SurfaceTool, bc: Vector3, bz: float) -> void:
	var wall := -0.084 * 0.5
	var deep := bz - wall
	FK.chunk(metal, Vector3(0, bc.y + 0.02, wall + 0.0035), Vector3(0.44, 0.20, 0.007), 0.002, STEEL.darkened(0.55), Basis(), 0.3)
	for s: float in [-1.0, 1.0]:
		FK.chunk(metal, Vector3(s * 0.15, bc.y + 0.01, wall + 0.004 + deep * 0.5), Vector3(0.028, 0.30, deep - 0.002), 0.002, STEEL.darkened(0.45), Basis(), 0.5)
	FK.chunk(shell, Vector3(0, bc.y - 0.155, wall + deep * 0.5), Vector3(0.05, 0.03, deep * 0.8), 0.003, DARK, Basis(), 0.5)


# ---------------------------------------------------------------- the picture

static func material() -> ShaderMaterial:
	if not _mats.has("screen"):
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = SCREEN.replace("PICTURE", load("res://scripts/flat_tv_shows.gd").PICTURE)
		_mats["screen"] = m
	return _mats["screen"]


# (fx_warmup.gd draws each once behind the menus)
static func materials() -> Array:
	return [material()]


const SCREEN := """
shader_type spatial;
uniform float on = 0.0;      // 0 dark glass .. 1 the picture
uniform int program = 0;
PICTURE
void fragment() {
	vec2 q = vec2((UV.x - 0.5) * 1.7778, 0.5 - UV.y);     // the picture: 1 high, 0 in its middle, y up
	float w = max(fwidth(q.y), 0.0005);                 // how much of it one dot of ours covers
	// dark glass, and in it the soft bright shape of a tall window or two, moving as one walks by (by the way it looks, not where it
	// stands; lit like anything else, so a dark room has none)
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float round_ = atan(r.x, r.z) * 2.0;
	float pane = smoothstep(0.30, 0.62, sin(round_ * 2.0 + 0.9)) * (0.72 + 0.28 * smoothstep(0.02, 0.10, abs(sin(round_ + 0.45) - 0.7071)));
	pane *= smoothstep(-0.42, -0.24, r.y) * (1.0 - smoothstep(0.22, 0.44, r.y));
	float skim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = vec3(0.012, 0.012, 0.015) + vec3(0.070, 0.074, 0.082) * pane * (0.55 + skim) * (1.0 - 0.7 * on);
	ROUGHNESS = 0.16;
	SPECULAR = 0.6;
	if (UV.x > 1.5) {
		// the ring with the horns in the chin
		ALBEDO = vec3(0.03);
		ROUGHNESS = 0.5;
		EMISSION = mix(vec3(0.20, 0.018, 0.006), vec3(0.95, 0.60, 0.16), smoothstep(0.0, 0.3, on));
	} else if (on > 0.0) {
		float up = smoothstep(0.12, 0.9, on);
		vec3 c = clamp(show(q * mix(1.05, 1.0, up), TIME, w), vec3(0.0), vec3(1.0));
		c *= 1.0 - 0.22 * smoothstep(0.35, 1.05, length(q * vec2(0.9, 1.35)));
		c = c * c * (1.0 + 0.45 * c);      // painted in the eye's own steps; light from here on, the brights a little over
		EMISSION = c * 1.25 * up + vec3(0.006, 0.007, 0.010) * smoothstep(0.0, 0.15, on);
	}
}
"""
