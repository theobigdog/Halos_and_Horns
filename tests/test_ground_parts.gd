# Each kind of ground gets a shader with its own part of GroundBlock.SHADER only (GroundBlock.PARTS). What a part leaves out must not be anything its
# kinds are drawn with, or they come up black: so here the text is read as the graphics card's compiler reads it, once whole and once with the kind's
# own part, and both have to lead to the same line for its top, its sides and its glow.
#   godot --headless -s res://tests/test_ground_parts.gd
extends SceneTree

const GB := preload("res://scripts/ground_block.gd")
const GM := preload("res://scripts/ground_mix.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	var ids := []
	for k: String in GB._KIND_ID:
		if GB._KIND_ID[k] != null and not GB._KIND_ID[k] in ids:
			ids.append(GB._KIND_ID[k])
	ids.sort()
	check(ids.size() > 30, "there are kinds to look at (%d)" % ids.size())
	var in_parts := []
	for p: String in GB.PARTS:
		in_parts.append_array(GB.PARTS[p])
	in_parts.sort()
	check(in_parts == ids, "every kind is in one part, and in one only %s" % [_odd(ids, in_parts)])
	# Kinds that blend into each other are drawn by each other's shader: they have to share a part.
	var soft: Array = GB.PARTS["SOFT"].duplicate()
	soft.sort()
	var mix: Array = GM.SOFT.duplicate()
	mix.sort()
	check(soft == mix, "the part SOFT is what ground_mix.gd lets blend %s" % [_odd(soft, mix)])
	var re := RegEx.create_from_string("bool mix_soft\\(int k\\) \\{ return (.*?); \\}")
	var said := re.search(GB.SHADER).get_string(1)
	check(ids.filter(func(i: int) -> bool: return _true(said, {"k": i})) == soft, "and what the shader's own mix_soft says")

	var whole := _read(GB.SHADER)
	check("#" not in whole, "the shader has no words for the compiler that this test cannot read")
	for f: Array in [["top_mat_k", "k"], ["side_mat", "kind"], ["hell_glow", "kind"]]:
		var bad := []
		var lines := {}
		for i: int in ids:
			for worn in [false, true]:
				var there := _way(_body(whole, f[0]), f[1], i)
				var here := _way(_body(_read(_with(i, worn, false)), f[0]), f[1], i)
				lines[there] = true
				if there != here or (f[0] == "top_mat_k" and here == ""):
					bad.append("%d: %s, not %s" % [i, here.left(60), there.left(60)])
		check(bad.is_empty() and lines.size() > 2, "%s: each kind goes the same way with its own part (%d ways) %s" % [f[0], lines.size(), ", ".join(bad.slice(0, 3))])

	# Only the grounds that blend need the neighbours' code; the Appearances only a piece that has one.
	var odd := []
	for i: int in ids:
		for worn in [false, true]:
			for low in [false, true]:
				var t := _read(_with(i, worn, low))
				var main := t.substr(t.find("void fragment()"))
				if ("ground_neighbour(" in main) != (i in soft and not low) or ("land_top(" in main) != (i in soft and not low) or ("wear_top(" in main) != worn:
					odd.append(i)
				if t.count("{") != t.count("}") or t.count("(") != t.count(")"):
					odd.append("%d: brackets" % i)
	check(odd.is_empty(), "neighbours are looked for by grounds that blend, Appearances drawn for a piece that has one %s" % [odd])

	# What the game asks for.
	var g: GDScript = load("res://scripts/graphics.gd")
	var was: int = g.quality
	var kinds := {}
	for q in [0, 2]:
		g.quality = q
		for k: String in GB._KIND_ID:
			if GB._KIND_ID[k] == null or k in ["lava_flags", "lava_pool", "holy_pool"]:   # (those have their own shaders: ash_ground.gd, holy_water.gd)
				continue
			for wear in ([0, 3] if GB.takes_wear(k) else [0]):
				var m: ShaderMaterial = GB._mat(k, q, Color.WHITE, wear)
				var part := _with(GB._KIND_ID[k], wear > 0, q == 0)
				if m.shader.code.replace(" ", "").replace("\t", "").replace("\n", "").replace("\r", "") != part.replace(" ", "").replace("\t", "").replace("\n", "").replace("\r", ""):
					odd.append([k, q, wear])
				kinds[m.shader] = true
	g.quality = was
	check(odd.is_empty(), "every kind's material has the shader with its part %s" % [odd.slice(0, 5)])
	check(kinds.size() == 22, "they share %d shaders in all (22)" % kinds.size())
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(failures)


func _odd(a: Array, b: Array) -> Array:
	return a.filter(func(x: int) -> bool: return a.count(x) != b.count(x)) + b.filter(func(x: int) -> bool: return a.count(x) != b.count(x))


func _with(id: int, worn: bool, low: bool) -> String:
	return GB.SHADER.replace("render_mode cull_back;", "render_mode cull_back;" + GB.part(id, worn) + ("\n#define LOW" if low else ""))


# The text without its remarks, and without what its #ifdefs leave out.
func _read(text: String) -> String:
	var said := {}
	var on := [true]
	var out := PackedStringArray()
	for line in RegEx.create_from_string("//[^\n]*").sub(text.replace("\r", ""), "", true).split("\n"):
		var w := line.strip_edges()
		if w.begins_with("#ifdef "):
			on.append(on[-1] and said.has(w.trim_prefix("#ifdef ").strip_edges()))
		elif w.begins_with("#ifndef "):
			on.append(on[-1] and not said.has(w.trim_prefix("#ifndef ").strip_edges()))
		elif w.begins_with("#if "):
			var cond := w.trim_prefix("#if ")
			for m in RegEx.create_from_string("defined\\((\\w+)\\)").search_all(cond):
				cond = cond.replace(m.get_string(), "true" if said.has(m.get_string(1)) else "false")
			on.append(on[-1] and _true(cond, {}))
		elif w == "#else":
			var up: bool = on[-2]
			on[-1] = up and not on[-1]
		elif w == "#endif":
			on.pop_back()
		elif not on[-1]:
			pass
		elif w.begins_with("#define ") and w.get_slice_count(" ") == 2:
			said[w.get_slice(" ", 1)] = true
		else:
			out.append(line)
	assert(on.size() == 1, "an #ifdef without its #endif")
	return "\n".join(out)


func _body(text: String, name: String) -> String:
	var from := RegEx.create_from_string("\\w+ %s\\([^)]*\\) \\{" % name).search(text)
	var i := from.get_end()
	var deep := 1
	while deep > 0:
		deep += 1 if text[i] == "{" else -1 if text[i] == "}" else 0
		i += 1
	return text.substr(from.get_end(), i - from.get_end() - 1)


# Which lines of a function are reached with this kind: every `if (...)` about the kind alone is answered, what it guards is taken or left, and a
# `return` ends it.
func _way(body: String, name: String, id: int) -> String:
	var out := PackedStringArray()
	_walk(body, name, id, out)
	return " ".join(" ".join(out).split(" ", false))


func _walk(s: String, name: String, id: int, out: PackedStringArray) -> bool:
	var i := 0
	var taken := false   # (of the if just before: an else belongs to it)
	while i < s.length():
		var rest := s.substr(i).strip_edges(true, false)
		if rest == "":
			return false
		i = s.length() - rest.length()
		var is_else := rest.begins_with("else")
		if is_else:
			rest = rest.trim_prefix("else").strip_edges(true, false)
			i = s.length() - rest.length()
		var go := not (is_else and taken)
		if rest.begins_with("if (") or rest.begins_with("if("):
			var a := rest.find("(") + 1
			var b := a
			var deep := 1
			while deep > 0:
				deep += 1 if rest[b] == "(" else -1 if rest[b] == ")" else 0
				b += 1
			var cond := rest.substr(a, b - a - 1)
			var about_kind := true
			for m in RegEx.create_from_string("[A-Za-z_]\\w*").search_all(cond):
				about_kind = about_kind and m.get_string() == name
			assert(about_kind, "an `if` here is about something else than the kind: " + cond)
			var yes := go and _true(cond, {name: id})
			var part := _next(rest.substr(b))
			i += b + part[1]
			if yes and _walk(part[0], name, id, out):
				return true
			taken = taken and is_else or yes
			continue
		var part := _next(rest)
		i += part[1]
		if go:
			if (part[0] as String).strip_edges().begins_with("return"):
				out.append((part[0] as String).strip_edges())
				return true
			out.append(part[0])
		taken = false
	return false


# The next statement or block: [its text, where it ends].
func _next(s: String) -> Array:
	var from := s.length() - s.strip_edges(true, false).length()
	if s[from] == "{":
		var i := from + 1
		var deep := 1
		while deep > 0:
			deep += 1 if s[i] == "{" else -1 if s[i] == "}" else 0
			i += 1
		return [s.substr(from + 1, i - from - 2), i]
	var end := s.find(";", from) + 1
	return [s.substr(from, end - from), end]


func _true(cond: String, values: Dictionary) -> bool:
	var e := Expression.new()
	var err := e.parse(cond.replace("||", " or ").replace("&&", " and ").replace("!", " not ").replace(" not =", " !="), PackedStringArray(values.keys()))
	assert(err == OK, "cannot read `%s`: %s" % [cond, e.get_error_text()])
	return bool(e.execute(values.values()))
