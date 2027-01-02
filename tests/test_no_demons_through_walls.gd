# Nobody sees another player's demon through walls (the rule of Jan 1 2027): not its name, not its shape, not whether it is a prop or a
# demon. That goes for the other demons as much as for the angels. Three ways it could go wrong, each looked at here:
#   told:   the host's messages are caught on their way, and none may tie a demon's name to a body or a place
#   drawn:  everything under a demon (body, disguise, minion, aura, flames, name), and what its skills leave behind, is walked: nothing
#           of it may be drawn over what stands before it
#   code:   every script and shader that can draw through walls is on a short list (THROUGH), with the reason. A new one fails.
# One computer, no network: the real host (net_game.gd) with its messages caught, and a guest's net_game.gd that is handed them.
#   godot --headless --fixed-fps 60 -s res://tests/test_no_demons_through_walls.gd
extends SceneTree

const NetGame = preload("res://scripts/net_game.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Characters = preload("res://scripts/characters.gd")
const MapData = preload("res://scripts/map_data.gd")
const PowerUpLooks = preload("res://scripts/powerup_looks.gd")

const NAMES := {1: "Hosty", 2: "Uriel", 3: "Mikael", 4: "Abaddon", 5: "Belial", 6: "Crocell"}   # 2 and 3 are angels. The host: one, then a demon
const FORMS := {4: "", 5: "crate", 6: "tiki_torch"}   # the demons: one in its own body, with a minion and an aura, and two disguised

# What draws through walls, or could: file -> [lines of it, why no demon is seen by that].
const THROUGH := {
	"scripts/remote_player.gd": [1, "the name over somebody: only angels are given one, and only other angels' (looked at below)"],
	"scripts/cloud_bank.gd": [1, "a cloud works out by itself what stands before it"],
	"scripts/darkhouse_gloom.gd": [1, "so does the dark of the Darkhouse"],
	"scripts/fire.gd": [2, "so do Hellfire's ball and its soot"],
	"scripts/liquid_fire.gd": [1, "so does a burning puddle on uneven ground"],
	"scripts/powerup_looks.gd": [1, "the mark over a power-up lying about, for the team it is for: it stays where it fell and goes with nobody (looked at below)"],
	"scripts/powerups.gd": [1, "...and its name"],
	"scripts/plain_first.gd": [2, "draws nothing: looks whether a material does"],
	"scripts/editor.gd": [4, "Creative: the selection and its tabs, the brush's ring, the other builders' names"],
	"scripts/editor_axes.gd": [1, "Creative: the axes"], "scripts/editor_locks.gd": [1, "Creative: the locks"],
	"scripts/map_fx.gd": [1, "Creative: what an effect is called"], "scripts/power_links.gd": [1, "Creative: the lines from a lever to what it works"],
}
const CAN := "no_depth_test|depth_test_disabled|depth_test_inverted|DEPTH_TEST_|stencil_mode|STENCIL_MODE"   # (stencils make x-rays)
const NAMED_IN := ["s_scoreboard", "s_chat", "s_lobby", "s_announce"]   # the only messages that may name a demon: the Tab list, chat, the lobby, the news

var main: Node
var net: Node
var wire
var failures := 0
var passes := 0


class Host extends NetGame:
	var clock := 1000.0
	func now() -> float:
		return clock


class Wire extends MultiplayerAPIExtension:
	var sender := 0
	var sent := []       # [to, method, arguments]
	func _rpc(peer: int, _object: Object, method: StringName, args: Array) -> Error:
		sent.append([peer, str(method), args.duplicate(true)])
		return OK
	func _get_remote_sender_id() -> int:
		return sender
	func _get_unique_id() -> int:
		return 1


func check(cond: bool, what: String, wrong := []) -> void:
	print(("PASS  " if cond else "FAIL  ") + what + ("" if wrong.is_empty() else ": " + str(wrong.slice(0, 6))))
	passes += int(cond)
	failures += int(not cond)


func _initialize() -> void:
	seed(20270101)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	await frames(5)
	main.load_map(MapData.clean({"size": 60, "ceiling": 40, "random_props": 0, "pieces": []}))
	await frames(5)
	_code()
	_eyes()
	await _pickups()
	for host_is: String in ["angel", "demon"]:
		await _round(host_is)
		await _told()
		await _shown(host_is)
		await _drawn(host_is)
		_caught()
		main.net = null
		net.queue_free()
	await _left_behind()
	print("%d passed, %d failed" % [passes, failures])
	load("res://scripts/bg_tasks.gd").finish_all()
	quit(1 if failures else 0)


func _code() -> void:
	var found := {}
	var looked := _scan("res://", found, false) + _scan("res://scripts", found) + _scan("res://assets", found)
	for f: String in found:
		check(THROUGH.has(f) and found[f] <= THROUGH[f][0], "%s can draw through walls (%d): %s" % [f, found[f], THROUGH[f][1] if THROUGH.has(f) else "NOT on the list. Could a demon be seen by it?"])
	check(looked > 1000 and found.has_all(THROUGH.keys()), "%d scripts and shaders read, and everything on the list is still there" % looked)
	check(_lines("\tm.no_depth_test = true\n# no_depth_test\n\tx()  # depth_test_disabled\nrender_mode unshaded, depth_test_disabled;\n") == 2, "(the reader counts code, and not what is only said about it)")


func _scan(dir: String, found: Dictionary, deep := true) -> int:
	var n := 0
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() in ["gd", "gdshader", "gdshaderinc", "tres", "tscn", "material"]:
			n += 1
			var lines := _lines(FileAccess.get_file_as_string(dir.path_join(f)))
			if lines > 0:
				found[dir.path_join(f).trim_prefix("res://")] = lines
	for d in DirAccess.get_directories_at(dir) if deep else PackedStringArray():
		n += _scan(dir.path_join(d), found)
	return n


func _lines(text: String) -> int:
	var re := RegEx.create_from_string(CAN)
	return 0 if re.search(text) == null else Array(text.split("\n")).filter(func(l): return re.search(l.get_slice("#", 0)) != null).size()


# `top` and everything under it that is drawn over what stands before it.
func through(top: Node) -> Array:
	return ([top] + top.find_children("*", "", true, false)).filter(func(g) -> bool:
		if g is Label3D and g.text == "" or g.is_queued_for_deletion():
			return false   # (no name: nothing is drawn)
		return (g is Label3D or g is SpriteBase3D) and g.no_depth_test or g is GeometryInstance3D and _materials(g).any(sees_through)
	).map(func(g): return "%s %s" % [g.name, g.text if g is Label3D else g.get_class()])


func _materials(g: GeometryInstance3D) -> Array:
	var todo := [g.material_override, g.material_overlay]
	for mesh in [g.get("mesh"), g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh != null else null] + range(1, 5).map(func(i): return g.get("draw_pass_%d" % i)):
		for i in mesh.get_surface_count() if mesh != null else 0:
			todo.append_array([mesh.surface_get_material(i), g.get_surface_override_material(i) if g is MeshInstance3D else null])
	var out := []
	while not todo.is_empty():
		var m: Material = todo.pop_back()
		if m != null and not m in out:
			out.append(m)
			todo.append(m.next_pass)
	return out


# No depth test, a turned-round one, a stencil, or pulled nearer than it is. (What is drawn later than the rest is still cut off by a
# wall: render_priority alone does nothing.) A shader that reads the depth works out by itself what stands before it.
func sees_through(m: Material) -> bool:
	if m is BaseMaterial3D:
		return m.no_depth_test or m.depth_test != BaseMaterial3D.DEPTH_TEST_DEFAULT or m.stencil_mode != BaseMaterial3D.STENCIL_MODE_DISABLED
	if not m is ShaderMaterial or m.shader == null:
		return false
	if m.shader == PowerUpLooks._through:
		return true   # (it reads the depth too, but to show just where something stands before it)
	var code := RegEx.create_from_string("//[^\\n]*").sub(m.shader.code, "", true)
	return RegEx.create_from_string("depth_test_disabled|depth_test_inverted|stencil_mode|\\bPOSITION\\s*\\.\\s*z\\s*[-+*/]?=[^=]|\\bDEPTH\\s*=[^=]").search(code) != null and not "hint_depth_texture" in code


# Would it notice? Each way there is, wherever it sits, and then something as it should be.
func _eyes() -> void:
	var flat := func(what: String, v) -> Material:
		var m := StandardMaterial3D.new()
		m.set(what, v)
		return m
	var shader := func(modes: String, more := "") -> Material:
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = "shader_type spatial;\nrender_mode unshaded%s;\n%s\n" % [modes, more]
		return m
	var bad := [flat.call("no_depth_test", true), flat.call("stencil_mode", BaseMaterial3D.STENCIL_MODE_XRAY), shader.call(", depth_test_disabled"), shader.call(", depth_test_inverted"),
			shader.call("", "void vertex() {\n\tPOSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);\n\tPOSITION.z = POSITION.w;\n}")]
	check(bad.all(sees_through), "(the test's own eyes know each way of drawing through walls)", bad.map(sees_through))
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	mi.material_overlay = shader.call(", depth_draw_never", "// depth_test_disabled")
	var saw := [through(mi).size()]
	for where: Array in [[mi, "material_override"], [mi, "material_overlay"], [mi.mesh, "material"], [mi.material_overlay, "next_pass"]]:
		var had = where[0].get(where[1])
		where[0].set(where[1], bad[0])
		saw.append(through(mi).size())
		where[0].set(where[1], had)
	check(saw == [0, 1, 1, 1, 1], "(...wherever it sits, and only then)", saw)
	mi.free()


# A power-up lying about may be seen through walls by its own team. It hangs on nobody, and stays put whoever goes by.
func _pickups() -> void:
	var ups = main.powerups
	ups.show_item(990, "heal", Vector3(4, 0.45, 4))
	var n: Node3D = ups.items[990]
	await frames(3)
	var at := n.global_position
	main.player.global_position = at + Vector3(0.3, 0, 0)
	await frames(5)
	main.player.global_position = Vector3(-10, 0.1, 10)
	await frames(5)
	var now := n.global_position
	check(through(n).size() == 2 and n.get_parent() == main.fx_parent() and not main.player.is_ancestor_of(n) and Vector2(now.x - at.x, now.z - at.z).length() < 0.001, "a power-up lying about: its mark and its name through walls, and neither goes with anybody", through(n))
	ups.hide_item(990, false)
	ups.show_item(991, "sense", Vector3(4, 0.45, 4))
	ups.forget_other_team("demon")
	check(not ups.items.has(991), "...and the other team's are forgotten")
	await frames(3)


# The host starts a round as it does for real, and the hunt is on: everybody in their place.
func _round(host_is: String) -> void:
	wire = Wire.new()
	net = Host.new()
	net.main = main
	net.is_host = true
	net.any_copy = true
	root.add_child(net)
	net.process_mode = Node.PROCESS_MODE_DISABLED
	set_multiplayer(wire, net.get_path())
	main.net = net
	main.mode = "online"
	var sets := Characters.matching_sets("demon")
	for id: int in NAMES:
		net.peers[id] = net._new_record(NAMES[id])
		net.peers[id]["outfits"] = {"angel": Characters.default_outfit("angel"), "demon": sets[(id + (7 if host_is == "demon" else 0)) % sets.size()][1]}
		net.forced_roles[NAMES[id]] = host_is if id == 1 else "demon" if FORMS.has(id) else "angel"
	net.start_round()       # (it waits for the guests' maps...)
	for id in net._client_ids():
		net.peers[id]["loading"] = false
	net.start_round()       # (...pressed again, it doesn't)
	net._set_phase("hunting", 999.0)
	net.clock += 50.0
	for id in net._client_ids():
		net._place(net.peers[id], Vector3(id * 3.0 - 12.0, 0.0, 8.0))
		net.peers[id]["form"] = FORMS.get(id, "")
	for id in [4, 5]:       # (5 is disguised: nobody may be told of it)
		net.peers[id].merge({"aura": "fast_hatred", "aura_until": INF}, true)
	net.minion_spawned(4, net.peers[4]["pos"] + Vector3(0, 0, 2.5), -1)
	for id in net._client_ids():
		net._ensure_host_remote(id)
	main.player.global_position = Vector3(-15, 0.1, 15)
	check(net.phase == "hunting" and net.minions.has(4) and demons().size() == (4 if host_is == "demon" else 3), "--- a round, the host is one of the %ss" % host_is)
	await frames(3)


func demons() -> Array:
	return net.peers.keys().filter(func(id): return net.peers[id]["role"] == "demon" and net.peers[id]["in_round"])


func angels_but(who: int) -> Array:
	return net.peers.keys().filter(func(id): return id != who and net.peers[id]["role"] == "angel").map(func(id): return NAMES[id])


# The names in a roster.
func given(roster: Array) -> Array:
	return NAMES.values().filter(func(n): return roster.any(func(r): return r[1] == n)) + roster.filter(func(r): return r[1] != "" and not r[1] in NAMES.values())


# Everything in there, however deep.
func bits(v) -> Array:
	if v is Dictionary:
		return bits(v.keys()) + bits(v.values())
	if v is Array or v is PackedVector3Array:
		return Array(v).reduce(func(all, e): return all + bits(e), [])
	return [v]


func names_in(v) -> Array:   # (the demons')
	return demons().map(func(id): return NAMES[id]).filter(func(n): return bits(v).any(func(b): return b is String and n in b))


# Is a demon's name in there together with a body's number, a place where a demon is, or what one is disguised as?
func ties(v) -> bool:
	return not names_in(v).is_empty() and bits(v).any(func(b): return (demons().map(func(id): return net.peers[id]) + net.minions.values()).any(func(rec):
		return b is int and b == rec["eid"] or b is Vector3 and b.distance_to(rec["pos"]) < 4.0 or b is String and b != "" and b == rec["form"]))


# What everybody is told: who is who, and then all that is said as demons do what gets passed on.
func _told() -> void:
	for viewer: int in net.peers:
		var is_now: String = net.peers[viewer]["role"]
		var roster: Array = net._roster_for(viewer)
		check(given(roster) == (angels_but(viewer) if is_now == "angel" else []) and roster.size() >= net.peers.size() - 1 and not ties(roster), "%s (%s%s) is told %s" % [NAMES[viewer], is_now, ", the host" if viewer == 1 else "", "only the other angels' names" if is_now == "angel" else "no names, not even the other demons'"], given(roster))
	check(ties([[net.peers[5]["eid"], "Belial", "demon"]]) and ties([{"at": [net.peers[6]["pos"]]}, "Crocell!"]) and ties(["crate", ["Belial"]]) and not ties(["Belial", "demon"]) and not ties([net.peers[5]["eid"], "haha"]), "(a name that came with a body or a place would be noticed)")
	for id in [5, 6]:
		net.clock += 10.0
		wire.sender = id
		net.c_taunt(load("res://scripts/taunts.gd").pick_random("demon", ""))
		net.force_taunt(id)
		net.c_chat("over here", false)
		net.clock += 10.0
		net.c_chat("where are you", true)
		net.c_animate(1)
		net.vote_kick_ask(NAMES[4])
		net.damage_player(id, 1, 2)
		main.demon_hit_fx(net.peers[id]["pos"])
	net.set_vanished(4, 0.0)
	net._send_rosters()
	net._send_scoreboards()
	net._relay_states()
	var tied: Array = wire.sent.filter(func(m): return ties(m[2]))
	check(tied.is_empty() and wire.sent.size() > 100, "%d messages, and none ties a demon's name to a body, a place or a disguise" % wire.sent.size(), tied)
	var named := {}
	for m in wire.sent.filter(func(m): return not names_in(m[2]).is_empty()):
		named[m[1]] = true
	check(named.has("s_chat") and named.has("s_scoreboard") and named.keys().all(func(k): return k in NAMED_IN), "the messages with a demon's name in them: %s" % str(named.keys()))
	# the other demons are told no more of them than the angels are
	for who: Array in [[5, 6, ["s_states", "s_roster", "s_taunt"]], [6, 5, ["s_states", "s_roster", "s_taunt", "s_prop_anim"]]]:   # (this one, as told to that one)
		var eid: int = net.peers[who[0]]["eid"]
		for method: String in who[2]:
			var got := [2, who[1]].map(func(viewer): return wire.sent.filter(func(m): return m[0] == viewer and m[1] == method and eid in bits(m[2])).map(func(m): return m[2][0].filter(func(row): return row[0] == eid) if m[2][0] is Array else m[2]))
			check(not got[0].is_empty() and str(got[0]) == str(got[1]), "%s about a demon who is a %s: another demon gets the very same as an angel" % [method, FORMS[who[0]]])
	var row: Array = net._states_for(6).filter(func(r): return r[0] == net.peers[5]["eid"])[0]
	check(row.size() == 10 and row[3] == "crate" and row[4] == "demon" and row[5] == "", "...a number, a place, what it looks like and its side: no name, and not that it has a power-up", row)
	net.phase = "hiding"
	net.phase_time = 30.0
	var hears := [2, 6].map(func(v): return net._states_for(v).filter(func(r): return r[4] == "demon").size())
	net.phase = "hunting"
	check(hears == [0, demons().size()], "while they hide, the angels hear of no demon at all (and the demons of each other, and the minion)", hears)
	var tab := func(viewer: int) -> Array: return net._scoreboard_for(viewer).map(func(r): return r.slice(0, 5) + r.slice(6))
	check(NAMES.keys().all(func(v): return tab.call(v) == tab.call(2)), "the Tab list is the same for everybody (names and sides, as it is meant to be)")
	await frames(60)   # (till the hits' sparks are gone)


func words(top: Node, seen := true) -> Array:
	return top.find_children("*", "", true, false).filter(func(l): return (l is Label or l is RichTextLabel or l is Button) and not l.is_queued_for_deletion() and (not seen or l.is_visible_in_tree())).map(func(l): return l.text)


# What the host's own screen says: its computer knows it all, so there only what is SHOWN counts.
func _shown(host_is: String) -> void:
	for c in main.chat_box.get_children():   # (chat has the name of whoever wrote it)
		c.free()
	main._chat_lines.clear()
	await frames(4)
	var mine := demons().filter(func(id): return id != 1).map(func(id): return NAMES[id])
	var there := func(all: Array) -> Array: return mine.filter(func(n): return all.any(func(w): return n in w))
	check(there.call(words(main)).is_empty(), "the host's screen, one of the %ss: no demon's name on it" % host_is, there.call(words(main)))
	main.hint_label.text = "Belial"
	check(there.call(words(main)) == ["Belial"], "(one that was there would be found)")
	main._fill_scoreboard()
	var board := words(main._scoreboard_columns["demon"], false)
	check(there.call(board) == mine and not board.any(func(w): return PropLib.label("crate") in w or PropLib.label(FORMS[6]) in w), "the Tab list says who the demons are, and not as what")


# (their bodies are built in the background)
func until_whole(bodies: Array) -> bool:
	var till := Time.get_ticks_msec() + 120000
	var whole := func(v: Node) -> bool: return v != null and v.get("pending") in [null, ""]
	while not bodies.all(whole) and Time.get_ticks_msec() < till:
		await process_frame
	return bodies.all(whole)


# Every demon on the host's screen and on a guest's, who is an angel, a demon, or a demon as a prop.
func _drawn(host_is: String) -> void:
	await _look_at(net, 1, "the host, " + host_is)
	net._clear_remotes()
	var guest := NetGame.new()
	guest.main = main
	root.add_child(guest)
	guest.process_mode = Node.PROCESS_MODE_DISABLED
	main.net = guest
	for how: Array in [[2, "", "a guest, angel"], [6, "", "a guest, demon"], [6, "barrel", "a guest, demon as a prop"]]:
		main.role = net.peers[how[0]]["role"]
		main.player.set_role(main.role)
		if how[1] != "":
			main.player.force_possess(how[1])
		guest._clear_remotes()
		guest.my_eid = net.peers[how[0]]["eid"]
		guest.looks = net._looks()
		guest._apply_roster(net._roster_for(how[0]))
		guest.s_states(net._states_for(how[0]))
		await _look_at(guest, how[0], how[2])
		check(main.player.possessed_type == how[1], "(...and that is what they are)")
	guest._clear_remotes()
	guest.queue_free()
	main.net = net
	for id in net._client_ids():
		net._ensure_host_remote(id)


func _look_at(on: Node, viewer: int, who: String) -> void:
	var them: Array = demons().filter(func(id): return id != viewer).map(func(id): return on.remotes[net.peers[id]["eid"]]) + [on.remotes[net.minions[4]["eid"]]]
	var ready: bool = await until_whole(them.map(func(r): return r._visual))
	for r in them:
		r.set_aura("fast_hatred" if r.form == "" else "")
		r.set_flying(true)
	await frames(3)
	var bad: Array = them.reduce(func(all, r): return all + through(r), []) + them.filter(func(r): return r.player_name + r._nameplate.text != "").map(func(r): return "a name over " + r.name)
	check(bad.is_empty() and ready and them.all(func(r): return r.visible and r._visual.visible), "%s: %d demons and a minion, %d pieces with aura and flames, nothing of it through walls" % [who, them.size() - 1,
			them.reduce(func(n, r): return n + r.find_children("*", "GeometryInstance3D", true, false).size(), 0)], bad)
	var over := through(main)
	var fellows := angels_but(viewer) if net.peers[viewer]["role"] == "angel" else []
	check(over.size() == fellows.size() and over.all(func(t): return fellows.any(func(n): return n in t)), "...nor of anything else in the whole game, but for an angel the other angels' names", over)
	# a disguise is the prop, with nothing on it that a real one hasn't
	var crate: Node3D = on.remotes[net.peers[5]["eid"]]
	var real: Node3D = PropLib.make_visual("crate")
	var made := [crate._visual, real].map(func(v): return v.find_children("*", "VisualInstance3D", true, false).map(func(n): return n.get_class()))
	check(made[0] == made[1] and crate._aura.get_child_count() == 0, "...Belial as a crate is made of what a real one is, with no aura", made)
	real.free()
	crate.set_name_for_teammate("Belial")
	check(through(crate).size() == 1, "(a name given to one of them would be found)")
	crate.set_name_for_teammate("")
	for r in them:
		r.set_flying(false)


func _caught() -> void:
	wire.sent.clear()
	net.clock += 20.0
	net.damage_player(5, 100000, 2)
	var told: Array = wire.sent.filter(func(m): return m[0] == 5)
	var order: Array = told.map(func(m): return m[1])
	check(net.peers[5]["role"] == "angel" and order.has("s_roster") and order.find("s_roster") < order.find("s_you_were_caught"), "Belial is caught: who is who comes before the word of it")
	var names := given(told[order.find("s_roster")][2][0])
	check(names == angels_but(5), "...the angels' names, and none of the demons still hiding", names)
	net.set_vanished(6, 5.0)
	var of_demons := func(v: int) -> Array: return net._states_for(v).filter(func(r): return r[4] == "demon")
	check(str(of_demons.call(5)) == str(of_demons.call(2)) and not net.peers[6]["eid"] in bits(of_demons.call(5)), "...and of where they are no more than any angel: nothing of one who is invisible")
	net.peers[6]["vanish_until"] = 0.0
	for id in demons().filter(func(id): return id != 4):   # ...till one is left
		net.damage_player(id, 100000, 2)
	check(demons() == [4] and not wire.sent.any(func(m): return ties(m[2])), "all but one caught, and still no name with a place")
	var news := {}
	for m in wire.sent.filter(func(m): return m[1] != "s_scoreboard" and not names_in(m[2]).is_empty()):
		news[m[2][0]] = true
	check(news.keys() == ["Abaddon is the LAST demon standing!"], "the one piece of news that names a demon still hiding", news.keys())
	# In the lobby names are for everybody. Nothing may say who was a demon or will be one: whatever side the host has down for them, the words are the same.
	net._back_to_lobby()
	var said := func(roles: Array) -> String:
		for id: int in NAMES:
			net.peers[id]["role"] = roles[id % roles.size()]
		wire.sent.clear()
		net._broadcast_lobby()
		net._next_said = []
		net._say_next_round(1)
		return str(wire.sent.filter(func(m): return m[1] != "s_prebuild"))   # (everybody's looks for both sides, shuffled)
	var one: String = said.call(["angel", "demon"])
	check(one == said.call(["demon", "demon", "angel"]) and NAMES[4] in one and not "demon" in one, "in the lobby: everybody's names, and the same words whoever is down as a demon")
	check(net._scoreboard_for(2).all(func(r): return r[1] == "" and r[3] == []) and net.remotes.is_empty(), "...no side and no skills in the Tab list, and nobody's body left over")


# What a demon's skills, or a hit on one, show at the very place where they are.
func _left_behind() -> void:
	main.mode = "practice"
	main.start_practice()
	await frames(5)
	var at := Vector3(5, 0, 5)
	main.fx("powerup", [900, "heal", at])
	var fx := {
		"hit_blast": [at], "teleport": [at, at + Vector3(4, 0, 0)], "fire_burst": [at], "puddle": [at, 0.95, 6.0, 0], "powder": [at, 2.0, 5.0], "powder_flash": [at],
		"fear": [at], "minion_pop": [at], "struck": [at], "neutralized": [at, 1.0, 0.0], "sparkle": [at, at + Vector3(3, 0, 0)], "powerup_gone": [900, true],
		"fire": [901, at + Vector3.UP, Vector3(0, 3, 0), at + Vector3(2, 0, 0), 0.3], "shimmer": [],
	}
	for kind: String in fx:
		var had := main.find_children("*", "GeometryInstance3D", true, false)
		if kind == "shimmer":   # (what an angel in the Stained-glass Saint's set sees of an invisible demon)
			load("res://scripts/set_bonuses.gd").show_shimmer(main.fx_parent(), PackedVector3Array([at]))
		else:
			main.fx(kind, fx[kind])
		var drew := {}
		var bad := {}
		for i in 40:
			await physics_frame
			for g in main.find_children("*", "GeometryInstance3D", true, false).filter(func(g): return not g in had and not drew.has(g)):
				drew[g] = true
				for t in through(g):
					bad[t] = true
		check(bad.is_empty() and not drew.is_empty(), "%s: %d pieces at that place, none through walls" % [kind, drew.size()], bad.keys())
	for side: String in ["angel", "demon"]:
		main.role = side
		main.start_practice()
		await frames(60)
		var bots: Array = main.demon_targets()
		check(through(main).is_empty() and (bots.size() > 1 or side == "demon"), "practice, %s: %d demons about, nothing of them or of anything else through walls" % [side, bots.size()], through(main))
