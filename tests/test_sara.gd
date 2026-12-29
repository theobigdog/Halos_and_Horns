# The Sara set (scripts/sara/): the owner gate, the ids every game accepts, both forms building on the shared rig,
# what the Wardrobe lists for owner and non-owner, and what she costs in triangles next to everyone else.
#   godot --headless -s res://tests/test_sara.gd
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Bodies = preload("res://scripts/bodies.gd")
const SaraSet = preload("res://scripts/sara/sara_set.gd")
const Pieces = preload("res://scripts/wardrobe_pieces.gd")
const SaraBody = preload("res://scripts/sara/sara_body.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func tris(n: Node) -> int:
	var t := 0
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		t += (n as MeshInstance3D).mesh.get_faces().size() / 3
	elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null and (n as MultiMeshInstance3D).multimesh.mesh != null:
		t += (n as MultiMeshInstance3D).multimesh.mesh.get_faces().size() / 3 * (n as MultiMeshInstance3D).multimesh.instance_count
	for c in n.get_children():
		t += tris(c)
	return t


# Every label and tooltip under a Control, for "does anything on screen name it?"
func texts(n: Node) -> Array:
	var out := []
	if n is Label:
		out.append((n as Label).text)
	if n is Button:
		out.append((n as Button).text)
	if n is Control:
		out.append((n as Control).tooltip_text)
	if n is TabContainer:
		for i in (n as TabContainer).get_tab_count():
			out.append((n as TabContainer).get_tab_title(i))
	for c in n.get_children():
		out += texts(c)
	return out


func _run() -> void:
	# ---- the gate ----
	SaraSet.force_owned = null
	var mine := ("halos-and-horns:sara:" + OS.get_unique_id()).sha256_text() in SaraSet.OWNERS
	check(SaraSet.owned() == mine, "the gate is the machine check (this machine %s the owner)" % ("is" if mine else "is not"))
	check(SaraSet.OWNERS.size() == 2 and SaraSet.OWNERS.all(func(h): return str(h).length() == 64 and str(h).is_valid_hex_number()),
		"one owner (one PC, before and after a Windows upgrade), kept only as sha256 hashes")
	var ids := {"head": SaraSet.NAME, "upper": SaraSet.NAME, "lower": SaraSet.NAME, "crown": SaraSet.CROWN, "skin": SaraSet.SKIN}

	# ---- not the owner: nothing listed, nothing named, but every id accepted ----
	SaraSet.force_owned = false
	var leaked := []
	for role in ["angel", "demon"]:
		for slot in ["crown", "head", "upper", "lower", "skin", "trail"]:
			for o in Characters.options(slot, role):
				if SaraSet.accepts(slot, o[0], role) or str(o[1]).contains("Sara") or _named(str(o[1])):
					leaked.append("%s/%s" % [role, slot])
		for m in Characters.matching_sets(role):
			if SaraSet.worn(m[1]) or str(m[0]).contains("Sara") or _named(str(m[0])):
				leaked.append(role + " matching set")
	check(leaked.is_empty(), "not the owner: no Sara option, label or matching set in any slot of either team %s" % str(leaked))
	var kept := true
	for role in ["angel", "demon"]:
		var o := SaraSet.outfit(role)
		var c := Characters.clean_outfit(o, role)
		kept = kept and c == o
	check(kept, "...yet clean_outfit keeps every Sara id from anyone (so the owner is drawn in everyone's game)")
	var cross := Characters.clean_outfit({"trail": "sara_hearts", "head": "Sara"}, "angel")
	check(cross["trail"] == "holy_light" and cross["head"] == "Sara", "...the demon's trail isn't an angel's (each team keeps its own)")
	var own := Characters.own_outfit(SaraSet.outfit("demon"), "demon")
	check(not SaraSet.worn(own) and own == Characters.default_outfit("demon"), "...and a non-owner's own settings can't wear it (own_outfit gives the default back)")
	check(Characters.body_kind(Characters.own_outfit({"head": "TallRogueHooded", "upper": "SaraAngel", "lower": "TallMage"}, "angel")["upper"]) == "woman", "a non-owner's mixed look swaps her upper for one that fits")
	var w = load("res://scripts/wardrobe.gd").new()
	get_root().add_child(w)
	w.team = "angel"
	w.open({"angel": Characters.default_outfit("angel"), "demon": Characters.default_outfit("demon")}, [])
	var counts_off := {}
	var named := false
	for t in [0, 1, 2, 3, 4, 6, 7]:   # (6: Sets, 7: Saved looks, Dec 21)
		w._tabs.current_tab = t
		w._fill_tab()
		var slot: String = w.TABS[t][0]
		counts_off[slot] = w._grids[slot].get_child_count()
		named = named or texts(w).any(func(s): return str(s).contains("Sara"))
	check(not named, "...and the Wardrobe shows no word of it on any tab")

	# ---- the owner ----
	SaraSet.force_owned = true
	var listed := true
	for role in ["angel", "demon"]:
		for slot in ["crown", "head", "upper", "lower", "skin", "trail"]:
			var want: String = ids.get(slot, SaraSet.TRAILS[role])
			listed = listed and Characters.options(slot, role).any(func(o): return o[0] == want)
		listed = listed and Characters.matching_sets(role).any(func(m): return m[1] == SaraSet.outfit(role))
	check(listed, "the owner: her option in every slot and a matching set, both teams")
	check(Characters.own_outfit(SaraSet.outfit("angel"), "angel") == SaraSet.outfit("angel"), "...and can wear it")
	var more := true
	for t in [1, 2, 3, 4, 6]:   # (her built-in sets are on the Sets tab since Dec 21, not Saved looks)
		w._tabs.current_tab = t
		w._fill_tab()
		var slot: String = w.TABS[t][0]
		# (her tall look and the classic one in the body slots and the sets; one skin)
		var extra := 2 if slot != "skin" and SaraSet.has_tall("angel") else 1
		more = more and w._grids[slot].get_child_count() == counts_off[slot] + extra
	check(more, "...her cards on each Wardrobe tab (head, upper, lower, skin, sets: tall and classic)")
	w.queue_free()

	# ---- both forms build on the shared rig ----
	var stock := {}
	for role in ["angel", "demon"]:
		for m in Characters.matching_sets(role):
			if SaraSet.worn(m[1]):
				continue
			var b := Characters.build(role, m[1], 1.7)
			stock[m[0]] = tris(b)
			b.free()
	var biggest := 0
	for k in stock:
		biggest = maxi(biggest, stock[k])
	for role in ["angel", "demon"]:
		var body: Node3D = Bodies.make(role, SaraSet.outfit(role))
		get_root().add_child(body)
		var sk: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
		var anim: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0]
		var parts := []
		for n in ["Sara_Head", "Sara_Ponytail", "Sara_Ribbon", "Sara_Torso", "Sara_ArmLeft", "Sara_ArmRight", "Sara_LegLeft", "Sara_LegRight"]:
			var mi := sk.get_node_or_null(n) as MeshInstance3D
			if mi != null and mi.mesh != null and mi.skin != null:
				parts.append(n)
		check(parts.size() == 8 and sk.get_bone_count() == 41, "%s: all eight of her pieces, skinned to the same 41-bone rig" % role)
		check(["Idle", "Walking_A", "Running_A", "Jump_Idle"].all(func(a): return anim.has_animation(a)) and body.get("wings") != null and body.wings.get_child_count() == 2,
			"%s: the same animations as everyone, wings for the rig to flap" % role)
		var bad := 0
		for n in parts:
			var mi: MeshInstance3D = sk.get_node(n)
			var a := mi.mesh.surface_get_arrays(0)
			var wts: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var bns: PackedInt32Array = a[Mesh.ARRAY_BONES]
			for i in wts.size() / 4:
				var s := wts[i * 4] + wts[i * 4 + 1] + wts[i * 4 + 2] + wts[i * 4 + 3]
				if absf(s - 1.0) > 0.01:
					bad += 1
			for bi in bns:
				if bi < 0 or bi >= mi.skin.get_bind_count():
					bad += 1
			for nrm: Vector3 in a[Mesh.ARRAY_NORMAL]:
				if not nrm.is_finite() or absf(nrm.length() - 1.0) > 0.01:
					bad += 1
		check(bad == 0, "%s: every vertex weighted to real bones, weights summing to 1, normals sound (%d bad)" % [role, bad])
		var size_ok := absf(body.scale.x - Bodies.scale_for(role)) < 0.001
		check(size_ok, "%s: drawn at the team's size (%.2f)" % [role, body.scale.x])
		var t := tris(body)
		print("  %s: %d triangles (stock characters %s)" % [role, t, str(stock)])
		check(t < maxi(30000, int(biggest * 1.25)), "%s: %d triangles, in line with the others (biggest stock %d)" % [role, t, biggest])
		body.queue_free()
	await process_frame

	# ---- her pieces mix with anyone's, and nothing missing breaks a build ----
	var mixed := true
	for o in [{"head": "Sara", "upper": "Knight", "lower": "Mage"}, {"head": "Rogue", "upper": "Sara", "lower": "Sara", "crown": "sara_crown"},
			{"head": "Sara", "upper": "Skeleton_Rogue", "lower": "Sara", "skin": "hellred"}]:
		for role in ["angel", "demon"]:
			var full := Characters.default_outfit(role)
			full.merge(o, true)
			var b := Characters.build(role, full, 1.7)
			mixed = mixed and b.find_children("*", "Skeleton3D", true, false).size() == 1 and tris(b) > 3000
			b.free()
	check(mixed, "her head, body and legs mix with the stock characters' on both teams")
	SaraSet.base_only = true
	var bare := Characters.build("angel", SaraSet.outfit("angel"), 1.7)
	check(bare.find_children("Halo", "MeshInstance3D", true, false).size() == 1 and bare.wings.get_child_count() == 2,
		"without the team pieces (or before they exist) she gets the stock halo and wings")
	bare.free()
	SaraSet.base_only = false

	# ---- placed, not eyeballed ----
	var head_tm := SaraBody.surface(["head"])
	var tied := []
	for sd in ([-1, 1] if SaraBody.PIGTAILS else [0]):
		var tie: Array = SaraBody.tie(sd)
		var hit := head_tm.intersect_ray(tie[0] + (tie[1] as Vector3) * 1.0, -(tie[1] as Vector3))
		tied.append(not hit.is_empty() and (hit["position"] as Vector3).distance_to(tie[0]) < 0.05 and (sd == 0 or (tie[0] as Vector3).x * sd > 0.15))
	check(not tied.has(false), "her %s tied on her head's own surface %s" % ["pigtails are" if SaraBody.PIGTAILS else "ponytail is", str(tied)])
	var colours := []
	for c in [Characters.trail_color("angel", SaraSet.outfit("angel")), Characters.trail_color("demon", SaraSet.outfit("demon"))]:
		colours.append(c.to_html(false))
	check(colours[0] != colours[1] and colours[1] == Color(SaraSet.TRAIL_COLOURS["sara_hearts"]).to_html(false), "her trails have their own colours %s" % str(colours))

	_skin_on_others()

	SaraSet.force_owned = null
	Characters.release()
	print("\n%s (%d failures)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)


# A Skin card's color is the color the body turns, on any head: the set's own too (until Dec 28 no other head knew it, and showed its
# own color instead). There is a plain card of the very same color ("pale"): in either, a body has to be the same all over. Only the
# heads that show a color lighter than the others (wardrobe_pieces.gd SKIN_LIGHT) get this one deeper, so that it is the card's there too.
func _skin_on_others() -> void:
	SaraSet.force_owned = true
	var looks := {"angel": ["BasicManAngel", "Alchemist"], "demon": ["BasicManDemon", "BasicBruiserDemon", "Jess", "TallSkeletonMinion"]}
	for role: String in looks:
		check(Characters.skin_hex_of("pale") == SaraSet.skin_hex(role), "%s: the plain card is that color" % role)
		for head: String in looks[role]:
			var o := Characters.classic_outfit(role)
			for slot in ["head", "upper", "lower"]:
				o[slot] = head
			o = Characters.clean_outfit(o, role)   # (a head of the basic bodies: on one of those)
			var got := {}
			for skin: String in ["natural", "pale", SaraSet.SKIN]:
				o["skin"] = skin
				var b := Characters.build(role, o, 1.7)
				got[skin] = _colors(b)
				b.free()
			if Pieces.skin_slot(head) == "skinlight":
				var sum := func(v) -> float: return v.r + v.g + v.b if v is Color else v.x + v.y + v.z
				var skin_of := func(x: String) -> Array: return got[x].keys().filter(func(k): return got[x][k] != got["natural"].get(k))
				var on: Array = skin_of.call("pale")
				check(not on.is_empty() and skin_of.call(SaraSet.SKIN) == on and on.all(func(k): return sum.call(got[SaraSet.SKIN][k]) < sum.call(got["pale"][k])),
						"%s in the set's skin color: on all the %d surfaces that show the skin, and deeper than the plain card's there" % [head, on.size()])
				continue
			var apart := func(x: String, y: String) -> int: return got[x].keys().filter(func(k): return got[x][k] != got[y].get(k)).size()
			check(apart.call("natural", "pale") > 0 and got["pale"].size() == got[SaraSet.SKIN].size() and apart.call("pale", SaraSet.SKIN) == 0,
					"%s in the set's skin color: as in the plain card of that color (%d of its %d colors aren't; its own skin differs in %d)" % [head,
					apart.call("pale", SaraSet.SKIN), got["pale"].size(), apart.call("natural", "pale")])


# Every color a body's materials hold: {surface and name: color}. (By number, not by name: some are named as they are made.)
func _colors(body: Node3D) -> Dictionary:
	var out := {}
	var n := 0
	for g: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		n += 1
		for i in g.mesh.get_surface_count() if g.mesh != null else 0:
			var m := g.get_active_material(i) as ShaderMaterial
			if m == null or m.shader == null:
				continue
			for u in m.shader.get_shader_uniform_list():
				var v = m.get_shader_parameter(u["name"])
				if v is Color or v is Vector3:
					out["%s %d %s" % [n, i, u["name"]]] = v
	return out


# The set's Wardrobe names (Dec 17: "Purple Pixie" / "Violet Vixen") are as private as its old one.
func _named(label: String) -> bool:
	for l in SaraSet.LABELS.values():
		if label.contains(str(l)):
			return true
	return false
