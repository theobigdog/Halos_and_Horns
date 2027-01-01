# Writes a finished map piece or prop down as plain data (finished_pieces.gd puts it back, and says why).
#
#   write(make)   a piece as plain data, or null, and `why` it can't be. It is made twice: what is the same object in both is shared by every copy
#                 of it in a game too, anything else is each copy's own. Then it is put back twice from the data alone, and written down again:
#                 unless that comes out the same to the last byte, the piece isn't kept, and is made by its script as ever.
#
# Not kept, on purpose: a piece with a script on a node that isn't in SCRIPTS (somebody has to have looked at what it does and needs), with a
# signal somebody listens to, with an object among its notes that isn't a node of its own or a plain resource, or that comes out different
# from one making to the next. Nothing can be wrong that way, only slower.
extends RefCounted

const Finished = preload("res://scripts/finished_pieces.gd")
const Ahead = preload("res://scripts/finished_ahead.gd")

const NODES := ["Node3D", "MeshInstance3D", "MultiMeshInstance3D", "StaticBody3D", "CollisionShape3D", "Area3D", "AnimatableBody3D", "OmniLight3D", "SpotLight3D", "Label3D",
		"Marker3D", "Node", "Sprite3D", "Decal", "AudioStreamPlayer3D", "ReflectionProbe", "VisibleOnScreenNotifier3D"]
# Resources that are their values and nothing else.
const PLAINS := ["BoxShape3D", "ConvexPolygonShape3D", "ConcavePolygonShape3D", "CylinderShape3D", "CapsuleShape3D", "SphereShape3D", "HeightMapShape3D",
		"BoxMesh", "PlaneMesh", "QuadMesh", "CylinderMesh", "SphereMesh", "CapsuleMesh", "PrismMesh", "TorusMesh", "TextMesh", "StandardMaterial3D", "ORMMaterial3D",
		"NoiseTexture2D", "FastNoiseLite", "Gradient", "GradientTexture1D", "GradientTexture2D", "Curve", "CurveTexture", "PhysicsMaterial", "FontVariation", "SystemFont", "AudioStreamWAV"]
# Stored by the engine, but not part of a piece.
const SKIPPED := ["script", "resource_path", "resource_scene_unique_id", "resource_local_to_scene", "resource_name", "editor_description", "debug_color", "debug_fill", "transform", "unique_name_in_owner",
		"emission_intensity", "light_intensity_lumens", "light_intensity_lux", "light_temperature"]   # (the last four: only with physical light units, which the game doesn't use)
# Scripts on nodes that have been looked at: theirs are kept, with what their variables hold. After each: the variables that are left as the
# script itself starts them, because no copy's is like another's or nothing is in them till it runs. ("a.gd/B": the class B inside a.gd.)
const SCRIPTS := {
	"lamp.gd": [], "prop_animator.gd": ["_tw", "_kit"], "traffic_signal.gd": [], "dance_floor_lit.gd": [], "power_triggers.gd": ["_tw", "_snd", "_feel", "_face"], "bouncy.gd": ["on_used"], "shrine.gd": [],
	"disco.gd": [], "awning_piano.gd": [], "clock_hands.gd": [], "chapel_bell.gd": [], "swing_gate.gd": [], "door_leaf.gd": [], "angel_school_fliers.gd": ["_rng"], "office_speaker.gd": [],
	"border_solids.gd/Guard": [], "firepit_burning.gd": [], "hot_tub_running.gd": [], "resort_hotel_pool_basin.gd": [], "fitted.gd/Volley": [], "fitted.gd/NetCourts": [],
	"fitted.gd/Choir": [], "fitted.gd/Funfair": [], "fitted.gd/HaloWorks": [], "fitted.gd/Lost": [], "fitted.gd/Museum": [],
	"fitted.gd/Office": [], "fitted.gd/WellDone": [], "playground_sway.gd": [],
	"parasol_fold.gd": [], "office_numbers.gd": [], "choir_works.gd": [], "darkhouse.gd": [], "funfair_striker.gd": [], "horn_mill_works.gd": [], "museum_alarm_works.gd": [], "demon_school_swarm.gd": [],
	"halo_works_press_works.gd": [], "cloud_sort.gd": [], "water_deep.gd": [], "music_store_dj.gd": ["_rng"], "cloud_houses_night.gd": [], "marble_garden_dusk.gd": [], "well_done_train_running.gd": [], "fitted.gd/Sticker": [],
	"blanket_props_cloth.gd": [], "backdrop.gd/Haze": [],
}
# What changes while the game runs for every piece at once (snow, night, the sun, the setting...), by a list in its script: script -> [variables, what of it changes].
# A piece put back takes it from there, as it is now, or puts its own there (finished_pieces.gd `_at_home`).
const HOMES := {"models.gd": [["_grime", "_grimes", "_snow_pass", "_snow_loose"], []], "town_windows.gd": [["_lit_mat", "_inside_mat"], ["night", "night_no"]],
		"decor.gd": [["_room_mats"], ["night"]], "flora.gd": [["_sun_mat"], ["to_sun", "night"]], "peepers.gd": [["_mat"], ["night"]], "bakery.gd": [["_mats"], ["detail"]],
		"demon_school_chase.gd": [["_mats"], ["chase_t", "chase_at", "chase_len"]], "water_deep.gd": [["_mats"], ["haze", "rings", "ring", "ring2", "ringed"]], "dance_floor_lit.gd": [["_mats"], ["clock"]],
		"cloud_houses_night.gd": [["_mats"], ["night"]], "finish2_b12_mats.gd": [["_mats"], ["night"]],
		"kitchen_light.gd": [["_mats"], ["kit_on", "detail", "kit_to_sun", "kit_sun", "kit_to_fill", "kit_fill", "kit_sky"]],
		"ground_block.gd": [["_tuft_mat"], ["cloths", "cloth_at", "cloth_way"]], "flora_meadow.gd": [["_cache"], ["cloths", "cloth_at", "cloth_way"]],   # (blanket_props_cloth.gd _tell)
		"terrain.gd": [["_mats"], ["hole_a", "hole_b", "hole_lo", "holes"]]}
# What isn't a node or a resource, but may be told about among notes and variables: its class, its variables.
const THINGS := ["ground_outline.gd/Plan", "ground_outline.gd/Bend", "hot_tub_running.gd/Plan", "resort_hotel_pool_basin.gd/Plan", "well_done_train_running.gd/Line"]
# Pictures that can't be read back without a window: script -> [the variable it is in, who gives it out].
const PICTURES := {"cloud_bank.gd": ["_puffs", "puffs"], "cumulus.gd": ["_puffs", "billows"]}
# Pictures made of an image that is a file of the game, just as it is: the file is named, and what is in it not kept (a fifth of all that the game's own maps
# come to). The scripts whose list `_res` has both: the image by its name, the picture by that and "_tex".
const OF_FILES := ["ash_rock.gd", "swamp_field.gd"]
const COUNTED := 1000000.0      # (_count_anew)

static var why := {}          # (this run) why pieces weren't kept -> how many
static var _stored := {}      # class -> [[property, what it is unless told], ...]
static var _signals := {}     # class -> its signals' names
static var _uniforms := {}    # shader text -> its uniforms' names
static var _instance := {}    # shader text -> its instance uniforms' names
static var _probe: Node3D
static var _re: RegEx
static var _inside := {}      # a class inside a script -> "a.gd/B"
static var _homes := {}       # a material -> [script, variable, key, which of its passes: 0 the first] (HOMES, as they are just now)
static var _snowed := {}      # the last passes of those whose snow comes and goes

# One copy of a piece, written down.
var nodes := []        # as above
var res := []          # its resources, those another is made with before it
var at := {}           # resource -> its place in there
var known: Dictionary  # resource -> [what it is, name, those it is made with, what is in it]; the same for both copies, so what they share is written once
var no := ""           # why it can't be
var whole := false     # only for a hash of it all (state)
var _tree := {}        # node -> its number


# What `make` makes, written down, or null.
static func write(make: Callable, again := Callable()) -> Variant:
	var a: Node = make.call()
	var b: Node = (again if again.is_valid() else make).call()
	var out = of(a, b)
	if a != null:
		a.free()
	if b != null:
		b.free()
	return out


# Two copies of a piece, written down as one; null, and `why`, if that can't be done.
static func of(a: Node, b: Node) -> Variant:
	if a == null or b == null:
		return null
	_look_for_homes()
	var known := {}
	var one := new(known)
	var two := new(known)
	if not one.take(a) or not two.take(b):
		return _no(one.no if one.no != "" else two.no)
	var out = _join(one, two)
	if out is String:
		return _no(out)
	# (and is that all there is to it? Put back from the bytes, by itself, and written down again)
	var bytes := var_to_bytes(out)
	var live := {}
	var c := Finished.read(bytes_to_var(bytes), live)
	var d := Finished.read(bytes_to_var(bytes), live)
	known = {}
	one = new(known)
	two = new(known)
	_look_for_homes()
	var same = _join(one, two) if one.take(c) and two.take(d) else "put back, it can't be written down (%s%s)" % [one.no, two.no]
	c.free()
	d.free()
	if same is String:
		return _no(same)
	if var_to_bytes(same) != bytes:
		return _no("comes back different (%s)" % _difference(out, same))
	return out


# A hash of all there is to one copy of a piece, for its id (finished_ids.gd: is it still what the code makes?). Nothing is kept of it, so no second copy and
# no proof. What has its home in a script is looked into here: its name alone would not tell that it has changed. `facts`: a building's.
static func state(n: Node, facts := {}) -> String:
	if n == null:
		return "nothing"
	_look_for_homes()
	var one := new({})
	one.whole = true
	if not one.take(n):
		_no(one.no)
		return "can't be kept: " + one.no
	if not facts.is_empty():   # (how big it stands there is the map's to say)
		one.nodes[0][Finished.N_PLACE] = null
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(var_to_bytes([one.nodes, facts]))
	for r in one.res:
		h.update(one.known[r][1].to_ascii_buffer())
	return h.finish().hex_encode()


static func _look_for_homes() -> void:
	_homes.clear()
	_snowed.clear()
	for f: String in HOMES:
		var path := "res://scripts/" + f
		if not ResourceLoader.has_cached(path):
			continue
		var s: Script = load(path)
		for v: String in HOMES[f][0]:
			var d = s.get(v)
			if d is Material and not _homes.has(d):
				_homes[d] = [f, v, null, 0]
			elif d is Dictionary:
				for k in d:
					if d[k] is Material and not _homes.has(d[k]):
						_homes[d[k]] = [f, v, k, 0]
					if f == "models.gd":
						_snowed[s._last_pass(d[k])] = true
	for f: String in PICTURES:
		if ResourceLoader.has_cached("res://scripts/" + f) and load("res://scripts/" + f).get(PICTURES[f][0]) != null:
			_homes[load("res://scripts/" + f).get(PICTURES[f][0])] = [f, PICTURES[f][1], null, 0]
	for f: String in OF_FILES:
		var d: Dictionary = load("res://scripts/" + f)._res if ResourceLoader.has_cached("res://scripts/" + f) else {}
		for k: String in d:
			if k.ends_with("_tex"):
				d[k].set_meta(&"file", d[k.trim_suffix("_tex")].resource_path)   # (a note: one put back has it as well)
	for m: Resource in _homes.keys().filter(func(x): return x is Material):   # (what is drawn after one of those is that very one's too)
		var e: Array = _homes[m]
		var n := 1
		while not _snowed.has(m) and m.next_pass != null and not _homes.has(m.next_pass):
			m = m.next_pass
			_homes[m] = [e[0], e[1], e[2], n]
			n += 1


static func _no(because: String) -> Variant:
	why[because] = why.get(because, 0) + 1
	return null


# The two copies' books as one, or why they aren't the same piece.
static func _join(one: RefCounted, two: RefCounted) -> Variant:
	if one.nodes.size() != two.nodes.size() or one.res.size() != two.res.size():
		return "differs from one making to the next (its parts)"
	for i in one.res.size():
		if one.known[one.res[i]][1] != two.known[two.res[i]][1]:
			return "differs from one making to the next (a %s)" % one.res[i].get_class()
	if var_to_bytes(one.nodes) != var_to_bytes(two.nodes):
		return "differs from one making to the next (%s)" % _difference([one.nodes, []], [two.nodes, []])
	var out := []
	var twice := {}
	for i in one.res.size():
		var e: Array = one.known[one.res[i]]   # [what it is, name, those it is made with, what is in it]
		var with := PackedInt32Array()
		for r in e[2]:
			with.append(one.at[r])
		var nth: int = twice.get(e[1], 0)   # (two of a piece's resources may be alike and still be two)
		twice[e[1]] = nth + 1
		out.append([e[0], one.res[i] != two.res[i], e[1] if nth == 0 else "%s %d" % [e[1], nth], with, e[3]])
	return [one.nodes, out]


# (for `why`: the first thing that isn't the same)
static func _difference(x: Array, y: Array) -> String:
	for i in mini(x[0].size(), y[0].size()):
		for k in x[0][i].size():
			if var_to_bytes(x[0][i][k]) != var_to_bytes(y[0][i][k]):
				var p = x[0][i][k]
				var q = y[0][i][k]
				if p is Array and q is Array:
					for j in mini(p.size(), q.size()):
						if var_to_bytes(p[j]) != var_to_bytes(q[j]):
							return "%s %s: %s" % [x[0][i][Finished.N_CLASS], ["class", "parent", "name", "place", "value", "value", "notes", "notes", "groups", "more"][k], str(p[j - 1] if j % 2 == 1 else p[j]).left(40)]
				if p is Dictionary and q is Dictionary:
					for j in p:
						if not q.has(j) or var_to_bytes(p[j]) != var_to_bytes(q[j]):
							return "%s's note %s" % [x[0][i][Finished.N_CLASS], str(j).left(40)]
				return "%s: %s, %s" % [x[0][i][Finished.N_CLASS], str(p).left(60), str(q).left(60)]
	for i in mini(x[1].size(), y[1].size()):
		if var_to_bytes(x[1][i]) != var_to_bytes(y[1][i]):
			return "resource %s, own %s and %s" % [x[1][i][0], x[1][i][1], y[1][i][1]]
	return "how many there are"


static func _stored_of(cls: StringName) -> Array:
	if not _stored.has(cls):
		var out := []
		for p in ClassDB.class_get_property_list(cls):
			if p["usage"] & PROPERTY_USAGE_STORAGE and not p["name"] in SKIPPED:
				out.append([StringName(p["name"]), ClassDB.class_get_property_default_value(cls, p["name"])])
		_stored[cls] = out
	return _stored[cls]


static func _signals_of(n: Node) -> Array:
	var cls := n.get_class()
	if not _signals.has(cls):
		_signals[cls] = ClassDB.class_get_signal_list(cls).map(func(s): return StringName(s["name"]))
	return _signals[cls]


# The names of a shader's uniforms, read out of its text (asked from a worker, the engine answers through the main thread). Several may stand on one line.
static func _uniforms_of(code: String, instance := false) -> PackedStringArray:
	var to := _instance if instance else _uniforms
	if not to.has(code):
		if _re == null:
			_re = RegEx.create_from_string("\\b(global\\s+|instance\\s+)?uniform\\s+(?:(?:lowp|mediump|highp)\\s+)?\\w+\\s*(?:\\[[^\\]]*\\]\\s*)?(\\w+)")
		var plain := PackedStringArray()
		var each := PackedStringArray()
		for m in _re.search_all(code):
			if m.get_string(1) == "":
				plain.append(m.get_string(2))
			elif m.get_string(1).begins_with("instance"):
				each.append(m.get_string(2))
		_uniforms[code] = plain
		_instance[code] = each
	return to[code]


func _init(k: Dictionary) -> void:
	known = k

func take(root: Node) -> bool:
	var all := [root]
	var i := 0
	while i < all.size():   # (every parent before its children)
		var n: Node = all[i]
		_tree[n] = i
		if n.get_child_count(true) != n.get_child_count():
			return _not("a hidden child")
		all.append_array(n.get_children())
		i += 1
	for n: Node in all:
		if not _node(n):
			return false
	return true

func _not(because: String) -> bool:
	if no == "":
		no = because
	return false

func _node(n: Node) -> bool:
	var cls := n.get_class()
	if not cls in NODES:
		return _not("a %s" % cls)
	var more := {}
	var named := str(n.name)
	var e := [StringName(cls), _tree.get(n.get_parent(), -1), "" if named.begins_with("@") else named, null, [], [], {}, {}, [], more]
	var s: GDScript = n.get_script()
	if s != null and not _script(n, s, more):
		return false
	if n is Node3D:
		e[Finished.N_PLACE] = _place(n)
	for p: Array in _stored_of(cls):
		var v = n.get(p[0])
		if v == null and p[1] == null or typeof(v) == typeof(p[1]) and v == p[1]:
			continue
		if not _put(e[Finished.N_PLAIN], e[Finished.N_WITH], p[0], v):
			return _not("%s.%s: %s" % [cls, p[0], no])
	if n is MeshInstance3D and n.mesh != null:
		for i in n.get_surface_override_material_count():
			if n.get_surface_override_material(i) != null and not _put(e[Finished.N_PLAIN], e[Finished.N_WITH], &"surface_material_override/%d" % i, n.get_surface_override_material(i)):
				return _not("a surface's material: " + no)
		for i in n.get_blend_shape_count():
			if n.get_blend_shape_value(i) != 0.0:
				return _not("a mesh in motion")
	if n is GeometryInstance3D and not _instance_values(n, more):
		return false
	for m: StringName in n.get_meta_list():
		if m == &"gmix_on":   # (watch() below puts it there)
			continue
		if not _note(e[Finished.N_NOTES], e[Finished.N_NOTES_WITH], m, n.get_meta(m)):
			return _not("the note %s: %s" % [m, no])
	for g: StringName in n.get_groups():
		e[Finished.N_GROUPS].append(g)
	if not _heard(n, more):
		return false
	if n is Node3D and (n.is_transform_notification_enabled() or n.is_local_transform_notification_enabled()):
		more["hears"] = [n.is_transform_notification_enabled(), n.is_local_transform_notification_enabled()]
	if n is PhysicsBody3D and not n.get_collision_exceptions().is_empty():
		return _not("something goes through it")
	if n.owner != null:
		if not _tree.has(n.owner):
			return _not("somebody else's node")
		more["owner"] = _tree[n.owner]
	if n.scene_file_path != "":
		more["scene"] = n.scene_file_path
	nodes.append(e)
	return true

# Who listens to it, and what it listens to: a method of one of the piece's own nodes (or a ground piece's two, ground_mix.gd `watch`).
func _heard(n: Node, more: Dictionary) -> bool:
	var watched := n.has_meta("gmix_on")
	var names := _signals_of(n)
	if n.get_script() != null:
		names = names + (n.get_script() as Script).get_script_signal_list().map(func(x): return StringName(x["name"]))
	for sg: StringName in names:
		var got := n.get_signal_connection_list(sg)
		if watched and sg in [&"tree_entered", &"tree_exiting"] and got.size() == 1:
			continue
		for c: Dictionary in got:
			var to: Callable = c["callable"]
			var who := to.get_object()
			if not who is Node or not _tree.has(who) or not who.has_method(to.get_method()) or to.get_unbound_arguments_count() > 0 or to.get_bound_arguments().any(_has_objects):
				return _not("somebody listens to its %s" % sg)
			if not more.has("wires"):
				more["wires"] = []
			more["wires"].append([sg, _tree[who], to.get_method(), to.get_bound_arguments(), c["flags"]])
	for c: Dictionary in n.get_incoming_connections():
		var from: Signal = c["signal"]
		if from.get_object() is Node and _tree.has(from.get_object()):
			continue   # (said there)
		var by := str((c["callable"] as Callable).get_method())
		if from.get_object() is Node or not (by == "" or "::" in by):   # (the engine's own: its mesh, its shape, the sound. In the released game those have no name)
			return _not("it listens to a %s" % from.get_name())
	if watched:
		more["watch"] = true
	return true

func _script(n: Node, s: GDScript, more: Dictionary) -> bool:
	var called := _called(s, SCRIPTS)
	if not SCRIPTS.has(called):
		return _not("a script on it (%s)" % called)
	var left: Array = SCRIPTS[called]
	var plain := []
	var with := []
	for p in s.get_script_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and not p["name"] in left:
			if not _put(plain, with, StringName(p["name"]), n.get(p["name"])):
				return _not("%s.%s: %s" % [called, p["name"], no])
	more["script"] = called
	more["vars"] = plain
	more["vars_with"] = with
	return true

# "a.gd", or "a.gd/B" for a class inside one (of those in `table`: any other is "one inside another").
static func _called(s: Script, table) -> String:
	if s.resource_path != "":
		return s.resource_path.trim_prefix("res://scripts/")
	if not _inside.has(s):
		for k: String in table:
			if "/" in k and ResourceLoader.has_cached("res://scripts/" + k.get_slice("/", 0)):
				_inside[Finished.script_of(k)] = k
	return _inside.get(s, "one inside another")

# What its shaders are told for this one alone.
func _instance_values(g: GeometryInstance3D, more: Dictionary) -> bool:
	var mats := [g.material_override, g.material_overlay]
	var mesh: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh != null else null)
	if mesh != null:
		for i in mesh.get_surface_count():
			mats.append(mesh.surface_get_material(i))
			if g is MeshInstance3D:
				mats.append(g.get_surface_override_material(i))
	var told := []
	for m in mats:
		while m != null:
			if m is ShaderMaterial and m.shader != null:
				for u in _uniforms_of(m.shader.code, true):
					var v = g.get_instance_shader_parameter(u)
					if v != null and not told.has(u):
						if v is Object:
							return _not("an instance uniform")
						told.append_array([u, v])
			m = m.next_pass
	if not told.is_empty():
		more["told"] = told
	return true

# [where, how turned, how big], or its whole transform, or null (at zero): whichever gives all of them back as they are.
static func _place(n: Node3D) -> Variant:
	var t := n.transform
	var r := n.rotation
	var s := n.scale
	if t == Transform3D() and r == Vector3.ZERO and s == Vector3.ONE:
		return null
	if _probe == null:
		_probe = Node3D.new()
	_probe.transform = Transform3D()
	_probe.rotation_order = n.rotation_order
	_probe.position = t.origin
	if r == Vector3.ZERO and s == Vector3.ONE and _probe.transform == t:
		return t.origin
	_probe.rotation = r
	_probe.scale = s
	return [t.origin, r, s] if _probe.transform == t and _probe.rotation == r and _probe.scale == s else t

# A value into one of two lists: as it is, or (with a node or a resource somewhere in it) told about.
func _put(plain: Array, with: Array, key: StringName, v) -> bool:
	if not _has_objects(v):
		plain.append(key)
		plain.append(v)
		return true
	var e = _told(v)
	if no != "":
		return false
	with.append(key)
	with.append(e)
	return true

func _note(plain: Dictionary, with: Dictionary, key: StringName, v) -> bool:
	if not _has_objects(v):
		plain[key] = v if not whole or not v is String and not v is StringName or not v.begins_with("@") else v.get_slice("@", 1)   # (a name the engine gave has a number that goes on)
		return true
	var e = _told(v)
	with[key] = e
	return no == ""

static func _has_objects(v) -> bool:
	match typeof(v):
		TYPE_OBJECT:
			return v != null
		TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			return true
		TYPE_ARRAY:
			if (v as Array).is_typed() and v.get_typed_builtin() != TYPE_OBJECT and not v.get_typed_builtin() in [TYPE_ARRAY, TYPE_DICTIONARY, TYPE_CALLABLE]:
				return false
			for x in v:
				if _has_objects(x):
					return true
			return v.get_typed_builtin() == TYPE_OBJECT
		TYPE_DICTIONARY:
			for x in v:
				if _has_objects(x) or _has_objects(v[x]):
					return true
	return false

# [0, number]: a resource; [1, number]: a node; [2, list]; [3, names and values]; [4, a value]; [5, list, class, script]: a list of one class only;
# [6, seed, state]: a random number generator; [7, class, its variables, those with something in them]: a thing of one of our own small classes
func _told(v) -> Variant:
	if v is Array:
		var list := (v as Array).map(func(x): return _told(x) if x != null else [4, null])
		if v.get_typed_builtin() == TYPE_OBJECT:
			var of_ours := ""
			if v.get_typed_script() != null:
				of_ours = _called(v.get_typed_script(), THINGS)
				if not of_ours in THINGS:
					_not("a list of a script's own")
			return [5, list, v.get_typed_class_name(), of_ours]
		if v.is_typed():
			_not("a list of lists")
		return [2, list]
	if v is Dictionary:
		var out := []
		if v.is_typed():
			_not("a typed dictionary")
		for x in v:
			out.append(_told(x))
			out.append(_told(v[x]))
		return [3, out]
	if v is Node:
		if not _tree.has(v):
			_not("a node of somebody else's")
			return null
		return [1, _tree[v]]
	if v is Resource:
		return [0, number(v)]
	if v is RandomNumberGenerator:
		return [6, v.seed, v.state]
	if v is RefCounted and v.get_script() != null and _called(v.get_script(), THINGS) in THINGS:
		var plain := []
		var with := []
		for p in (v.get_script() as Script).get_script_property_list():
			if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
				_put(plain, with, StringName(p["name"]), v.get(p["name"]))
		return [7, _called(v.get_script(), THINGS), plain, with]
	if v is Object and v != null or v is Callable or v is Signal or v is RID:
		_not("a %s" % (v.get_class() if v is Object else type_string(typeof(v))))
		return null
	return [4, v]

# ---- resources ----

# Its place in the book, put there (after what it is made with) if it is new. -1, and `no`, if it can't be.
func number(o: Resource) -> int:
	if at.has(o):
		return at[o]
	if not known.has(o):
		var with := []
		var e = _resource(o, with)
		if e == null:
			_not("a %s" % o.get_class())
			return -1
		var h := HashingContext.new()
		h.start(HashingContext.HASH_MD5)
		h.update(var_to_bytes([e[0], e[1].slice(0, 4) if e[0] == Ahead.HOME else e[1]]))   # (one with a home is known by that)
		for r in with if e[0] != Ahead.HOME else []:
			if not known.has(r):
				return -1
			h.update(known[r][1].to_ascii_buffer())
		known[o] = [e[0], h.finish().hex_encode(), with, e[1]]
	for r in known[o][2]:
		number(r)
	at[o] = res.size()
	res.append(o)
	return at[o]

# (which of those it is made with)
func _with(o: Resource, with: Array) -> int:
	if o == null:
		return -1
	if not with.has(o):
		with.append(o)
		number(o)
	return with.find(o)

# [what it is, what is in it]
func _resource(o: Resource, with: Array) -> Variant:
	if _homes.has(o) and not o is Material:
		return [Ahead.HOME, _homes[o] + [-1, null]]
	if _homes.has(o) and not whole:   # (`whole`: which list has it may hang on what was made before it)
		var e = _bare(o, with)
		return null if e == null else [Ahead.HOME, _homes[o] + e]
	return _bare(o, with)

func _bare(o: Resource, with: Array) -> Variant:
	if o.get_script() != null:
		return null
	if o.resource_path.begins_with("res://") and not "::" in o.resource_path:
		return [Ahead.FILE, o.resource_path]
	var notes := {}
	for m: StringName in o.get_meta_list():
		if _has_objects(o.get_meta(m)):
			_not("a note on a %s: %s" % [o.get_class(), m])
			return null
		notes[m] = o.get_meta(m)
	var cls := o.get_class()
	if cls == "Shader":
		return [Ahead.SHADER, [o.code, o.resource_name, notes]]
	if cls == "ShaderMaterial":
		return _paint(o, with, notes)
	if cls == "ArrayMesh":
		return _mesh(o, with, notes)
	if cls == "MultiMesh":
		var buf: PackedFloat32Array = o.buffer
		if o.instance_count > 0 and buf.is_empty():
			_not("a MultiMesh whose places are lost")
			return null
		return [Ahead.MULTI, [o.transform_format, o.use_colors, o.use_custom_data, o.instance_count, o.visible_instance_count, o.custom_aabb, buf, _with(o.mesh, with), o.resource_name, notes]]
	if cls == "ImageTexture" and notes.has(&"file"):
		return [Ahead.PICTURE, [o.resource_name, notes]]
	if cls == "ImageTexture":
		var im: Image = o.get_image()
		if im == null or im.is_empty():
			return null
		return [Ahead.IMAGE, [im.get_width(), im.get_height(), im.has_mipmaps(), im.get_format(), im.get_data(), o.resource_name, notes]]
	if cls == "ImageTexture3D":
		var layers: Array = o.get_data()
		if layers.is_empty() or layers.any(func(x): return x == null or x.is_empty()):
			return null
		return [Ahead.IMAGE3D, [o.get_format(), o.get_width(), o.get_height(), o.get_depth(), o.has_mipmaps(), layers.map(func(x): return [x.get_width(), x.get_height(), x.has_mipmaps(), x.get_data()]), o.resource_name, notes]]
	if not cls in PLAINS:
		return null
	var plain := []
	var made_with := []
	for p: Array in _stored_of(cls):
		var v = o.get(p[0])
		if v == null and p[1] == null or typeof(v) == typeof(p[1]) and v == p[1]:
			continue
		if v is Resource:
			made_with.append(p[0])
			made_with.append(_with(v, with))
		elif _has_objects(v):
			return null
		else:
			plain.append(p[0])
			plain.append(v)
	return [Ahead.PLAIN, [StringName(cls), plain, made_with, o.resource_name, notes]]

func _paint(o: ShaderMaterial, with: Array, notes: Dictionary) -> Variant:
	var plain := []
	var made_with := []
	var changes: Array = HOMES[_homes[o][0]][1] if _homes.has(o) else []
	if o.shader != null:
		for u in _uniforms_of(o.shader.code):
			var v = o.get_shader_parameter(u)
			if u in changes and whole:   # (that it changes, not what it is just now)
				plain.append_array([u, _homes[o][0]])
			if v == null or u in changes:
				continue
			if v is Resource:
				made_with.append(u)
				made_with.append(_with(v, with))
			elif v is Array and _has_objects(v):   # (a list of pictures)
				made_with.append(u)
				made_with.append((v as Array).map(func(x): return _with(x, with)))
			elif _has_objects(v):
				return null
			else:
				plain.append(u)
				plain.append(v)
	var next: Material = o.next_pass if not _snowed.has(o) else null
	return [Ahead.PAINT, [_with(o.shader, with), plain, made_with, _with(next, with), o.render_priority, o.resource_name, notes]]

# The building kits count their smoothing groups on from piece to piece, and the count stays in UV2 (kitchen_parts.gd and fine_kit.gd `grp`). The same mesh made
# in two games would be two that way: each surface has its own count in here. (COUNTED: where they start in a game that writes, finished_pieces.gd `writes`, so
# that they can be told from whatever else may stand in UV2.)
static func _count_anew(s: Dictionary) -> void:
	var format: int = s["format"]
	if format & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES:
		return
	var n: int = s["vertex_count"]
	var all := (s["attribute_data"] as PackedByteArray).to_float32_array()
	var step := RenderingServer.mesh_surface_get_format_attribute_stride(format, n) >> 2
	var anew := {}
	for i in range(RenderingServer.mesh_surface_get_format_offset(format, n, Mesh.ARRAY_TEX_UV2) >> 2, all.size(), step):
		var g := all[i]
		if g >= COUNTED:
			if not anew.has(g):
				anew[g] = anew.size() + 1.0
			all[i] = anew[g]
	if not anew.is_empty():
		s["attribute_data"] = all.to_byte_array()


func _mesh(o: ArrayMesh, with: Array, notes: Dictionary) -> Variant:
	var surfaces := []
	var paints := PackedInt32Array()
	for s: Dictionary in o.get("_surfaces"):
		if int(s.get("vertex_count", 0)) == 0:   # (the engine makes none without corners: lost, see map_cache.gd)
			_not("a mesh that is lost")
			return null
		var c := s.duplicate()
		paints.append(_with(c.get("material"), with))
		c.erase("material")
		if int(c["format"]) & Mesh.ARRAY_FORMAT_TEX_UV2:
			_count_anew(c)
		surfaces.append(c)
	return [Ahead.MESH, [surfaces, paints, o.custom_aabb, o.get("_blend_shape_names") if o.get_blend_shape_count() > 0 else null, o.blend_shape_mode if o.get_blend_shape_count() > 0 else 1, o.resource_name, notes, _with(o.shadow_mesh, with)]]
