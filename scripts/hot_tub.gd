# The hot tub (Dec 25), a "building" kind, a structure you can't be: a molded shell in a cabinet of boards or stone, steps up to
# it, water one really gets into, jets that bubble, lights under the water, steam over it.
# Any size: like the nets (net_courts.gd) it is made again at its size, never stretched (Tub, fit()): x and z how big it is with
# its steps, y how high its rim. Boards, stones, rim and nozzles stay as they are, there are only more of them, and more seats.
#   in it: water_deep.gd's own water, so wading, floating, the ripples and what they say about fair play are as anywhere (the
#     sheet has no bed: the shell is its floor). One steps over the rim onto a seat and into the well in the middle. The way out is
#     a step up, or a leap: the surface is never more than UNDER below the rim, and one leaves water as if one stood on it.
#   its settings, map keys (map_data.gd; absent: as it comes):
#     "tub_lights"  absent: on, "off", "dusk": from dusk to dawn, as the street lamps have it (lamp.gd `darkness`)
#     "tub_color"   absent: changes slowly through all of them, or one of COLORS
#     "tub_jets"    absent: running, "off"
#   its button: a power trigger built into the panel by the steps (power_links.gd has it on a link of its own, or on the tub's):
#     X turns jets and lights off, or all of it on. Any other trigger linked to the tub does the same.
# Nothing is sent but that press: colors run by the wall clock, the lights by the map's hour, the jets by the map and the press.
# The jets, the froth and the steam know nothing of who is in the water. All of it is drawn alike on every graphics setting: froth
# hides what lies under it, so nobody may have less of it.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const CP = preload("res://scripts/classic_props.gd")
const MS = preload("res://scripts/medieval_shapes.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const Firepit = preload("res://scripts/firepit.gd")

const KINDS := {"hot_tub": "Hot tub (get in)"}
const LOOKS := {"hot_tub": ["Cedar", "Gray fieldstone", "Dark wood", "Tan sandstone"]}
const LIGHTS := ["", "off", "dusk"]
const LIGHT_NAMES := ["On", "Off", "Dusk to dawn"]
const COLOR_KEYS := ["", "blue", "aqua", "green", "violet", "pink", "red", "amber", "white"]
const COLOR_NAMES := ["Changing slowly", "Blue", "Aqua", "Green", "Violet", "Pink", "Red", "Amber", "Warm white"]
const COLORS := {"blue": Color(0.12, 0.32, 1.0), "aqua": Color(0.08, 0.82, 0.95), "green": Color(0.12, 0.9, 0.35), "violet": Color(0.5, 0.18, 1.0), "pink": Color(1.0, 0.25, 0.65),
		"red": Color(1.0, 0.1, 0.08), "amber": Color(1.0, 0.52, 0.1), "white": Color(1.0, 0.86, 0.68)}
const ROUND := ["blue", "aqua", "green", "amber", "pink", "violet"]   # (what it changes through)
const EACH := 9.0          # s a color, fading into the next all the while

# m; all first guesses
const ACROSS := 2.5        # the cabinet, square, at size 1
const RIM := 0.86          # how high its rim is
const TREAD := 0.3         # how deep a step is
const RISE := 0.3          # ...and how high at most
const STEPS_WIDE := 1.0
const UNDER := 0.11        # the water's surface under the rim
const FLOOR := 0.07        # the well's floor over the ground
const DEEPEST := 2.35      # the most water (water_deep.gd MOST)
const DROP := 0.53         # from the rim down to a seat
const CORNER := 0.42
const WAKES := 1.6         # s the lights and jets take to come up or go
const ENERGY := 1.15       # the light it throws round it
const RANGE := 4.2
const SPOUTS := 14         # the most seats (the water's shader has room for as many)
const KEPT := 12

static var _cache := {}
static var _sized := []
static var _shaders := {}
static var _mats := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func looks(kind: String) -> Array:
	return LOOKS.get(kind, [])


static func clean_lights(v) -> String:
	return v if typeof(v) == TYPE_STRING and v in LIGHTS else ""


static func clean_color(v) -> String:
	return v if typeof(v) == TYPE_STRING and v in COLOR_KEYS else ""


static func clean_jets(v) -> String:
	return "off" if typeof(v) == TYPE_STRING and v == "off" else ""


# As a map piece has it.
static func set_up(n: Node, p: Dictionary) -> void:
	if n is Tub:
		n.lights = clean_lights(p.get("tub_lights"))
		n.color = clean_color(p.get("tub_color"))
		n.jets = clean_jets(p.get("tub_jets"))
		n.settle()


# Its link: the other way round while `on`.
static func flip(n: Node, on: bool) -> void:
	if n is Tub:
		n.flipped = on


# The trigger in its panel (null: none).
static func button(n: Node) -> Node3D:
	return n.button if n is Tub and is_instance_valid(n.button) else null


static func size(kind: String) -> Vector3:
	return _built(kind, 0, Vector3.ONE)["size"]


static func make(kind: String, look := 0) -> Node3D:
	var root := Tub.new()
	root.name = "HotTub"
	root.kind = kind
	root.look = clampi(look, 0, looks(kind).size() - 1)
	_fill(root, root, Vector3.ONE)
	return root


static func fit(root: Tub) -> void:
	var s := root.scale
	root.made_at = s
	for c in root.get_children():
		if c.has_meta(&"tub_part"):
			root.remove_child(c)
			if root.is_inside_tree():
				c.queue_free()
			else:
				c.free()
	if s.is_equal_approx(Vector3.ONE):
		_fill(root, root, Vector3.ONE)
	else:
		var real := Node3D.new()
		real.name = "Fit"
		real.set_meta(&"tub_part", true)
		real.scale = Vector3.ONE / Vector3(maxf(s.x, 0.001), maxf(s.y, 0.001), maxf(s.z, 0.001))
		_fill(root, real, s)
		root.add_child(real)
	root.settle()


# ---------------------------------------------------------------- one that stands on a map

class Tub extends Node3D:
	const Lamps = preload("res://scripts/lamp.gd")
	@export var kind := ""
	@export var look := 0
	@export var made_at := Vector3.ONE
	var lights := ""
	var color := ""
	var jets := ""
	var flipped := false
	var glow := -1.0        # how far up the lights are, and the jets (0..1)
	var boil := -1.0
	var button: Node3D
	var shell: ShaderMaterial
	var water: ShaderMaterial
	var swallow: ShaderMaterial
	var bubbles: ShaderMaterial
	var foam: MeshInstance3D
	var light: OmniLight3D
	var sound: AudioStreamPlayer3D
	var _told := Vector2(-1, -1)

	func _init() -> void:
		set_notify_local_transform(true)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and kind != "" and not scale.is_equal_approx(made_at):
			load("res://scripts/hot_tub.gd").fit(self)

	# [are the lights on, do the jets run]
	func wants() -> Array:
		var dark: bool = Lamps.darkness >= Lamps.DUSK
		var lit := lights == "" or (lights == "dusk" and dark)
		var run := jets == ""
		if flipped:   # (whatever of it goes is turned off; if nothing does, all of it on)
			var any := lit or run
			return [not any, not any]
		return [lit, run]

	func settle() -> void:   # (put as it should be, at once)
		glow = -1.0
		boil = -1.0
		_told = Vector2(-1, -1)
		_process(0.0)

	static func color_now(which: String, t: float) -> Color:
		var H = load("res://scripts/hot_tub.gd")
		if H.COLORS.has(which):
			return H.COLORS[which]
		var u := fposmod(t / H.EACH, float(H.ROUND.size()))
		var i := int(u)
		return (H.COLORS[H.ROUND[i]] as Color).lerp(H.COLORS[H.ROUND[(i + 1) % H.ROUND.size()]], smoothstep(0.35, 1.0, u - i))

	func _process(delta: float) -> void:
		if shell == null:
			return
		var w := wants()
		var g := 1.0 if w[0] else 0.0
		var b := 1.0 if w[1] else 0.0
		var step: float = delta / load("res://scripts/hot_tub.gd").WAKES
		glow = g if glow < 0.0 else move_toward(glow, g, step)
		boil = b if boil < 0.0 else move_toward(boil, b, step)
		var haze: float = load("res://scripts/water_deep.gd")._haze
		if swallow.get_shader_parameter("haze") != haze:
			swallow.set_shader_parameter("haze", haze)
		if boil != _told.y:
			water.set_shader_parameter("jets", boil)
			shell.set_shader_parameter("jets", boil)
			bubbles.set_shader_parameter("jets", boil)
			foam.visible = boil > 0.0
			if sound != null:
				sound.volume_db = lerpf(-42.0, -20.0, sqrt(boil))
				if (boil > 0.0) != sound.playing and sound.is_inside_tree():
					sound.playing = boil > 0.0
		if glow != _told.x:
			light.visible = glow > 0.0
			light.light_energy = load("res://scripts/hot_tub.gd").ENERGY * glow
			for m: ShaderMaterial in [water, shell, bubbles]:
				m.set_shader_parameter("glow", glow)
		if glow > 0.0 and (color == "" or glow != _told.x):
			var c := color_now(color, Time.get_unix_time_from_system() if is_inside_tree() else 0.0)
			light.light_color = c.lerp(Color.WHITE, 0.12)
			for m: ShaderMaterial in [water, shell, bubbles]:
				m.set_shader_parameter("glow_col", c)
		_told = Vector2(glow, boil)

	func _ready() -> void:
		_told = Vector2(-1, -1)


# ---------------------------------------------------------------- its outline

# A rectangle with round corners, clockwise from above from its (-x, -z) corner, `inn` in from the cabinet's own; every ring has as
# many points, so one can be drawn to the next.
class Plan:
	var h: Vector2      # half of it
	var r: float
	var long := 28      # points on a side
	var bend := 8       # ...and round a corner
	var poly := PackedVector2Array()
	var rounded := true

	func _init(half := Vector2.ONE, corner := 0.0, sides := 28) -> void:
		h = half
		r = minf(corner, minf(h.x, h.y) * 0.95)
		long = sides

	func ring(inn: float) -> PackedVector2Array:
		var q := (h - Vector2.ONE * inn).max(Vector2.ONE * 0.02)
		var c := clampf(r - inn * 0.55, minf(0.07, minf(q.x, q.y) * 0.5), minf(q.x, q.y))
		var out := PackedVector2Array()
		for i in 4:
			var m: Vector2 = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)][i] * (q - Vector2.ONE * c)
			var a0 := PI + PI * 0.5 * i
			for j in bend:
				var a := a0 + PI * 0.5 * j / bend
				out.append(m + Vector2(cos(a), sin(a)) * c)
			var from := m + Vector2(cos(a0 + PI * 0.5), sin(a0 + PI * 0.5)) * c
			var n: Vector2 = [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)][i] * (q - Vector2.ONE * c)
			var to := n + Vector2(cos(a0 + PI * 0.5), sin(a0 + PI * 0.5)) * c
			for j in long:
				out.append(from.lerp(to, float(j) / long))
		return out

	# (water_deep.gd: how far outside it a spot is, less than 0 within)
	func out(x: float, z: float) -> float:
		var q := Vector2(absf(x), absf(z)) - h + Vector2.ONE * r
		return q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - r


# The way round a ring: where one is `s` metres along it, and which way is out there.
class Way:
	var pts: PackedVector2Array
	var at := PackedFloat32Array()
	var all := 0.0

	func _init(ring: PackedVector2Array) -> void:
		pts = ring
		for i in pts.size():
			at.append(all)
			all += pts[i].distance_to(pts[(i + 1) % pts.size()])

	func spot(s: float) -> Array:
		s = fposmod(s, all)
		var i := clampi(at.bsearch(s, false) - 1, 0, pts.size() - 1)
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var d := (b - a).normalized()
		return [a + d * (s - at[i]), Vector2(d.y, -d.x)]

	# (its way out turning smoothly from one stretch into the next: what is laid along it, a hand wide, never folds over itself)
	func soft(s: float) -> Array:
		s = fposmod(s, all)
		var n := pts.size()
		var i := clampi(at.bsearch(s, false) - 1, 0, n - 1)
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var out := func(j: int) -> Vector2:
			var d := (pts[(j + 1) % n] - pts[posmod(j - 1, n)]).normalized()
			return Vector2(d.y, -d.x)
		var f := (s - at[i]) / maxf(a.distance_to(b), 0.00001)
		return [a.lerp(b, f), ((out.call(i) as Vector2).lerp(out.call((i + 1) % n), f)).normalized()]

	# How far round it the point nearest this one is.
	func near(p: Vector2) -> float:
		var best := INF
		var out := 0.0
		for i in pts.size():
			var a := pts[i]
			var b := pts[(i + 1) % pts.size()]
			var q := Geometry2D.get_closest_point_to_segment(p, a, b)
			if q.distance_squared_to(p) < best:
				best = q.distance_squared_to(p)
				out = at[i] + a.distance_to(q)
		return out


static func dims(s: Vector3) -> Dictionary:
	var h := maxf(RIM * s.y, 0.2)
	var steps := clampi(ceili(h / RISE) - 1, 1, 40)
	var tread := TREAD if s.y >= 1.0 or s.z >= 1.0 else maxf(TREAD * clampf(s.z * 1.4, 0.3, 1.0), 0.09)
	var over := 0.05     # the coping's overhang
	var full := Vector2(ACROSS + over * 2.0, ACROSS + over * 2.0 + 2.0 * TREAD) * Vector2(s.x, s.z)
	tread = minf(tread, full.y * 0.35 / steps)   # (a high one on a short stretch: a steeper stair, the tub before the steps)
	var half := (Vector2(full.x, full.y - steps * tread) * 0.5 - Vector2.ONE * over).max(Vector2.ONE * 0.12)
	var small := minf(half.x, half.y)
	var k := clampf(small / 0.9, 0.12, 1.0)      # (a little one has thinner everything)
	var deep := minf(h - UNDER * minf(h / 0.6, 1.0) - minf(FLOOR, h * 0.2), DEEPEST)
	var top := h - UNDER * minf(h / 0.6, 1.0)
	return {"h": h, "half": half, "k": k, "steps": steps, "tread": tread, "over": over * minf(k * 1.5, 1.0), "z": -steps * tread * 0.5, "top": top, "floor": top - deep,
			"seat": maxf(h - DROP, top - deep * 0.62), "corner": CORNER * k, "wide": minf(STEPS_WIDE, half.x * 1.3)}


# ---------------------------------------------------------------- putting one together

static func _fill(root: Tub, to: Node3D, s: Vector3) -> void:
	var c := _built(root.kind, root.look, s)
	var d: Dictionary = c["dims"]
	var part := func(n: Node, name: String) -> void:
		n.name = name
		n.set_meta(&"tub_part", true)
		to.add_child(n)
	for e: Array in c["meshes"]:
		var mi := MeshInstance3D.new()
		mi.mesh = e[1]
		mi.material_override = _material(e[0])
		if FK.owns(e[0]):
			FK.dress(mi, e[0])
		else:
			mi.set_meta("no_grime", true)
		part.call(mi, str(e[0]).to_pascal_case())
	var shell := ShaderMaterial.new()
	shell.shader = _shader("shell", SHELL)
	shell.set_shader_parameter("top_y", d["top"])
	shell.set_shader_parameter("shade", [Color("e9e4da"), Color("dfe6ea"), Color("d9dde0"), Color("efe6d6")][root.look])
	shell.set_shader_parameter("vein", [Color("bfae95"), Color("8fa7b8"), Color("8e979f"), Color("c9b28d")][root.look])
	var eyes: Array = c["eyes"]
	var ea := PackedVector3Array(eyes)
	ea.resize(8)
	shell.set_shader_parameter("eye", ea)
	shell.set_shader_parameter("eyes", eyes.size())
	var sm := MeshInstance3D.new()
	sm.mesh = c["shell"]
	sm.material_override = shell
	sm.set_meta("no_grime", true)
	part.call(sm, "Shell")
	root.shell = shell
	var body := StaticBody3D.new()
	body.collision_layer = 1
	for e: Array in c["shapes"]:
		var cs := CollisionShape3D.new()
		cs.shape = e[0]
		cs.transform = e[1]
		body.add_child(cs)
	part.call(body, "Body")
	# the wall round the water, on its inside: no step up out of it, or one ran straight across to the far rim. One jumps out,
	# as out of any pool (a shallow little one is stepped out of)
	var lining := StaticBody3D.new()
	lining.collision_layer = 1
	if float(d["h"]) > 0.45:
		lining.set_meta("no_step", true)
	for e: Array in c["lining"]:
		var cs := CollisionShape3D.new()
		cs.shape = e[0]
		cs.transform = e[1]
		lining.add_child(cs)
	part.call(lining, "Lining")

	# the water, with materials of its own: the lights and the jets are in them
	var Deep: GDScript = load("res://scripts/water_deep.gd")
	var wp: Plan = c["water"]
	var deep: float = float(d["top"]) - float(d["floor"]) + Deep.DOWN
	var w = Deep.make(Vector3(wp.h.x * 2.0, 0.0, wp.h.y * 2.0), 2, deep, true, true, wp)
	if w.has_node("Pick"):
		w.get_node("Pick").free()   # (a click on it means the tub)
	w.position = Vector3(0, d["floor"], d["z"])
	var first: ShaderMaterial = w._mesh.material_override.duplicate()
	var second := ShaderMaterial.new()
	second.shader = _shader("water", water_code())
	for u in ["flow", "calm", "top_y", "bed_y", "thin"]:
		second.set_shader_parameter(u, w.surface.get_shader_parameter(u))
	second.set_shader_parameter("rings", 0)
	var sp := PackedVector2Array(c["spouts"])
	second.set_shader_parameter("spouts", mini(sp.size(), SPOUTS))
	sp.resize(SPOUTS)
	second.set_shader_parameter("spout", sp)
	first.next_pass = second
	w._mesh.material_override = first
	w.surface = second
	w._mesh.set_meta("no_grime", true)
	part.call(w, "Bath")
	root.water = second
	root.swallow = first

	var bub := ShaderMaterial.new()
	bub.shader = _shader("bubbles", BUBBLES)
	bub.render_priority = -2   # (before the water over them)
	var bm := MeshInstance3D.new()
	bm.mesh = c["bubbles"]
	bm.material_override = bub
	bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bm.set_meta("no_grime", true)
	part.call(bm, "Bubbles")
	root.bubbles = bub
	root.foam = bm
	var steam := MeshInstance3D.new()
	steam.mesh = c["steam"]
	steam.material_override = _mat("steam")
	steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	steam.set_meta("no_grime", true)
	part.call(steam, "Steam")

	var l := OmniLight3D.new()
	l.omni_range = clampf(RANGE * maxf(wp.h.x, wp.h.y), 1.5, 9.0)
	l.shadow_enabled = false
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = Vector3(0, float(d["top"]) + 0.35, d["z"])
	part.call(l, "Light")
	root.light = l
	var a := AudioStreamPlayer3D.new()
	a.stream = load("res://scripts/waterfall.gd")._rush(false)
	a.bus = load("res://scripts/sfx.gd").BUS
	a.volume_db = -20.0
	a.pitch_scale = 0.85
	a.unit_size = 2.2
	a.max_distance = 14.0
	a.autoplay = true
	a.position = Vector3(0, d["top"], d["z"])
	part.call(a, "Sound")
	root.sound = a
	root.button = null
	if c.has("button"):
		var b: Node3D = load("res://scripts/power_triggers.gd").make("power_button_modern", 1)
		b.transform = c["button"]
		part.call(b, "Button")
		root.button = b


# (the mesh of it all, and where things go; one of each look and size is kept)
static func _built(kind: String, look: int, s: Vector3) -> Dictionary:
	var unit := s.is_equal_approx(Vector3.ONE)
	var key := "%s%d %.4f %.4f %.4f" % [kind, look, s.x, s.y, s.z]
	if _cache.has(key):
		return _cache[key]
	var d := dims(s)
	var k := {}
	var out := {"dims": d, "shapes": [], "lining": [], "eyes": []}
	var half: Vector2 = d["half"]
	var plan := Plan.new(half, d["corner"], clampi(int(maxf(half.x, half.y) * 22.0), 6, 60))
	var kk := {}
	var inner := {}
	_shell(inner, out, plan, d)
	_cabinet(kk, out, plan, d, look)
	FK.place(k, Transform3D(Basis(), Vector3(0, 0, d["z"])), func(q: Dictionary) -> void:
		_fittings(q, out, plan, d))
	for b: String in kk:   # (built where it stands already)
		k[b + "|own"] = kk[b]
	_steps(k, out, plan, d, look)
	var meshes := []
	var names := k.keys()
	names.sort()
	var box := AABB()
	for b: String in names:
		var mesh := CP._end(k[b], true)
		if mesh.get_surface_count() == 0:
			continue
		box = mesh.get_aabb() if meshes.is_empty() else box.merge(mesh.get_aabb())
		meshes.append([b.get_slice("|", 0), mesh])
	out["meshes"] = meshes
	out["shell"] = CP._end(inner["shell"], true)
	out["water"] = _water_plan(plan, d)
	out["bubbles"] = _bubbles(out, plan, d)
	out["steam"] = _steam(d)
	out["size"] = Vector3(maxf(-box.position.x, box.end.x) * 2.0, box.end.y, maxf(-box.position.z, box.end.z) * 2.0)
	_cache[key] = out
	if not unit:
		_sized.append(key)
		if _sized.size() > KEPT:
			_cache.erase(_sized.pop_front())
	return out


# ---------------------------------------------------------------- the shell

# From the lip over the cabinet down: [how far in, how high, how much of a seat's shape it takes]
static func _profile(d: Dictionary) -> Array:
	var k: float = d["k"]
	var h: float = d["h"]
	var seat: float = d["seat"]
	var fl: float = d["floor"]
	var p := [[0.1, h - 0.004, 0.0], [0.112, h + 0.01, 0.0], [0.15, h + 0.014, 0.0], [0.19, h + 0.008, 0.0], [0.212, h - 0.012, 0.0], [0.222, h - 0.05, 0.0],
			[0.232, lerpf(h - 0.05, seat, 0.35), 0.35], [0.262, lerpf(h - 0.05, seat, 0.72), 0.9], [0.302, seat + 0.05, 1.0], [0.35, seat + 0.008, 1.0], [0.43, seat - 0.008, 1.0], [0.55, seat - 0.002, 1.0],
			[0.63, seat + 0.002, 0.75], [0.672, seat - 0.016, 0.3], [0.7, seat - 0.06, 0.0], [0.735, lerpf(seat, fl, 0.7), 0.0], [0.765, fl + 0.03, 0.0], [0.81, fl, 0.0]]
	var most := minf((d["half"] as Vector2).x, (d["half"] as Vector2).y)
	var room := minf(1.0, (most - 0.05) / 0.9)
	for e: Array in p:
		e[0] = float(e[0]) * minf(k, room)
	return p


static func _seats(plan: Plan, d: Dictionary) -> int:
	return clampi(roundi(Way.new(plan.ring(0.45 * float(d["k"]))).all / 0.86), 3, SPOUTS)


static func _shell(k: Dictionary, out: Dictionary, plan: Plan, d: Dictionary) -> void:
	k["shell"] = SurfaceTool.new()
	var st: SurfaceTool = k["shell"]
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prof := _profile(d)
	var z := float(d["z"])
	var rings := []
	for e: Array in prof:
		rings.append(plan.ring(e[0]))
	var n := _seats(plan, d)
	var way := Way.new(plan.ring(0.45 * float(d["k"])))
	var m: int = way.pts.size()
	# where each point of a ring lies between two seats: 0 on the hump that parts them, 0.5 in the middle of one
	var from := way.near(Vector2(0, plan.h.y)) - way.all / n * 0.5   # (a seat's middle faces the steps)
	var hump := PackedFloat32Array()
	for i in m:
		var u := fposmod((way.at[i] - from) / way.all * n, 1.0)
		hump.append(pow(absf(cos(PI * u)), 10.0))
	var ks: float = d["k"]
	MS._sheet(st, prof.size() - 1, m, func(i: int, j: int) -> Array:
		var q: Vector2 = rings[i][j % m]
		var y: float = float(prof[i][1]) + 0.055 * ks * hump[j % m] * float(prof[i][2])
		return [Vector3(q.x, y, q.y + z), Color(float(prof[i][2]) * hump[j % m], 0, 0), Vector2(float(j) / m, float(i))], func(p: Vector3) -> Vector3: return Vector3(-p.x, 0.6, -(p.z - z)), 0.3)
	var last: PackedVector2Array = rings[-1]   # (the well's floor)
	FK.grp(st, 0.3)
	var mid := [Vector3(0, float(prof[-1][1]), z), Color.BLACK, Vector2.ZERO]
	for j in m:
		var a := last[j]
		var b := last[(j + 1) % m]
		FK.tri(st, mid, [Vector3(a.x, prof[-1][1], a.y + z), Color.BLACK, Vector2(1, 0)], [Vector3(b.x, prof[-1][1], b.y + z), Color.BLACK, Vector2(0, 1)], Vector3.UP)
	# what one stands on: the wall round it, the seats, the well
	var shapes: Array = out["shapes"]
	var wall: float = float(prof[5][0])
	var pan: float = float(prof[13][0])
	var lining := 0.04 * float(d["k"])
	_belt(shapes, plan, -float(d["over"]), wall - lining, 0.0, d["h"], z)
	_belt(out["lining"], plan, wall - lining, wall, 0.0, d["h"], z)
	_belt(shapes, plan, wall, pan, 0.0, d["seat"], z)
	var hole := plan.ring(pan)
	var few := PackedVector3Array()
	for i in range(0, hole.size(), 4):
		for y: float in [0.0, float(d["floor"])]:
			few.append(Vector3(hole[i].x, y, hole[i].y + z))
	_hull(shapes, few)
	# where the jets come up, and the lights' eyes
	var spouts := []
	var seats := []
	for i in n:
		var a := way.spot(from + way.all / n * (i + 0.5))
		var nrm: Vector2 = a[1]
		var back: Vector2 = Way.new(plan.ring(float(prof[7][0]))).pts[0]
		var w2 := Way.new(plan.ring(float(prof[7][0])))
		var on := w2.spot(w2.near(a[0] + nrm))
		back = on[0]
		seats.append([back, on[1]])
		spouts.append(back - (on[1] as Vector2) * 0.24 * ks)
	out["spouts"] = spouts
	out["seats"] = seats
	var well := Way.new(plan.ring(float(prof[14][0]) + 0.012 * ks))
	var ne := 4 if way.all < 9.0 else 8
	out["wells"] = []
	for i in ne:
		var a := well.spot(well.near(Vector2.ZERO) + well.all * (i + 0.5) / ne)
		var y := lerpf(float(d["seat"]), float(d["floor"]), 0.5)
		out["eyes"].append(Vector3(a[0].x, y, a[0].y + z))
		out["wells"].append([a[0], a[1], y])


# A belt of solid blocks round the outline, from `a` in to `b` in.
static func _belt(shapes: Array, plan: Plan, a: float, b: float, y0: float, y1: float, z: float) -> void:
	var p := plan.ring(a)
	var q := plan.ring(b)
	var cuts := []
	for side in 4:
		var o := side * (plan.bend + plan.long)
		for j in 3:
			cuts.append(o + int(plan.bend * j / 3.0))
		cuts.append(o + plan.bend)
	for i in cuts.size():
		var i0: int = cuts[i]
		var i1: int = cuts[(i + 1) % cuts.size()]
		var pts := PackedVector3Array()
		for v: Vector2 in [p[i0], p[i1], q[i0], q[i1]]:
			pts.append(Vector3(v.x, y0, v.y + z))
			pts.append(Vector3(v.x, y1, v.y + z))
		_hull(shapes, pts)


static func _hull(shapes: Array, pts: PackedVector3Array) -> void:
	var cv := ConvexPolygonShape3D.new()
	cv.points = pts
	shapes.append([cv, Transform3D()])


static func _box(shapes: Array, c: Vector3, s: Vector3, bas := Basis()) -> void:
	var b := BoxShape3D.new()
	b.size = s
	shapes.append([b, Transform3D(bas, c)])


static func _water_plan(plan: Plan, d: Dictionary) -> Plan:
	# (it reaches a hair into the shell: no gap shows at its edge)
	var inn: float = float(_profile(d)[5][0]) - 0.006 * float(d["k"])
	var ring := plan.ring(inn)
	var w := Plan.new(plan.h - Vector2.ONE * inn, clampf(plan.r - inn * 0.55, 0.02, 9.0), 1)
	w.r = minf(clampf(plan.r - inn * 0.55, 0.005, 9.0), minf(w.h.x, w.h.y))
	var last := Vector2.INF
	for i in ring.size():
		if (i % (plan.bend + plan.long)) <= plan.bend and ring[i].distance_to(last) > 0.0005:
			w.poly.append(ring[i])
			last = ring[i]
	return w


# ---------------------------------------------------------------- the cabinet

const TIMBER := {0: "x_stave", 2: "x_stave"}
const WOOD := {0: Color(0.70, 0.40, 0.22, 1.0), 2: Color(0.25, 0.17, 0.125, 1.0)}
const ROCK := {1: [Color(0.52, 0.51, 0.49), Color(0.43, 0.43, 0.43), Color(0.58, 0.55, 0.5)], 3: [Color(0.72, 0.59, 0.43), Color(0.65, 0.51, 0.36), Color(0.78, 0.67, 0.51)]}


static func _tone(c: Color, h: float, by := 0.16) -> Color:
	var o := c.lightened((h - 0.5) * by) if h > 0.5 else c.darkened((0.5 - h) * by * 1.3)
	o.a = c.a
	return o


static func _cabinet(k: Dictionary, _out: Dictionary, plan: Plan, d: Dictionary, look: int) -> void:
	var h: float = d["h"]
	var z: float = d["z"]
	var way := Way.new(plan.ring(0.0))
	var ks: float = d["k"]
	# what is behind the boards and between the stones
	var back := Way.new(plan.ring((0.034 if look in WOOD else 0.045) * ks))
	var dark := Color(0.09, 0.075, 0.065, 0.2) if look in WOOD else Color(0.36, 0.345, 0.32)
	var m: int = back.pts.size()
	MS._sheet(FK.s(k, "x_plastic" if look in WOOD else "p_stone"), 1, m, func(i: int, j: int) -> Array:
		var q: Vector2 = back.pts[j % m]
		return [Vector3(q.x, 0.0 if i == 0 else h - 0.02, q.y + z), dark, Vector2(back.at[j % m] if j < m else back.all, i * h)], func(p: Vector3) -> Vector3: return Vector3(p.x, 0, p.z - z), 0.4)
	var cope := 0.055 * minf(h / 0.6, 1.0)
	if look in WOOD:
		var col: Color = WOOD[look]
		var wide := maxf(0.115 if look == 0 else 0.15, way.all / 170.0) * maxf(ks, 0.35)
		var n := maxi(roundi(way.all / wide), 8)
		var st := FK.s(k, TIMBER[look])
		for i in n:
			var a := way.spot(way.all * (i + 0.5) / n)
			var c: Vector2 = a[0] - (a[1] as Vector2) * 0.016 * ks
			var o := Vector3(a[1].x, 0, a[1].y)
			var hh := h - cope - 0.03
			F.board(st, Vector3(c.x, 0.03 + hh * 0.5, c.y + z), Vector3(way.all / n - 0.005 * ks, hh, 0.026 * ks), _tone(col, MS._h(i * 3.0, 0.2), 0.3), 1, 0.004 * ks, 0.0, Basis(Vector3.UP.cross(o), Vector3.UP, o), MS._h(i * 7.0, 0.4) * 0.98)
		# a base rail, and the coping: long boards bent round the corners
		_strip(FK.s(k, "x_plastic"), plan, z, 0.0, 1.0, [[-0.004, 0.0], [-0.004, 0.05], [0.02, 0.05], [0.02, 0.0]], Color(0.1, 0.09, 0.085, 0.2), 0.5, false)
		_coping(k, plan, d, TIMBER[look], func(i: int) -> Color: return _tone(col.lightened(0.05), MS._h(i * 5.0, 0.7), 0.2), 1.1, cope, 0.0025, true)
	else:
		var cols: Array = ROCK[look]
		var st := FK.s(k, "p_stone")
		# (a bigger one of bigger stones too, or there'd be thousands)
		var big := maxf(sqrt(way.all * h / (170.0 * 0.055)), 1.0)
		var rows := maxi(roundi((h - cope) / (0.19 * big)), 1)
		var rh := (h - cope + 0.02) / rows
		var wide := 0.29 * maxf(ks, 0.3) * big
		for r in rows:
			var n := maxi(roundi(way.all / (wide * (0.9 + 0.2 * MS._h(r * 3.0, 0.1)))), 6)
			var cuts := [0.0]
			for i in range(1, n):
				cuts.append((i + (MS._h(i * 5.0 + r * 17.0, 0.3) - 0.5) * 0.55) / n)
			cuts.append(1.0)
			for i in n:
				var s0: float = cuts[i]
				var s1: float = cuts[i + 1]
				var hs := MS._h(i * 11.0 + r * 5.0, 0.6)
				var deep := (0.085 + 0.02 * hs) * ks
				_stone(st, way, way.all * ((s0 + s1) * 0.5 + r * 0.37 / n), z, -0.02 + rh * (r + 0.5), 0.012 * ks * hs - deep * 0.5, Vector3(way.all * (s1 - s0) - 0.008 * ks, rh - 0.009 * ks, deep), 0.022 * ks, _tone(cols[int(hs * 2.99)], MS._h(i * 3.0 + r, 0.8), 0.24), hs)
		_coping(k, plan, d, "p_stone", func(i: int) -> Color: return _tone(cols[2], MS._h(i * 5.0, 0.7), 0.2), 0.55, cope, 0.0045, false)


# A stone laid along the way round, bent with it: its middle `s` along it, y up, `off` out from it. Rough, never wider.
static func _stone(st: SurfaceTool, way: Way, s: float, z: float, y: float, off: float, size: Vector3, r: float, col: Color, seed: float) -> void:
	var h := size * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.98)
	var along := clampi(ceili(size.x / 0.42), 1, 6)
	FK.grp(st, seed)
	for f in 6:
		var ax := f / 2
		var sg := 1.0 if f % 2 == 0 else -1.0
		var u := (ax + 1) % 3
		var w := (ax + 2) % 3
		var cuts := func(a: int) -> Array:
			var e: float = r * 0.7 / h[a]
			var out := [-1.0]
			var many := along if a == 0 else 1
			for i in many + 1:
				out.append(lerpf(-1.0 + e, 1.0 - e, float(i) / many))
			return out + [1.0]
		var cu: Array = cuts.call(u)
		var cw: Array = cuts.call(w)
		var pt := func(a: float, b: float) -> Array:
			var p := Vector3.ZERO
			p[ax] = sg * h[ax]
			p[u] = a * h[u]
			p[w] = b * h[w]
			var core := Vector3(clampf(p.x, -h.x + r, h.x - r), clampf(p.y, -h.y + r, h.y - r), clampf(p.z, -h.z + r, h.z - r))
			var q := core + (p - core).normalized() * r
			q.z *= 1.0 + 0.09 * (sin(q.x * 47.0 + seed * 20.0) * cos(q.y * 39.0) + 0.6 * sin(q.y * 61.0 + q.x * 23.0 + seed * 9.0))
			var at := way.soft(s + q.x)
			var g: Vector2 = (at[0] as Vector2) + (at[1] as Vector2) * (off + q.z)
			return [Vector3(g.x, y + q.y, g.y + z), col, Vector2(a, b)]
		var facing := Vector3.ZERO
		facing[ax] = sg
		for i in cu.size() - 1:
			for j in cw.size() - 1:
				var m := way.soft(s + (((cu[i] + cu[i + 1]) * 0.5 * h.x) if u == 0 else (((cw[j] + cw[j + 1]) * 0.5 * h.x) if w == 0 else sg * h.x)))
				var o := Vector3(m[1].x, 0, m[1].y)
				FK.quad(st, pt.call(cu[i], cw[j]), pt.call(cu[i + 1], cw[j]), pt.call(cu[i + 1], cw[j + 1]), pt.call(cu[i], cw[j + 1]), Basis(o.cross(Vector3.UP), Vector3.UP, o) * facing)


static func _coping(k: Dictionary, plan: Plan, d: Dictionary, bucket: String, col: Callable, long: float, thick: float, gap: float, wood: bool) -> void:
	var ks: float = d["k"]
	var h: float = d["h"]
	var all := Way.new(plan.ring(0.0)).all
	var n := clampi(roundi(all / (long * maxf(ks, 0.3))), 4, 60)
	var o := -float(d["over"])
	var e := 0.007 * ks
	var i0 := 0.13 * ks
	for i in n:
		var u0 := float(i) / n + gap / all
		var u1 := float(i + 1) / n - gap / all
		_strip(FK.s(k, bucket), plan, d["z"], u0, u1, [[o + e, h - thick], [o, h - thick + e], [o, h - e], [o + e, h], [i0, h], [i0, h - thick]], col.call(i), MS._h(i * 13.0, 0.2) * 0.98, wood)


# A bar that follows the outline from the share u0 of the way round to u1: its section [[how far in, how high], ...], closed.
static func _strip(st: SurfaceTool, plan: Plan, z: float, u0: float, u1: float, sec: Array, col: Color, seed: float, wood: bool) -> void:
	var base := Way.new(plan.ring(0.0))
	var stops := [u0 * base.all]
	for i in base.at.size():
		var side := plan.bend + plan.long
		if (i % side) <= plan.bend and base.at[i] > u0 * base.all + 0.002 and base.at[i] < u1 * base.all - 0.002:
			stops.append(base.at[i])
	stops.append(u1 * base.all)
	var rows := []
	for s: float in stops:
		var a := base.soft(s)
		var nrm: Vector2 = a[1]
		var row := []
		for e: Array in sec:
			var q: Vector2 = (a[0] as Vector2) - nrm * float(e[0])
			row.append(Vector3(q.x, e[1], q.y + z))
		rows.append(row)
	var m := sec.size()
	var core := Vector2.ZERO
	for e: Array in sec:
		core += Vector2(e[0], e[1]) / m
	var closed := u1 - u0 > 0.999
	for f in m:
		var g := (f + 1) % m
		var e0 := Vector2(sec[f][0], sec[f][1])
		var e1 := Vector2(sec[g][0], sec[g][1])
		var wide := e0.distance_to(e1)
		var off := (e0 + e1) * 0.5 - core
		FK.grp(st, seed)
		for r in rows.size() - 1:
			var a: Vector3 = rows[r][f]
			var b: Vector3 = rows[r][g]
			var c: Vector3 = rows[r + 1][g]
			var dd: Vector3 = rows[r + 1][f]
			var way := ((rows[r][0] as Vector3) - (rows[r + 1][0] as Vector3))
			var inn := Vector3.UP.cross(way).normalized()
			var mid := (rows[r][m - 2] as Vector3) - (rows[r][m - 3] as Vector3)   # (toward the tub's middle, near enough)
			if inn.dot(Vector3(mid.x, 0, mid.z)) < 0.0:
				inn = -inn
			var su: float = stops[r]
			var sv: float = stops[r + 1]
			var uv := func(x: float, y: float) -> Vector2: return Vector2(x, y + e0.x) if wood else Vector2((x - stops[0]) / (stops[-1] - stops[0]) * 2.0 - 1.0, y / maxf(wide, 0.001) * 2.0 - 1.0)
			FK.quad(st, [a, col, uv.call(su, 0.0)], [b, col, uv.call(su, wide)], [c, col, uv.call(sv, wide)], [dd, col, uv.call(sv, 0.0)], inn * off.x + Vector3.UP * off.y)
	if closed:
		return
	for r: int in [0, rows.size() - 1]:   # (its ends)
		FK.grp(st, seed)
		var other: Vector3 = rows[1 if r == 0 else rows.size() - 2][0]
		var o: Vector3 = (rows[r][0] as Vector3) - other
		for f in range(1, m - 1):
			FK.tri(st, [rows[r][0], col, Vector2(100.0, 0.0)], [rows[r][f], col, Vector2(100.0 + float(sec[f][0]), sec[f][1])], [rows[r][f + 1], col, Vector2(100.0 + float(sec[f + 1][0]), sec[f + 1][1])], o)


# ---------------------------------------------------------------- the steps, the panel, the rail

static func _steps(k: Dictionary, out: Dictionary, plan: Plan, d: Dictionary, look: int) -> void:
	var n: int = d["steps"]
	var tread: float = d["tread"]
	var h: float = d["h"]
	var w: float = d["wide"]
	var z0: float = float(d["z"]) + plan.h.y + 0.004    # against the cabinet
	var shapes: Array = out["shapes"]
	var rise := h / (n + 1)
	var ks: float = minf(float(d["k"]) * 1.2, 1.0)
	for i in n:
		var y := rise * (i + 1)
		var back := z0
		var front := z0 + tread * (n - i)
		_box(shapes, Vector3(0, y * 0.5, (back + front) * 0.5), Vector3(w, y, front - back))
		if look in WOOD:
			var col: Color = WOOD[look]
			var tt := minf(0.034, rise * 0.3)
			var low := tt if i > 0 else 0.0   # (an upper step stands on the frame of the one under it, behind its tread)
			var st := FK.s(k, TIMBER[look])
			var boards := 2
			var td := (tread + 0.02 * ks) / boards
			for b in boards:
				F.board(st, Vector3(0, y - tt * 0.5, front - td * (b + 0.5)), Vector3(w + 0.03 * ks, tt, td - 0.005 * ks), _tone(col.lightened(0.04), MS._h(i * 5.0 + b * 3.0, 0.3), 0.25), 0, 0.004 * ks, 0.006 * ks, Basis(), MS._h(i * 3.0 + b, 0.5) * 0.98)
			# the riser, and the closed sides
			F.board(st, Vector3(0, y - tt - (rise - tt + low) * 0.5 - 0.001, front - 0.032 * ks), Vector3(w - 0.004, rise - tt - 0.003 + low, 0.02 * ks), _tone(col.darkened(0.08), MS._h(i * 9.0, 0.1), 0.2), 0, 0.003 * ks, 0.0, Basis(), MS._h(i * 9.0, 0.6) * 0.98)
			for sx: float in [-1.0, 1.0]:
				F.board(st, Vector3(sx * (w * 0.5 - 0.011 * ks), y - tt - (rise - tt + low) * 0.5 - 0.001, (back + front - 0.045 * ks) * 0.5), Vector3(0.022 * ks, rise - tt - 0.003 + low, front - 0.045 * ks - back), _tone(col.darkened(0.05), MS._h(i * 9.0 + sx, 0.2), 0.2), 2, 0.003 * ks, 0.0, Basis(), MS._h(i * 4.0 + sx, 0.8) * 0.98)
		else:
			var cols: Array = ROCK[look]
			var tt := minf(0.055, rise * 0.4)
			var st := FK.s(k, "p_stone")
			var slabs := maxi(roundi(w / 0.52), 1)
			for b in slabs:   # (flat stones to step on)
				FK.chunk(st, Vector3((b + 0.5) / slabs * (w + 0.03 * ks) - (w + 0.03 * ks) * 0.5, y - tt * 0.5, front + 0.012 * ks - (tread + 0.012 * ks) * 0.5), Vector3((w + 0.03 * ks) / slabs - 0.006 * ks, tt, tread + 0.012 * ks), 0.012 * ks, _tone(cols[2], MS._h(i * 5.0 + b * 3.0, 0.3), 0.22), Basis(), MS._h(i * 3.0 + b, 0.5), 2, 0.006)
			var blocks := maxi(roundi(w / 0.3), 1)
			var low := tt if i > 0 else 0.0   # (see the wooden ones)
			var bh := rise - tt - 0.004 + low
			for b in blocks:
				var hs := MS._h(i * 7.0 + b * 5.0, 0.9)
				FK.chunk(st, Vector3((b + 0.5) / blocks * w - w * 0.5, y - tt - (rise - tt + low) * 0.5, front - 0.06 * ks), Vector3(w / blocks - 0.006 * ks, bh, 0.1 * ks), 0.018 * ks, _tone(cols[int(hs * 2.99)], hs, 0.2), Basis(), hs, 2, 0.02)
			var deep := front - 0.112 * ks - back
			var ns := clampi(roundi(deep / 0.3), 1, 3)
			for sx: float in [-1.0, 1.0]:
				for b in ns:
					var hs := MS._h(i * 3.0 + b * 7.0 + sx, 0.4)
					FK.chunk(st, Vector3(sx * (w * 0.5 - 0.05 * ks), y - tt - (rise - tt + low) * 0.5, back + deep * (b + 0.5) / ns), Vector3(0.1 * ks, bh, deep / ns - 0.006 * ks), 0.018 * ks, _tone(cols[int(hs * 2.99)], hs, 0.2), Basis(), hs, 2, 0.02)


# Everything set into it (the middle of the tub on the origin): nozzles, light lenses, head rests, drain, panel.
static func _fittings(k: Dictionary, out: Dictionary, plan: Plan, d: Dictionary) -> void:
	var ks: float = d["k"]
	var steel := Color(0.74, 0.75, 0.77, 0.25)
	var prof := _profile(d)
	var seat: float = d["seat"]
	var h: float = d["h"]
	var seats: Array = out["seats"]
	for i in seats.size():
		var o := Vector3((seats[i][1] as Vector2).x, 0, (seats[i][1] as Vector2).y)
		var along := Vector3.UP.cross(o)
		var at := Vector3(seats[i][0].x, float(prof[7][1]), seats[i][0].y)
		for q: Array in [[-0.09, 0.0, 0.026], [0.09, 0.0, 0.026], [0.0, 0.085, 0.019], [0.0, -0.075, 0.019]]:
			if q[1] != 0.0 and h < 0.6:
				continue
			var tip := (-o + Vector3.UP * 0.16).normalized()
			var p := at + along * float(q[0]) * ks + Vector3.UP * float(q[1]) * ks - o * (float(q[1]) * -0.09 * ks) - o * 0.001
			var r: float = float(q[2]) * ks
			MS._turn(FK.s(k, "x_steel"), Transform3D(MS._to(tip), p), [[r * 1.3, -0.012 * ks, steel], [r * 1.3, 0.004 * ks], [r * 1.12, 0.009 * ks], [r * 0.8, 0.008 * ks], [r * 0.72, 0.003 * ks]], 18, 0.3)
			MS._turn(FK.s(k, "x_plastic"), Transform3D(MS._to(tip), p), [[r * 0.74, 0.0035 * ks, Color(0.2, 0.21, 0.22, 0.4)], [r * 0.4, 0.001 * ks], [r * 0.34, 0.007 * ks], [r * 0.16, 0.008 * ks], [r * 0.12, 0.002 * ks, Color(0.02, 0.02, 0.02, 0.1)], [0.0, 0.002 * ks]], 14, 0.4)
		if i % 2 == 0 and h > 0.6 and ks > 0.7:   # a rest for the head at every other one
			var c := Vector3(seats[i][0].x, h - 0.045, seats[i][0].y) + o * (float(prof[7][0]) - float(prof[5][0]) - 0.012)
			FK.chunk(FK.s(k, "x_softvinyl"), c, Vector3(0.27, 0.085, 0.05), 0.022, Color(0.17, 0.18, 0.2, 0.3), Basis(along, Vector3.UP, o), 0.4 + 0.02 * i, 4)
	for e: Array in out["wells"]:   # the lights' glass
		var o := Vector3((e[1] as Vector2).x, 0, (e[1] as Vector2).y)
		var p := Vector3(e[0].x, e[2], e[0].y)
		MS._turn(FK.s(k, "x_steel"), Transform3D(MS._to(-o), p + o * 0.012 * ks), [[0.062 * ks, 0.0, steel], [0.062 * ks, 0.012 * ks], [0.054 * ks, 0.018 * ks], [0.046 * ks, 0.016 * ks]], 24, 0.3)
	# the drain in the well
	var fy: float = float(d["floor"])
	MS._turn(FK.s(k, "x_steel"), MS._at(Vector3(0, fy, 0)), [[0.07 * ks, -0.003, steel], [0.07 * ks, 0.004 * ks], [0.062 * ks, 0.008 * ks], [0.0, 0.009 * ks]], 24, 0.3)
	var w: float = d["wide"]
	var zf := plan.h.y
	var dz := Vector3(0, 0, d["z"])
	# the panel on the cabinet, beside the steps: a black plate, its display, three lamps, the button (a real trigger: _fill)
	var room := plan.h.x - plan.r * 0.6 - w * 0.5
	if h > 0.45 and room > 0.3:
		var c := Vector3(w * 0.5 + 0.03 + minf(room * 0.5, 0.24), h - 0.055 - 0.15, zf + 0.018)
		FK.chunk(FK.s(k, "x_plastic"), c, Vector3(0.32, 0.2, 0.045), 0.014, Color(0.075, 0.078, 0.085, 0.5), Basis(), 0.4, 4)
		var fz := c.z + 0.0225
		var fp := fz + 0.005   # (the steel plate's own face)
		FK.chunk(FK.s(k, "x_steel"), Vector3(c.x, c.y, fz + 0.002), Vector3(0.292, 0.172, 0.006), 0.0018, Color(0.2, 0.205, 0.215, 0.35), Basis(), 0.5, 2)
		FK.chunk(FK.s(k, "x_plastic"), Vector3(c.x - 0.068, c.y + 0.03, fp + 0.001), Vector3(0.126, 0.068, 0.006), 0.003, Color(0.012, 0.018, 0.022, 0.8), Basis(), 0.6, 2)
		_digits(k, "104", Vector3(c.x - 0.068, c.y + 0.03, fp + 0.0072), 0.04, 0.0072)
		for i in 3:
			MS._turn(FK.s(k, ["t_blue", "t_green", "t_amber"][i]), Transform3D(MS._to(Vector3.BACK), Vector3(c.x - 0.112 + i * 0.034, c.y - 0.045, fp - 0.001)), [[0.008, 0.0, Color.WHITE], [0.007, 0.004], [0.0, 0.0055]], 12)
			FK.chunk(FK.s(k, "x_plastic"), Vector3(c.x - 0.112 + i * 0.034, c.y - 0.066, fp + 0.0012), Vector3(0.026, 0.0035, 0.0056), 0.0006, Color(0.72, 0.74, 0.76, 0.3), Basis(), 0.5, 2)
		out["button"] = Transform3D(Basis(), Vector3(c.x + 0.075, c.y - 0.06, fp - 0.001) + dz)


# Lit figures in seven strokes, each `t` high.
static func _digits(k: Dictionary, txt: String, mid: Vector3, t: float, deep: float) -> void:
	var on := {"0": "abcdef", "1": "bc", "4": "bcfg"}
	var seg := {"a": [0.0, 0.5, true], "b": [0.25, 0.25, false], "c": [0.25, -0.25, false], "d": [0.0, -0.5, true], "e": [-0.25, -0.25, false], "f": [-0.25, 0.25, false], "g": [0.0, 0.0, true]}
	for i in txt.length():
		var x := mid.x + (i - (txt.length() - 1) * 0.5) * t * 0.8
		for s: String in on[txt[i]]:
			var e: Array = seg[s]
			FK.chunk(FK.s(k, "t_cyan"), Vector3(x + float(e[0]) * t, mid.y + float(e[1]) * t, mid.z), Vector3(t * 0.4, t * 0.1, deep) if e[2] else Vector3(t * 0.1, t * 0.4, deep), 0.0005, Color.WHITE, Basis(), 0.3, 2)


# ---------------------------------------------------------------- bubbles and steam (meshes their shaders move)

# Streams out of the nozzles: quads that a shader sends along their way (UV2: when each sets out, how big it is; COLOR.rgb: which way).
static func _bubbles(out: Dictionary, plan: Plan, d: Dictionary) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	var y0 := float(_profile(d)[7][1])
	var ks: float = d["k"]
	var up := maxf(float(d["top"]) - y0, 0.04)
	for e: Array in out["seats"]:
		var o := Vector3((e[1] as Vector2).x, 0, (e[1] as Vector2).y)
		var along := Vector3.UP.cross(o)
		for i in 26:
			var h := MS._h(i * 7.0 + v.size() * 0.37, 0.3)
			var h2 := MS._h(i * 13.0 + v.size() * 0.11, 0.7)
			var side := (-0.09 if i % 2 == 0 else 0.09) * ks
			var at := Vector3(e[0].x, y0, e[0].y + float(d["z"])) + along * (side + (h2 - 0.5) * 0.03 * ks)
			var go := (-o * (0.2 + 0.24 * h) + along * (h2 - 0.5) * 0.16) * ks + Vector3.UP * up
			var b := v.size()
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				v.append(at)
				n.append(go)
				uv.append(q)
				uv2.append(Vector2(h, (0.006 + 0.012 * h2 * h2) * maxf(ks, 0.35)))
			ix.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	return _quads(v, n, uv, uv2, ix, 0.2)


# Wisps that rise off the water, turned to the eye. (UV2: when each sets out, how big it is)
static func _steam(d: Dictionary) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	var half: Vector2 = d["half"]
	var ks: float = d["k"]
	var many := clampi(int(half.x * half.y * 9.0), 4, 28)
	for i in many:
		var h := MS._h(i * 5.0, 0.21)
		var h2 := MS._h(i * 9.0, 0.63)
		var at := Vector3((h * 2.0 - 1.0) * half.x * 0.62, float(d["top"]) + 0.02, (h2 * 2.0 - 1.0) * half.y * 0.62 + float(d["z"]))
		var b := v.size()
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(at)
			n.append(Vector3((h2 - 0.5) * 0.3, 1.15 * ks, (h - 0.5) * 0.3))
			uv.append(q)
			uv2.append(Vector2(float(i) / many, (0.3 + 0.14 * h2) * ks))
		ix.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	return _quads(v, n, uv, uv2, ix, 1.6)


static func _quads(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, uv2: PackedVector2Array, ix: PackedInt32Array, room: float) -> ArrayMesh:
	var go := PackedFloat32Array()
	for q in n:
		go.append_array([q.x, q.y, q.z, 0.0])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_CUSTOM0] = go
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	m.custom_aabb = m.get_aabb().grow(room)
	return m


# ---------------------------------------------------------------- the materials

static func _shader(name: String, code: String) -> Shader:
	if not _shaders.has(name):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
		_shaders[name] = sh
	return _shaders[name]


static func _mat(name: String) -> Material:
	if not _mats.has(name):
		var m := ShaderMaterial.new()
		m.shader = _shader(name, STEAM)
		_mats[name] = m
	return _mats[name]


static func _material(bucket: String) -> Material:
	if bucket.begins_with("t_"):   # (the panel's lit marks: a steady low glow)
		if not _mats.has(bucket):
			var m := StandardMaterial3D.new()
			var c: Color = {"t_cyan": Color(0.35, 0.95, 1.0), "t_blue": Color(0.2, 0.45, 1.0), "t_green": Color(0.25, 0.9, 0.4), "t_amber": Color(1.0, 0.62, 0.15)}[bucket]
			m.albedo_color = c.darkened(0.55)
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = 0.9
			_mats[bucket] = m
		return _mats[bucket]
	return Firepit.material(bucket)


# (fx_warmup.gd draws each once behind the menus)
static func materials() -> Array:
	var out := [_mat("steam"), _material("t_cyan")]
	for e: Array in [["shell", SHELL], ["water", water_code()], ["bubbles", BUBBLES]]:
		var m := ShaderMaterial.new()
		m.shader = _shader(e[0], e[1])
		out.append(m)
	return out


# water_shaders.gd's surface with what a tub's needs put in at three marks of it (tests/test_hot_tub.gd sees that they are there).
const MARK_TOP := "uniform float flow = 0.0;"
const MARK_WAVES := "float waves(vec2 p) {"
const MARK_BUMP := "	g *= top;\n"
const MARK_LAST := "	if (!FRONT_FACING) {\n		// from under water"

static func water_code() -> String:
	var code: String = load("res://scripts/water_shaders.gd").SURFACE.replace("\r\n", "\n")
	code = code.replace(MARK_TOP, W_TOP + MARK_TOP)
	code = code.replace(MARK_WAVES, W_SUDS + MARK_WAVES)
	code = code.replace(MARK_BUMP, W_BUMP + MARK_BUMP)
	return code.replace(MARK_LAST, W_LAST + MARK_LAST)

const W_TOP := """uniform float jets = 0.0;    // how hard the jets go
uniform float glow = 0.0;    // how far up the lights under it are
uniform vec3 glow_col : source_color = vec3(0.1, 0.4, 1.0);
uniform int spouts = 0;
uniform vec2 spout[14];      // where the water wells up
"""
const W_SUDS := """// bubbles at the top: they come up, spread and go
float suds(vec2 p, float size, float t) {
	p /= size;
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	float b = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			ivec2 c = i + ivec2(x, y);
			float h = hv(c);
			float age = fract(t * (0.35 + 0.4 * h) + h * 7.0);
			vec2 o = vec2(float(x), float(y)) + 0.2 + 0.6 * vec2(hv(c + ivec2(31, 7)), hv(c + ivec2(5, 43))) - f;
			float r = (0.28 + 0.34 * h) * smoothstep(0.0, 0.4, age);
			float d = length(o) / max(r, 0.01);
			b = max(b, (1.0 - smoothstep(0.86, 1.0, d)) * (0.4 + 0.6 * smoothstep(0.45, 0.92, d)) * (1.0 - smoothstep(0.75, 1.0, age)));
		}
	}
	return b;
}
"""
const W_BUMP := """	float heave = 0.0;
	if (jets > 0.0 && top > 0.0) {
		for (int i = 0; i < spouts; i++) {
			vec2 d = lp.xz - spout[i];
			heave += exp(-dot(d, d) * 11.0);
		}
		heave = (min(heave, 1.0) * 0.88 + 0.12) * jets;
		vec2 q = lp.xz * 7.0 + vec2(TIME * 0.9, -TIME * 0.7);
		float at = vn(q) + 0.5 * vn(q * 2.3 - TIME * 1.3);
		g += vec2(vn(q + vec2(0.25, 0.0)) + 0.5 * vn((q + vec2(0.25, 0.0)) * 2.3 - TIME * 1.3) - at, vn(q + vec2(0.0, 0.25)) + 0.5 * vn((q + vec2(0.0, 0.25)) * 2.3 - TIME * 1.3) - at) * heave * 1.5 * ease;
	}
"""
const W_LAST := """	if (heave > 0.0) {
		float seen = 1.0 - smoothstep(0.012, 0.05, px);
		float patch_ = smoothstep(0.34, 0.78, heave * (0.45 + 1.0 * vn(lp.xz * 4.6 + vec2(TIME * 0.33, -TIME * 0.27))));
		float some = mix(0.5, max(suds(lp.xz + 5.0, 0.085, TIME), suds(lp.xz * 1.07 + 3.0, 0.04, TIME * 1.2) * 0.9), seen);
		float cover = clamp(patch_ * (0.22 + 0.78 * some) + 0.22 * some * heave, 0.0, 1.0);
		col = mix(col, vec3(0.90, 0.95, 0.97), cover * 0.85);
		a = max(a, cover * 0.72);
	}
	if (glow > 0.0) {   // (light in the water itself, and in the froth)
		a = max(a, 0.30 * glow);
		EMISSION = glow_col * glow * (0.30 + 0.30 * smoothstep(0.4, 0.7, h) * top + 0.35 * heave);
	}
"""

# The shell: pearly acrylic with veins in it. Under water: the lights' own glow, strongest by their glass, and a net of light that
# the jets shake.
const SHELL := """
shader_type spatial;
render_mode cull_back;
uniform vec3 shade : source_color = vec3(0.9);
uniform vec3 vein : source_color = vec3(0.6);
uniform float top_y = 0.75;
uniform float jets = 0.0;
uniform float glow = 0.0;
uniform vec3 glow_col : source_color = vec3(0.1, 0.4, 1.0);
uniform vec3 eye[8];
uniform int eyes = 0;
varying vec3 lp;
float h3(ivec3 p) {
	uint h = uint(p.x + 32768) * 1597334677u ^ uint(p.y + 32768) * 3812015801u ^ uint(p.z + 32768) * 2798796415u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float((h ^ (h >> 13u)) & 65535u) / 65535.0;
}
float n3(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h3(i), h3(i + ivec3(1, 0, 0)), f.x), mix(h3(i + ivec3(0, 1, 0)), h3(i + ivec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(h3(i + ivec3(0, 0, 1)), h3(i + ivec3(1, 0, 1)), f.x), mix(h3(i + ivec3(0, 1, 1)), h3(i + ivec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 s = pow(shade, vec3(1.0 / 2.2));
	vec3 v = pow(vein, vec3(1.0 / 2.2));
	vec3 q = lp * 2.6 + vec3(n3(lp * 3.1), n3(lp * 3.1 + 17.0), n3(lp * 3.1 + 41.0)) * 1.7;
	float w = n3(q) * 0.65 + n3(q * 2.3) * 0.35;
	float line = 1.0 - smoothstep(0.0, 0.09, abs(w - 0.5));
	vec3 col = mix(s, v, line * 0.42 + 0.22 * smoothstep(0.52, 0.8, w));
	col *= 0.97 + 0.05 * n3(lp * 11.0);
	float under = smoothstep(top_y + 0.01, top_y - 0.03, lp.y);
	col = mix(col, col * vec3(0.90, 0.985, 1.0), under);
	vec3 lit = vec3(0.0);
	if (under > 0.0) {
		vec3 c = lp * 6.0 + vec3(TIME * 0.35, TIME * 0.2, -TIME * 0.3);
		float net = 1.0 - smoothstep(0.0, 0.16, abs(n3(c) * 0.6 + n3(c * 1.9 + 9.0) * 0.4 - 0.5));
		col *= 1.0 + 0.13 * net * under;
		if (glow > 0.0) {
			float by = 0.0;
			for (int i = 0; i < eyes; i++) {
				float d = length(lp - eye[i]);
				by += exp(-d * 3.4) * 0.85 + exp(-d * d * 420.0) * 2.4;
			}
			lit = glow_col * glow * under * (0.20 + by) * (0.85 + 0.3 * net * (0.5 + 0.5 * jets));
		}
	}
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	EMISSION = lit;
	ROUGHNESS = 0.42;
	SPECULAR = 0.45;
}
"""

const BUBBLES := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float jets = 0.0;
uniform float glow = 0.0;
uniform vec3 glow_col : source_color = vec3(0.1, 0.4, 1.0);
varying float seen;
void vertex() {
	float age = fract(TIME * (0.75 + 0.5 * UV2.x) + UV2.x * 13.0);
	// out from the nozzle, then up
	vec3 p = VERTEX + vec3(CUSTOM0.x, 0.0, CUSTOM0.z) * (1.0 - (1.0 - age) * (1.0 - age)) + vec3(0.0, CUSTOM0.y * age * (0.35 + 0.65 * age), 0.0);
	p.x += sin(age * 19.0 + UV2.x * 40.0) * 0.008;
	float r = UV2.y * (0.5 + 0.7 * age);
	seen = smoothstep(0.0, 0.08, age) * (1.0 - smoothstep(0.9, 1.0, age)) * jets;
	vec4 mid = MODELVIEW_MATRIX * vec4(p, 1.0);
	mid.xy += UV * r;
	POSITION = PROJECTION_MATRIX * mid;
	VERTEX = mid.xyz;
}
void fragment() {
	float d = length(UV);
	float ring = (1.0 - smoothstep(0.8, 1.0, d)) * (0.32 + 0.68 * smoothstep(0.4, 0.9, d));
	float spark = 1.0 - smoothstep(0.0, 0.3, length(UV - vec2(-0.35, 0.4)));
	ALBEDO = mix(vec3(0.62, 0.80, 0.84), glow_col + 0.25, glow * 0.5);
	ALPHA = clamp(ring * 0.6 + spark * 0.6, 0.0, 0.9) * seen;
}
"""

# (thin enough that nobody is hidden by it)
const STEAM := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, diffuse_lambert_wrap, specular_disabled;
varying float seen;
varying flat float sd;
float hv(ivec2 p) {
	uint h = uint(p.x + 32768) * 374761393u + uint(p.y + 32768) * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}
float vn(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hv(i), hv(i + ivec2(1, 0)), f.x), mix(hv(i + ivec2(0, 1)), hv(i + ivec2(1, 1)), f.x), f.y);
}
void vertex() {
	float age = fract(TIME * 0.17 + UV2.x);
	sd = UV2.x * 37.0;
	vec3 p = VERTEX + CUSTOM0.xyz * age;
	p.x += sin(TIME * 0.5 + sd) * 0.09 * age;
	float r = UV2.y * (0.55 + 0.9 * age);
	seen = smoothstep(0.0, 0.25, age) * (1.0 - smoothstep(0.45, 1.0, age));
	vec4 mid = MODELVIEW_MATRIX * vec4(p, 1.0);
	seen *= smoothstep(0.5, 1.6, -mid.z);   // (none in your face)
	mid.xy += UV * r * vec2(0.8, 1.15);
	POSITION = PROJECTION_MATRIX * mid;
	VERTEX = mid.xyz;
}
void fragment() {
	float d = length(UV);
	vec2 q = UV * 1.5 + vec2(sd, sd * 1.7 - TIME * 0.22);
	float puff = vn(q * 1.4 + vn(q * 2.0) * 1.2) * 0.65 + vn(q * 3.6) * 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz + vec3(0.0, 0.0, 0.4));
	ALBEDO = vec3(0.80, 0.84, 0.87);
	ROUGHNESS = 1.0;
	ALPHA = smoothstep(1.0, 0.1, d) * smoothstep(0.25, 0.95, puff) * seen * 0.28;
}
"""
