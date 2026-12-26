# No prop's pattern may come from where it stands (Dec 25). A draped stone urn slid along and its lichen crawled over it: its
# shader took grain and stains from the model's place in the world. Every kind of prop there is, plain, in each of its states and
# after a press of E, on High and on Low: whatever shader draws any part of it may not read the model's place, or a point in the
# world, but for what is in ALLOWED, each with its reason. And a prop built twice (one lies about, a demon is the other) wears the
# same materials with the same numbers, wherever they are. Headless, about a minute:
#   godot --headless -s res://tests/test_stay_put.gd
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const Models = preload("res://scripts/models.gd")
const StayPut = preload("res://scripts/stay_put.gd")

# What gives the place away in a shader. (Only the direction or size of the model, `MODEL_MATRIX[0]`, `mat3(MODEL_MATRIX)`: fine)
const PLACE := ["MODEL_MATRIX\\s*\\[\\s*3\\s*\\]", "MODEL_MATRIX\\s*\\*\\s*vec4\\s*\\([^;]*,\\s*1(\\.0)?\\s*\\)", "MODEL_MATRIX\\s*\\*\\s*VERTEX", "\\bNODE_POSITION_\\w+", "\\bCAMERA_POSITION_WORLD\\b",
		"INV_VIEW_MATRIX\\s*\\*\\s*vec4\\s*\\([^;]*,\\s*1(\\.0)?\\s*\\)", "\\bworld_vertex_coords\\b", "\\bINV_VIEW_MATRIX\\s*\\[\\s*3\\s*\\]"]
# [a line of the shader that holds this, only in a shader that also holds this, why it is right]
const ALLOWED := [
	["vec3 w = MODEL_MATRIX[3].xyz;", "VERTEX += vec3(sin(TIME * 1.5 + w.x", "flora.gd: how far along its sway in the wind a plant is. Its leaves' pattern never sees it"],
	["vec3 o = MODEL_MATRIX[3].xyz;", "float ph = o.x * 3.1 + o.z * 1.7 + o.y * 2.3 + COLOR.r * 17.0;", "graveyard_small.gd: a flame's flicker, each to its own time"],
	["vec3 o = MODEL_MATRIX[3].xyz;", "float ph = VERTEX.x * 9.0 + VERTEX.z * 13.0 + o.x * 3.1 + o.z * 1.7;", "lanterns.gd: the same, a lantern's flame"],
	["MODELVIEW_MATRIX = VIEW_MATRIX * mat4(", "MODELVIEW_MATRIX = VIEW_MATRIX * mat4(", "a spark, a glow or a flame turned to face the eye, where it is"],
	["vec3 bw = (MODEL_MATRIX * vec4(VERTEX - off, 1.0)).xyz;", "vec3 tc = CAMERA_POSITION_WORLD - bw;", "flame_fx.gd: a flame turned to face the eye"],
	["vec3 tc = CAMERA_POSITION_WORLD - bw;", "vec3 bw = (MODEL_MATRIX", "flame_fx.gd: the same"],
	["world_vertex_coords", "vec4 s = INSTANCE_CUSTOM;", "map_fx.gd: sparks and notes that fly through the air, not a surface"],
	["vec3 home = MODEL_MATRIX[3].xyz;", "vec4 s = INSTANCE_CUSTOM;", "map_fx.gd: the same: where they fly up from"],
	["vec3 wp = (MODEL_MATRIX * vec4(p, 1.0)).xyz", "vec4 s = INSTANCE_CUSTOM;", "map_fx.gd: the same"],
	["CAMERA_POSITION_WORLD", "vec4 s = INSTANCE_CUSTOM;", "map_fx.gd: the same: turned to face the eye, smaller far off"],
	["vec3 o = MODEL_MATRIX[3].xyz;", "vec3 fwd = normalize(MODEL_MATRIX[2].xyz);", "foam_spray.gd: foam that has left the nozzle flies on in the world"],
]

var fails := 0
var passes := 0
var _res := []
var _bare := {}      # shader's id -> its code without remarks and without what is switched out
var _seen := {}      # shader's id -> true: looked at


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if ok:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for p: String in PLACE:
		_res.append(RegEx.create_from_string(p))
	_nets()
	var kinds := PropLib.type_names().filter(func(t: String) -> bool: return not "#" in t)
	check(kinds.size() > 500, "every kind of prop is looked at (%d)" % kinds.size())
	var used := {}
	for how: String in ["High", "Snowing", "Low"]:
		Models.grime_on = how != "Low"
		Models.smooth_on = how != "Low"
		Models.set_snow(1.0 if how == "Snowing" else 0.0)
		var bad := {}
		var other := []
		for t: String in kinds:
			for n: int in PropLib.PropAnims.state_count(t):
				var full := PropLib.with_state(t, n)
				var v := PropLib.make_visual(full)
				_look(v, full, bad, used)
				if n == 0:
					var w := PropLib.make_visual(full)
					w.position = Vector3(13.3, 1.0, -7.7)
					if _worn(v) != _worn(w):
						other.append(t)
					w.free()
				if PropLib.PropAnims.can_animate(t) and n == 0:
					PropLib.PropAnims.press(v, full, 1)
					_look(v, full + " (E)", bad, used)
				v.free()
		for what: String in bad:
			print("     ", what, "\n         on ", ", ".join((bad[what] as Array).slice(0, 12)), " (%d)" % bad[what].size())
		check(bad.is_empty(), "%s: no prop's shader reads where it stands (%d kinds, %d shaders)" % [how, kinds.size(), _seen.size()])
		check(other.is_empty(), "%s: a second one of each kind, somewhere else, wears the same: %s" % [how, str(other)])
	Models.grime_on = true
	Models.smooth_on = true
	for i in ALLOWED.size():
		check(used.has(i), "still needed: %s" % ALLOWED[i][2])
	# the stones and old boards it began with
	var urn := PropLib.make_visual("acre_urn")
	var found := 0
	for g: GeometryInstance3D in urn.find_children("*", "GeometryInstance3D", true, false):
		var m := g.material_override as ShaderMaterial
		if m != null and "own_seed" in m.shader.code:
			found += 1
			check(m.get_shader_parameter("still") == false and m.get_shader_parameter("own_seed") == StayPut.seed_of("acre_urn"), "the draped urn's stone has its kind's own seed")
	check(found > 0, "the draped urn is made of that stone (%d parts)" % found)
	urn.free()
	check(StayPut.seed_of("acre_urn") != StayPut.seed_of("acre_cross"), "another kind of stone has another")
	# what never moves keeps its place: a structure of the same stone
	var kept: bool = load("res://scripts/flora_graves.gd").material().get_shader_parameter("still") != false
	check(kept, "a structure's stone still takes its pattern from its place")
	print("%d passed, %d failed" % [passes, fails])
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if fails > 0 else 0)


# The nets themselves: each of these has to be caught, and none of those.
func _nets() -> void:
	var caught := ["vec3 seed = MODEL_MATRIX[3].xyz;", "w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;", "vec3 p = NODE_POSITION_WORLD;", "vec3 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;", "render_mode world_vertex_coords;"]
	var free := ["lp *= vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));", "vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, N), 0.0)).xyz;", "wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;",
			"// MODEL_MATRIX[3]", "#ifdef LOOK\nvec3 a = MODEL_MATRIX[3].xyz;\n#endif"]
	check(caught.all(func(c: String) -> bool: return _places(_strip(c), true).size() == 1), "a shader that reads the place is caught, whichever way")
	check(free.all(func(c: String) -> bool: return _places(_strip(c), true).is_empty()), "one that only turns or scales with it is not")
	var switch := "vec3 seed = still ? MODEL_MATRIX[3].xyz : own_seed;"
	check(_places(switch, true).size() == 1 and _places(switch, false).is_empty(), "a shader with a switch for it passes only with the switch off")


static func _strip(code: String) -> String:
	code = RegEx.create_from_string("//[^\\n]*|/\\*[\\s\\S]*?\\*/").sub(code.replace("\r", ""), "", true)
	var defined := {}
	var out := PackedStringArray()
	var on := [true]
	for l in code.split("\n"):
		var s := l.strip_edges()
		if s.begins_with("#define "):
			if on.back():
				defined[s.get_slice(" ", 1)] = true
		elif s.begins_with("#ifdef ") or s.begins_with("#ifndef "):
			on.append(on.back() and (defined.has(s.get_slice(" ", 1)) == s.begins_with("#ifdef ")))
		elif s.begins_with("#if "):
			on.append(on.back())   # (a sum: taken as true)
		elif s == "#else":
			var was: bool = on.pop_back()
			on.append(on.back() and not was)
		elif s.begins_with("#endif"):
			on.pop_back()
		elif on.back():
			out.append(s)
	return "\n".join(out)


# The lines of a shader that read a place. `still`: whether the material's switch is on.
func _places(code: String, still: bool) -> Array:
	var out := []
	for l in code.split("\n"):
		if not still and "still ?" in l:
			continue
		for r: RegEx in _res:
			if r.search(l) != null:
				out.append(l)
				break
	return out


func _mats(v: Node) -> Array:
	var out := []
	for g: GeometryInstance3D in v.find_children("*", "GeometryInstance3D", true, false):
		var all := [g.material_override, g.material_overlay]
		var mesh: Mesh = (g as MeshInstance3D).mesh if g is MeshInstance3D else ((g as MultiMeshInstance3D).multimesh.mesh if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null else null)
		if mesh != null and g.material_override == null:
			for i in mesh.get_surface_count():
				all.append((g as MeshInstance3D).get_active_material(i) if g is MeshInstance3D else mesh.surface_get_material(i))
		for m: Material in all:
			while m != null:
				out.append(m)
				m = m.next_pass
	return out


func _look(v: Node, t: String, bad: Dictionary, used: Dictionary) -> void:
	for m: Material in _mats(v):
		if m is BaseMaterial3D:
			if (m as BaseMaterial3D).uv1_world_triplanar or (m as BaseMaterial3D).uv2_world_triplanar:
				bad.get_or_add("a texture laid on by its place in the world", []).append(t)
			continue
		if not m is ShaderMaterial or (m as ShaderMaterial).shader == null:
			continue
		var sh := (m as ShaderMaterial).shader
		var id := sh.get_instance_id()
		if not _bare.has(id):
			_bare[id] = _strip(sh.code)
		_seen[id] = sh
		var code: String = _bare[id]
		for l: String in _places(code, (m as ShaderMaterial).get_shader_parameter("still") != false):
			var why := -1
			for i in ALLOWED.size():
				if (ALLOWED[i][0] as String) in l and (ALLOWED[i][1] as String) in code:
					why = i
					break
			if why < 0:
				var who: Array = bad.get_or_add(l, [])
				if not t in who:
					who.append(t)
			else:
				used[why] = true


# What it is drawn with, part by part: each material's shader and numbers (a texture or a mesh by which one it is).
func _worn(v: Node) -> Array:
	var out := []
	for m: Material in _mats(v):
		var line := [m.get_class()]
		if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
			var sh := (m as ShaderMaterial).shader
			line.append(sh.code.hash())
			for u: Dictionary in sh.get_shader_uniform_list():
				line.append((m as ShaderMaterial).get_shader_parameter(u["name"]))
		out.append(line)
	return out
