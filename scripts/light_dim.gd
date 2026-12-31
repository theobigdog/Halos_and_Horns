# A lamp's Brightness (Dec 21, the Running List: "a brightness slider for all post lanterns, street lights, etc.").
#
# Every placed thing that gives off light of its own (Models.LIT: street lights, lantern posts, lanterns, candles,
# torches, jack-o'-lanterns; HollowBuildings.HOLY_LIGHTS: the heavenly and hellish lamps, sconces, chandeliers, the
# candelabra and brazier, the modern and medieval wall sconces) takes the optional map key "bright", 0..STEPS,
# USUAL (left out of the map) = as it was made, so old maps look the same. 0 is off, STEPS twice as bright.
#
# What changes, after the piece is built: every light in it (and a Lamp's own `base`, so dusk, flicker and power
# links still work on the new brightness), and the glow of its own lit parts: emission of its shaded materials,
# the colour of its unshaded ones (a flame card or halo fades out with it; an opaque glowing globe or lens goes down
# to UNLIT of its glow, as unlit glass, never black). Materials are copied, never changed (they are shared with
# every other copy); shaders get one copy each with two uniforms added at the end of fragment(), made once and
# shared by every dimmed piece. The grime overlay (blend_mul) is left alone.
#
# No new lights. At 0 the lights are hidden (cheaper than before). The same on every graphics setting: whatever
# lights and glows the setting builds are scaled alike. Props are not covered on purpose: a demon copying a lamp
# prop would show it at its usual brightness beside dimmed ones, and give itself away.
extends RefCounted

const Models = preload("res://scripts/models.gd")
const HollowBuildings = preload("res://scripts/hollow_buildings.gd")
const Lamp = preload("res://scripts/lamp.gd")

const STEPS := 20      # the slider's right end: twice as bright (first guess)
const USUAL := 10      # as made (the slider's mark in the middle; never written to the map)
const UNLIT := 0.3     # an opaque glowing part (a globe, a lens) at 0: this much of its glow, as unlit glass

static var _mats := {}      # source material -> {step: its dimmed copy}
static var _shaders := {}   # source shader -> [patched shader, mode] or [] (nothing to dim in it)
static var _lock := Mutex.new()   # (main.gd makes pieces on a worker too)


# Whether a map piece takes a Brightness.
static func takes(p: Dictionary) -> bool:
	match str(p.get("type", "")):
		"model":
			return Models.has(str(p.get("model", ""))) and Models.is_lit(str(p.get("model", "")))
		"building":
			return str(p.get("kind", "")) in HollowBuildings.HOLY_LIGHTS or HollowBuildings.is_of(str(p.get("kind", "")), "UndercroftPieces") and str(p.get("kind", "")) in HollowBuildings.UndercroftPieces.LIGHTS
	return false


# The piece's step, USUAL when it has none.
static func step_of(p: Dictionary) -> int:
	var v = p.get("bright", USUAL)
	if typeof(v) not in [TYPE_INT, TYPE_FLOAT]:
		return USUAL
	return clampi(int(v), 0, STEPS)


# The slider's words.
static func words(s: int) -> String:
	if s <= 0:
		return "Off"
	if s == USUAL:
		return "As made"
	return "%d%%" % (s * 100 / USUAL)


# After a piece is built: its lights and glows at the piece's Brightness (nothing to do at USUAL).
static func apply_piece(node: Node, p: Dictionary) -> void:
	if node == null or not p.has("bright") or not takes(p):
		return
	var s := step_of(p)
	if s != USUAL:
		apply(node, s)


static func apply(node: Node, s: int) -> void:
	var b := float(s) / float(USUAL)
	for n in [node] + node.find_children("*", "", true, false):
		if n is Light3D:
			(n as Light3D).light_energy *= b
			if s <= 0:
				(n as Light3D).visible = false
		if n.get_script() == Lamp:
			n.base *= b
		if n is GeometryInstance3D:
			_lock.lock()
			_dim_geometry(n as GeometryInstance3D, s)
			_lock.unlock()


static func _dim_geometry(gi: GeometryInstance3D, s: int) -> void:
	if gi.material_override != null:
		gi.material_override = _dim(gi.material_override, s)
		return   # (it covers every surface)
	if gi is MeshInstance3D and (gi as MeshInstance3D).mesh != null:
		var mi := gi as MeshInstance3D
		for k in mi.mesh.get_surface_count():
			var m := mi.get_active_material(k)
			if m != null:
				var d := _dim(m, s)
				if d != m:
					mi.set_surface_override_material(k, d)
	elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null and (gi as MultiMeshInstance3D).multimesh.mesh is ArrayMesh:
		var mm := (gi as MultiMeshInstance3D).multimesh
		var src := mm.mesh as ArrayMesh
		var copy: ArrayMesh = null
		for k in src.get_surface_count():
			var m := src.surface_get_material(k)
			if m == null:
				continue
			var d := _dim(m, s)
			if d != m:
				if copy == null:
					copy = src.duplicate()
				copy.surface_set_material(k, d)
		if copy != null:
			var mm2 := mm.duplicate() as MultiMesh
			mm2.mesh = copy
			(gi as MultiMeshInstance3D).multimesh = mm2


# A material at step s: its copy, or itself when nothing in it glows.
static func _dim(m: Material, s: int) -> Material:
	if not _mats.has(m):
		_mats[m] = {}
	var made: Dictionary = _mats[m]
	if made.has(s):
		return made[s]
	var b := float(s) / float(USUAL)
	load("res://scripts/shader_ahead.gd").sure(m)
	var out: Material = m
	if m is BaseMaterial3D:
		var bm := m as BaseMaterial3D
		if bm.emission_enabled:
			var c := bm.duplicate() as BaseMaterial3D
			c.emission_energy_multiplier *= b
			out = c
		elif bm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and bm.blend_mode != BaseMaterial3D.BLEND_MODE_MUL:
			var c := bm.duplicate() as BaseMaterial3D
			var fades := bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or bm.blend_mode == BaseMaterial3D.BLEND_MODE_ADD
			var k := b if fades else _glow_k(b)
			var col := bm.albedo_color
			c.albedo_color = Color(col.r * k, col.g * k, col.b * k, col.a * (minf(b, 1.0) if fades else 1.0))
			out = c
	elif m is ShaderMaterial and (m as ShaderMaterial).shader != null:
		var sm := m as ShaderMaterial
		var pt := _patched(sm.shader)
		if not pt.is_empty():
			var c := ShaderMaterial.new()
			c.shader = pt[0]
			for u in sm.shader.get_shader_uniform_list():
				var v = sm.get_shader_parameter(u["name"])
				if v != null:
					c.set_shader_parameter(u["name"], v)
			c.render_priority = sm.render_priority
			var mode: int = pt[1]
			c.set_shader_parameter("hh_k", b if mode != 2 else _glow_k(b))
			c.set_shader_parameter("hh_a", minf(b, 1.0))
			out = c
	if out != m and m.next_pass != null:
		out.next_pass = _dim(m.next_pass, s)
	made[s] = out
	return out


# An opaque glowing part: down to UNLIT at 0, up with the light above USUAL.
static func _glow_k(b: float) -> float:
	return b if b >= 1.0 else lerpf(UNLIT, 1.0, b)


# The shader with "hh_k" (and "hh_a") applied at the end of fragment(): [shader, mode] (1 its EMISSION, 2 an opaque
# unshaded glow, 3 an unshaded one that fades: a flame or halo), or [] when there is nothing to dim.
static func _patched(sh: Shader) -> Array:
	if _shaders.has(sh):
		return _shaders[sh]
	var out := []
	var code := sh.code
	var rm := ""
	var r := code.find("render_mode")
	if r >= 0:
		rm = code.substr(r, code.find(";", r) - r)
	var f := code.find("void fragment()")
	var open := code.find("{", f) if f >= 0 else -1
	var close := _closing(code, open)
	if not rm.contains("blend_mul") and close > open and open > 0:
		var body := code.substr(open, close - open)
		var add := ""
		var mode := 0
		if rm.contains("unshaded"):
			add = "\n\tALBEDO *= hh_k;"
			var alpha := body.contains("ALPHA")
			if alpha:
				add += "\n\tALPHA *= hh_a;"
			mode = 3 if alpha or rm.contains("blend_add") or rm.contains("blend_premul") else 2
		elif body.contains("EMISSION"):
			add = "\n\tEMISSION *= hh_k;"
			mode = 1
		if mode > 0:
			var nc := code.substr(0, f) + "uniform float hh_k = 1.0;\nuniform float hh_a = 1.0;\n" \
					+ code.substr(f, close - f) + add + "\n" + code.substr(close)
			var s2: Shader = load("res://scripts/shader_ahead.gd").of(nc)
			out = [s2, mode]
	_shaders[sh] = out
	return out


# Where the brace at `open` closes (-1: it doesn't).
static func _closing(code: String, open: int) -> int:
	if open < 0:
		return -1
	var depth := 0
	for i in range(open, code.length()):
		var ch := code[i]
		if ch == "{":
			depth += 1
		elif ch == "}":
			depth -= 1
			if depth == 0:
				return i
	return -1
