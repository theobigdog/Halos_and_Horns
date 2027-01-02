# Full-set auras (set_auras.gd; Ted, Dec 16) and the Infernal Dragon's own flame:
#   godot --headless -s res://tests/test_auras.gd
# A full set (head, upper, lower, its own crown and its own blessing/flame) qualifies whatever its skin; swap any one of
# those and it doesn't. A qualifying body built for the game carries its aura; the aura never shows on a disguised or
# invisible player, or on a hidden body; it shows in the Wardrobe's preview and nowhere else without a player.
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const SetAuras = preload("res://scripts/set_auras.gd")
const Effects = preload("res://scripts/effects.gd")
const SetBonuses = preload("res://scripts/set_bonuses.gd")
const SaraSet = preload("res://scripts/sara/sara_set.gd")
const Minion = preload("res://scripts/minion.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func set_of(t: String, role: String) -> Dictionary:
	for e in Characters.matching_sets(role):
		if Characters.body_piece(str(e[1]["head"])) == t:
			return (e[1] as Dictionary).duplicate()
	return {}


# A stand-in player: the fields the aura reads, in the "snow_walker" group.
func walker() -> Node3D:
	var s := GDScript.new()
	s.source_code = "extends Node3D\nvar possessed_type := \"\"\nvar form := \"\"\nvar vanish_time := 0.0\nvar _vanished := false\n"
	s.reload()
	var w: Node3D = s.new()
	w.add_to_group("snow_walker")
	return w


# The shader's aura_was / aura_ground, read off what the script hands it (so the checks below see what the GPU gets).
func _was(hist: PackedVector4Array, frac: float, ago: float) -> Vector4:
	if ago <= frac:
		return hist[0].lerp(hist[1], clampf(ago / frac, 0.0, 1.0))
	var f := 1.0 + (ago - frac) / 0.1
	if f >= 63.0:
		return hist[63]
	var i := int(f)
	return hist[i].lerp(hist[i + 1], f - i)


func _ground(g: PackedVector4Array, frac: float, ago: float) -> float:
	var f := maxf(ago, 0.0) / frac if ago <= frac else 1.0 + (ago - frac) / 0.1
	f = minf(f, 62.999)
	var i := int(f)
	return lerpf(g[i / 4][i % 4], g[(i + 1) / 4][(i + 1) % 4], f - i)


# Ted, Dec 17 (v0.15.1): "a standard look for when the player is stationary, and then leave trails of their stuff
# wherever they go, and none of their particle effects should stay fixed right around them"; the oil slicks "stay
# floating in the air when the demon is in the air".
func _trails_and_ground() -> void:
	var w = walker()
	root.add_child(w)
	var rs := GDScript.new()
	rs.source_code = "extends Node3D\nvar _air := 0.0\nvar flying := false\n"   # (character_rig.gd's: seconds off the ground)
	rs.reload()
	var rig: Node3D = rs.new()
	w.add_child(rig)
	SetAuras.dress(rig, set_of("PrismaticFiend", "demon"), "demon")
	await process_frame
	var au = rig.get_node("SetAura")
	var mat := (au.get_node("Sprites") as MultiMeshInstance3D).material_override as ShaderMaterial
	# run 3 s along +x on the ground, then jump: 0.5 s in the air, rising
	for i in 180:
		w.position += Vector3(0.1, 0.0, 0.0)
		au.step(1.0 / 60.0)
	var born: Vector3 = w.global_position   # (a sprite born now, at the body's feet)
	rig._air = 0.3
	for i in 30:
		w.position += Vector3(0.1, 0.08, 0.0)
		au.step(1.0 / 60.0)
	var hist: PackedVector4Array = mat.get_shader_parameter("hist")
	var g: PackedVector4Array = mat.get_shader_parameter("hist_g")
	var frac := float(mat.get_shader_parameter("hist_frac"))
	check(g.size() == SetAuras.HIST_N / 4, "the shader gets whether the body stood on the ground at each remembered place")
	check(_ground(g, frac, 0.0) == 0.0 and _ground(g, frac, 0.3) == 0.0 and _ground(g, frac, 1.0) == 1.0 and _ground(g, frac, 2.5) == 1.0,
			"in the air now and 0.3 s back, on the ground 1 and 2.5 s back (from the rig's own _air)")
	# a sprite with a life born 0.5 s ago is drawn where the body was then (world space), not round the body
	var was := _was(hist, frac, 0.5)
	check(Vector3(was.x, was.y, was.z).distance_to(born) < 0.15 and Vector3(was.x, was.y, was.z).distance_to(w.global_position as Vector3) > 2.5,
			"running, a sprite born 0.5 s ago stays where the body was then (%.2f m behind), left behind in world space" % Vector3(was.x, was.y, was.z).distance_to(w.global_position))
	# (Dec 23) up off the ground: known only 0.15 s later, and nothing born in between counts as born on the ground
	rig._air = 0.0
	for i in 60:
		w.position += Vector3(0.1, 0.0, 0.0)
		au.step(1.0 / 60.0)
	for i in 10:
		rig._air += 1.0 / 60.0
		w.position += Vector3(0.1, 0.09, 0.0)
		au.step(1.0 / 60.0)
	var g2: PackedVector4Array = mat.get_shader_parameter("hist_g")
	var frac2 := float(mat.get_shader_parameter("hist_frac"))
	check(_ground(g2, frac2, 0.02) == 0.0 and _ground(g2, frac2, 0.05) == 0.0 and _ground(g2, frac2, 0.3) == 1.0,
			"a jump counts from where it left the ground, not from when that is known")
	# somebody else flying level: their rig says "on the ground" (it goes neither up nor down), their wings don't
	rig._air = 0.0
	rig.flying = true
	for i in 60:
		w.position += Vector3(0.1, 0.0, 0.0)
		au.step(1.0 / 60.0)
	g2 = mat.get_shader_parameter("hist_g")
	frac2 = float(mat.get_shader_parameter("hist_frac"))
	check(_ground(g2, frac2, 0.0) == 0.0 and _ground(g2, frac2, 0.8) == 0.0,
			"flying level is in the air, whatever the rig makes of it: no ground marks in the sky")
	rig.flying = false
	for i in 6:
		au.step(1.0 / 60.0)
	check(not au.on_ground(), "...and still a moment after the wings stop")
	for i in 6:
		au.step(1.0 / 60.0)
	check(au.on_ground(), "...until it has stood on the ground for a little while")
	# ground marks: the shader drops any sprite marked ground = 1 born where the body was in the air
	var code: String = SetAuras.SHADER
	check(code.contains("fade *= mix(1.0, aura_ground(max(gago, 0.0)), ground);"),
			"a ground mark born where the body was in the air never shows (fade x aura_ground: 0 here)")
	var fiend: String = SetAuras.material("PrismaticFiend").shader.code
	check(fiend.contains("patch = (0.36") and fiend.contains("ground = 1.0;"), "the Prismatic Fiend's oil slicks are ground marks laid flat")
	var siren: String = SetAuras.material("Siren").shader.code
	check(siren.count("aura_was(age * P).y - hist[0].y;") == 2 and siren.contains("a *= si_open("), "the Siren's rings on the ground pass behind her gown, not over it")
	var ground_auras := ["PrismaticFiend", "PegasusKnight", "ElementalWater", "Alchemist", "PrismaticSeraph", "InfernalDragon",
			"TheoDemon", "RainbowKeeper", "VeiledWarden", "LanternGuide", "SquirrelAngel", "BogBrute", "VenomDemon", "MagmaGolem",
			"MoonPriestess", "RoadCaptain", "DiscoAngel", "SnowAngel", "SaraDemon", "TheoAngel", "CadetAngel", "CadetDemon"]
	var no_ground := ground_auras.filter(func(a): return not SetAuras.material(a).shader.code.contains("ground = 1.0;"))
	check(no_ground.is_empty(), "every aura with marks on the ground (slicks, prints, puddles, rings, splats) gates them %s" % str(no_ground))
	check(SetAuras.material("SugarwingSeraph").shader.code.contains("aura_ground(tt)") and SetAuras.material("PegasusKnight").shader.code.contains("aura_ground(tl)"),
			"sprinkles and pixie dust shaken off in the air never lie on nothing")
	# nothing pinned while moving: parts with no life of their own are shed (trail = 0); only by hand (-1) stays
	check(code.contains("} else if (trail == 0.0) {") and code.contains("aura_off = (was.xyz - hist[0].xyz) * mv;"),
			"a part with no life of its own (orbits, rings) is shed along the path while moving")
	var pinned := []
	for a in SetAuras.AURAS:
		var c: String = SetAuras.material(a).shader.code
		if c.contains("trail = -1.0;") and not a in ["DoomHerald", "StormSeraph"]:
			pinned.append(a)
		if c.contains("ago = 0.0;") or c.contains("ago = age * 0.08"):
			pinned.append(a)
	check(pinned.is_empty(), "nothing else stays round a moving body %s" % str(pinned))
	check(SetAuras.material("DoomHerald").shader.code.contains("trail = -1.0;                  // (his ring"),
			"the Doom Herald's ring of blades still goes round him as he runs (Ted: already good as-is)")
	w.free()


# The owner-only pair (Dec 23), on the sets themselves: drawn in every game, listed in none but the owner's, never a
# giveaway, a decoy just like any other set's, and nothing about it sent.
func _owner_only_pair() -> void:
	for role in ["angel", "demon"]:
		var id: String = SaraSet.TALL_BODY[role]
		var o: Dictionary = SaraSet.tall_outfit(role)
		SaraSet.force_owned = false
		var sent := Characters.clean_outfit(o, role)
		check(sent == o and SetAuras.aura_of(sent, role) == id, "%s: every game draws its aura, from the outfit it is sent anyway" % id)
		check(not SetAuras.qualifying(role).any(func(e): return e[0] == id), "...and only its owner's lists the set")
		check(SetBonuses.set_of(o, role) == "", "...with no team bonus, so no name in the Tab list")
		check(SetAuras.aura_of(SaraSet.outfit(role), role) == "", "...the classic look is another set: none")
		var w = walker()
		root.add_child(w)
		var body := Characters.build(role, o, 1.7)
		w.add_child(body)
		await process_frame
		var au = body.get_node_or_null("SetAura")
		check(au != null and au.aura == id, "%s: the body the game builds wears it" % id)
		if au == null:
			w.free()
			continue
		var sprites := au.get_node("Sprites") as MultiMeshInstance3D
		var shown := func() -> bool:
			au.step(0.016)
			return sprites.visible
		check(shown.call(), "...and shows it in body form")
		var giveaways := []
		for f in [["possessed_type", "crate", ""], ["form", "barrel", ""], ["vanish_time", 4.0, 0.0], ["_vanished", true, false]]:
			w.set(f[0], f[1])
			if shown.call():
				giveaways.append(f[0])
			w.set(f[0], f[2])
			if not shown.call():
				giveaways.append("not back after " + str(f[0]))
		body.visible = false
		if shown.call():
			giveaways.append("a hidden body")
		check(giveaways.is_empty(), "...never disguised (ours or a remote one), invisible, vanished or hidden, and back at once after %s" % str(giveaways))
		w.free()
		var was := Effects.quality
		var parts: Array = SetAuras.spec_of(id)["parts"]
		var counts := []
		for q in [2, 0]:
			Effects.quality = q
			var lone := Node3D.new()
			SetAuras.dress(lone, o, role)
			root.add_child(lone)
			await process_frame
			counts.append((lone.get_node("SetAura/Sprites") as MultiMeshInstance3D).multimesh.instance_count)
			lone.free()
		Effects.quality = was
		check(counts[0] == parts.reduce(func(a, b): return a + b) and counts[1] < counts[0] * 0.6 and counts[1] > counts[0] * 0.5,
				"...Low graphics draws about half of it (%s sprites)" % str(counts))
	# a decoy wears what its owner wears: this set's aura shows on one exactly when another set's does
	var seen := {}
	for t in ["SaraDemon", "FrostDemon"]:
		SaraSet.force_owned = true
		var o: Dictionary = set_of(t, "demon")
		var got := []
		for form in ["", "crate"]:
			var m = Minion.new()
			m.outfit = o
			m.form = form
			root.add_child(m)
			await process_frame
			var aus: Array = m.find_children("SetAura", "", true, false)
			got.append(aus.size())
			for a in aus:
				a.step(0.016)
				got.append(a.get_node("Sprites").visible)
			m.free()
		seen[t] = got
	check(seen["SaraDemon"] == seen["FrostDemon"] and seen["SaraDemon"] == [1, true, 0],
			"a decoy of it behaves as every other set's: the aura on a body, none on a prop %s" % str(seen))
	var talks := ["res://scripts/set_auras.gd", "res://scripts/auras/fairy_ring.gd", "res://scripts/auras/smoldering.gd"].filter(
			func(f): return FileAccess.get_file_as_string(f).contains("rpc") or FileAccess.get_file_as_string(f).contains("multiplayer"))
	check(talks.is_empty(), "nothing in an aura's code sends anything %s" % str(talks))


func _run() -> void:
	SaraSet.force_owned = true   # (that set is listed only in its owner's game)
	# ---- who qualifies ----
	var angels: Array = SetAuras.qualifying("angel").map(func(e): return e[0])
	var demons: Array = SetAuras.qualifying("demon").map(func(e): return e[0])
	print("angels with a full set: ", ", ".join(SetAuras.qualifying("angel").map(func(e): return e[1])))
	print("demons with a full set: ", ", ".join(SetAuras.qualifying("demon").map(func(e): return e[1])))
	for t in ["StormSeraph", "GlassSaint", "RisingPhoenix", "PegasusKnight", "PrismaticSeraph", "LanternGuide", "Alchemist",
			"SquirrelAngel", "DoomHerald", "VeiledWarden", "Harpist", "MoonPriestess", "NightGuardian", "RoadCaptain", "DiscoAngel",
			"SnowAngel", "TheoAngel", "CadetAngel"]:
		check(t in angels, "%s's matching set is a full set" % t)
	for t in ["MagmaGolem", "DeepLure", "PrismaticFiend", "FoxfireSwindler", "ElementalWater", "BogBrute", "SkunkDemon",
			"FrostDemon", "VenomDemon", "LanternGhost", "InfernalDragon", "CadetDemon"]:
		check(t in demons, "%s's matching set is a full set" % t)
	check(not "Krampus" in demons and not "TallKnightAmari" in angels, "a set with no blessing/flame of its own is never a full set")
	# ---- the Infernal Dragon's flame ----
	check(Characters.TRAILS["demon"].any(func(e): return e[0] == "dragonfire"), "Dragonfire is in the demons' flames")
	check(Characters.own_trail("InfernalDragon", "demon") == "dragonfire", "the Infernal Dragon's set brings Dragonfire")
	check(Effects.FLAME_LOOKS.get("dragonfire", "") == "dragon_fire" and Effects.NEW_FLAME_LOOK.get("dragon_fire", -1) == 12,
			"Dragonfire has a look of its own (FLY_FIRE_SHADER LOOK 12)")
	check(Effects._kind_of_tint(Characters.trail_color("demon", {"trail": "dragonfire"})) == "dragonfire",
			"its colour finds its look (the players' code only tints flames)")
	# ---- full set: yes; one piece swapped: no; skin: ignored ----
	for t in SetAuras.AURAS:
		var role := "demon" if t in demons else "angel"
		var o := set_of(t, role)
		check(SetAuras.aura_of(o, role) == t, "%s's matching set shows its aura" % t)
		for sk in ["pale", "rainbow", "coal", "natural"]:
			var o2 := o.duplicate()
			o2["skin"] = sk
			check(SetAuras.aura_of(o2, role) == t, "%s's set in skin %s still shows it (skin ignored)" % [t, sk])
		var swaps := {"crown": "horns", "trail": "fire", "upper": "Krampus", "lower": "Krampus", "head": "Krampus"}
		for slot in swaps:
			var o3 := o.duplicate()
			o3[slot] = swaps[slot]
			check(SetAuras.aura_of(o3, role) == "", "%s's set with another %s shows none" % [t, slot])
	# (Ted, Dec 16: "every set that has a complete set will receive this aura")
	var no_aura := []
	for role in ["angel", "demon"]:
		for e in SetAuras.qualifying(role):
			if SetAuras.aura_of(set_of(e[0], role), role) != e[0]:
				no_aura.append(e[1])
	check(no_aura.is_empty(), "every full set has an aura of its own %s" % str(no_aura))
	var bad_files := []
	for a in SetAuras.AURAS:
		var sp: Dictionary = SetAuras.spec_of(a)
		if (sp["parts"] as Array).is_empty() or (sp["parts"] as Array).size() > 8 or str(sp.get("label", "")) == "" \
				or (sp.has("file") and not "LOOK == 100" in SetAuras.material(a).shader.code):
			bad_files.append(a)
	check(bad_files.is_empty(), "every aura has its parts (1 to 8), a name and its shader %s" % str(bad_files))
	var vesper := set_of("DeepLure", "demon")
	vesper["crown"] = "horns"
	check(SetAuras.full_set(vesper, "demon") == "", "Vesper's set without the Angler's lure isn't full")
	# ---- the shader: one material per aura, no instance uniforms, fog-safe ----
	check(not SetAuras.SHADER.contains("instance uniform") and SetAuras.SHADER.contains("fog_disabled") and SetAuras.SHADER.contains("blend_premul_alpha"),
			"no instance uniforms; premultiplied and fog_disabled")
	check(SetAuras.material("MagmaGolem") == SetAuras.material("MagmaGolem") and SetAuras.material("MagmaGolem") != SetAuras.material("FrostDemon"),
			"one material per aura, shared by every body wearing it")
	# ---- dressing and showing ----
	var bare := Node3D.new()
	SetAuras.dress(bare, set_of("MagmaGolem", "demon"), "demon")
	check(bare.get_node_or_null("SetAura") != null, "a full set's body is dressed with its aura")
	var plain := Node3D.new()
	var o4 := set_of("MagmaGolem", "demon")
	o4["trail"] = "fire"
	SetAuras.dress(plain, o4, "demon")
	check(plain.get_node_or_null("SetAura") == null, "a body one piece short of it is not")
	bare.free()
	plain.free()
	var w = walker()
	root.add_child(w)
	var rig := Node3D.new()
	w.add_child(rig)
	SetAuras.dress(rig, set_of("FrostDemon", "demon"), "demon")
	await process_frame
	var au = rig.get_node("SetAura")
	var sprites := au.get_node("Sprites") as MultiMeshInstance3D
	au.step(0.016)
	check(sprites.visible, "it shows on a player in body form (rounds and the lobby)")
	var want := 0
	for c in SetAuras.spec_of("FrostDemon")["parts"]:
		want += int(c)
	check(sprites.multimesh.instance_count == want and sprites.material_override is ShaderMaterial and not sprites.multimesh.use_colors,
			"one MultiMesh of its sprites (custom data only) and one material")
	check((sprites.material_override as ShaderMaterial).shader == SetAuras.material("FrostDemon").shader,
			"the body's own copy of the material shares the aura's one shader (only the trail differs)")
	w.possessed_type = "crate"
	au.step(0.016)
	check(not sprites.visible, "never while the player is disguised as a prop")
	w.possessed_type = ""
	w.form = "barrel"
	au.step(0.016)
	check(not sprites.visible, "never while a remote copy is in prop form")
	w.form = ""
	w.vanish_time = 4.0
	au.step(0.016)
	check(not sprites.visible, "never while the player is invisible")
	w.vanish_time = 0.0
	w._vanished = true
	au.step(0.016)
	check(not sprites.visible, "never while a remote player has vanished")
	w._vanished = false
	rig.visible = false
	au.step(0.016)
	check(not sprites.visible, "never on a hidden body")
	rig.visible = true
	au.step(0.016)
	check(sprites.visible, "back once the player is themselves again")
	# running (Ted, Dec 17: "be left behind to dissipate"): where the body was goes to the shader, newest first
	var mat := sprites.material_override as ShaderMaterial
	for i in 60:
		w.position += Vector3(0.11, 0.0, 0.0)
		au.step(1.0 / 60.0)
	var hist: PackedVector4Array = mat.get_shader_parameter("hist")
	check(hist.size() == SetAuras.HIST_N and is_equal_approx(hist[0].x, rig.global_position.x) and hist[8].x < hist[1].x - 0.4
			and hist[8].x > -0.01, "running, it remembers where the body was (newest first)")
	check(float(mat.get_shader_parameter("cur_speed")) > 3.0, "and how fast it runs (~6.6 m/s here)")
	check((au as Node3D).transform.basis == Basis.IDENTITY, "the aura itself never leans or turns")
	w.position += Vector3(30.0, 0.0, 0.0)
	au.step(1.0 / 60.0)
	hist = mat.get_shader_parameter("hist")
	check(hist[SetAuras.HIST_N - 1].x == hist[0].x, "a teleport forgets the trail (no streak across the map)")
	check(SetAuras.SHADER.contains("aura_was(ago)") and SetAuras.SHADER.contains("float aura_speed(float ago)"),
			"the shader moves each sprite to where the body was when it was born")
	w.free()
	await _trails_and_ground()
	await _owner_only_pair()
	# no player round it: only in the Wardrobe's preview
	var lone := Node3D.new()
	root.add_child(lone)
	SetAuras.dress(lone, set_of("PrismaticFiend", "demon"), "demon")
	await process_frame
	var au2 = lone.get_node("SetAura")
	au2.step(0.016)
	check(not au2.get_node("Sprites").visible, "not on a body with no player and no Wardrobe round it (title, baked pictures)")
	var stage := Node3D.new()
	stage.set_meta("set_aura_stage", true)
	root.add_child(stage)
	lone.reparent(stage)
	await process_frame
	au2.step(0.016)
	check(au2.get_node("Sprites").visible, "in the Wardrobe's preview it shows")
	stage.free()
	# ---- a real body built for the game ----
	var body := Characters.build("demon", set_of("MagmaGolem", "demon"), 1.7)
	check(body.get_node_or_null("SetAura") != null, "Characters.build dresses the Magma Golem's full set with its aura")
	body.free()
	var body2 := Characters.build("demon", o4, 1.7)
	check(body2.get_node_or_null("SetAura") == null, "and not the same outfit with another flame")
	body2.free()
	# ---- Dec 17: the two new blessings make full sets; the Rainbow Keeper's ribbon only with hers ----
	for e in [["RainbowKeeper", "rainbow_bubble"], ["SugarwingSeraph", "rolling_pin"], ["TheoAngel", "circuit_block"], ["CadetAngel", "synth_wave"], ["DjinnAngel", "arc_spark"], ["Valkyrie", "singing_bolt"]]:
		check(Characters.own_trail(e[0], "angel") == e[1] and SetAuras.aura_of(set_of(e[0], "angel"), "angel") == e[0],
				"%s's own blessing %s makes her matching set a full set with an aura" % e)
	check(Characters.own_trail("CadetDemon", "demon") == "overdrive_flame", "...and Overdrive the Oddest Cadet's, the demon")
	for e in [["DjinnDemon", "curse_smoke"], ["Siren", "siren_song"]]:
		check(Characters.own_trail(e[0], "demon") == e[1] and SetAuras.aura_of(set_of(e[0], "demon"), "demon") == e[0], "%s's own flame %s makes the matching set a full set with an aura" % e)
	var rk := Characters.build("angel", set_of("RainbowKeeper", "angel"), 1.7)
	check(rk.find_children("RainbowTrail", "", true, false).size() == 1, "the Rainbow Keeper's full set lays her rainbow ribbon")
	rk.free()
	var rk2 := set_of("RainbowKeeper", "angel")
	rk2["trail"] = "holy_light"
	var rkb := Characters.build("angel", rk2, 1.7)
	check(rkb.find_children("RainbowTrail", "", true, false).is_empty(), "and her outfit with another blessing doesn't (Ted: only with the full outfit)")
	rkb.free()
	print("%d failure(s)" % failures)
	quit(1 if failures > 0 else 0)
