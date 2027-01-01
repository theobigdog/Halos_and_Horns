# Ted's notes of Nov 29:
#   godot --headless -s res://tests/test_effects.gd
# Placeable effects (map_fx.gd), props that fall / tip / roll off as the round starts, "can't be possessed"
# all the way through a round, the coin piles as scenery, the standing picture frames, the bigger chapel bell,
# and Creative's "Collapse all".
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const MapFx = preload("res://scripts/map_fx.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const Models = preload("res://scripts/models.gd")
const Graphics = preload("res://scripts/graphics.gd")
const HollowBuildings = preload("res://scripts/hollow_buildings.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")

var main: Node
var failures := 0


func _initialize() -> void:
	seed(20261129)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func prop(type_name: String, pos: Array, extra := {}) -> Dictionary:
	var p := {"type": "prop", "prop": type_name, "pos": pos}
	p.merge(extra)
	return p


# The power-ups on the field (powerup_looks.gd, Dec 24): each kind has a shape of its own, the size of the old ball, and is
# what powerups.gd blinks (its first child).
func _power_up_looks() -> void:
	var looks = load("res://scripts/powerup_looks.gd")
	var pu = load("res://scripts/powerups.gd")
	var bad := []
	var meshes := {}
	for kind: String in looks.KINDS:
		var mi: MeshInstance3D = looks.make(kind)
		var tris := 0
		var far := 0.0
		for i in mi.mesh.get_surface_count():
			var a: Array = mi.mesh.surface_get_arrays(i)
			tris += a[Mesh.ARRAY_INDEX].size() / 3
			if mi.mesh.surface_get_material(i).shader.code != looks.SHINE:
				for v: Vector3 in a[Mesh.ARRAY_VERTEX]:
					far = maxf(far, v.length())
		if tris > 6000 or far < 0.27 or far > 0.4 or meshes.has(mi.mesh):
			bad.append("%s: %d triangles, reaches %.2f m" % [kind, tris, far])
		meshes[mi.mesh] = kind
		mi.free()
	check(bad.is_empty() and meshes.size() == 8 and (pu.ANGEL_KINDS + pu.DEMON_KINDS).all(func(k): return k in looks.KINDS), "all eight power-ups have a shape of their own, under 6,000 triangles, as big as the old ball (%s)" % [bad])
	main.powerups.show_item(901, "heal", Vector3(0, 0.45, 0))
	var n: Node3D = main.powerups.items[901]
	check(n.get_child(0) is MeshInstance3D and (n.get_child(0) as MeshInstance3D).mesh == meshes.find_key("heal"), "...and it is what blinks before one goes")
	# through walls and props (Ted: so everybody knows where to go for one): a mark of its color that looks past what is in front of it, its name too,
	# neither ever too small to see; and only what their own side is told of (who is told what: test_seen_online.gd)
	var mark: MeshInstance3D = n.get_node_or_null("ThroughWalls")
	var tag: Label3D = n.get_meta("tag")
	check(mark != null and "depth_test_disabled" in (mark.material_override as ShaderMaterial).shader.code and tag.no_depth_test, "...its mark and its name show through walls and props")
	check(pu.ANGEL_KINDS.all(func(k): return pu.team_of(k) == "angel") and "* hidden;" in looks.THROUGH, "...the mark only where something is in front of it")
	var eye := Camera3D.new()
	root.add_child(eye)
	var was := root.get_camera_3d()
	eye.current = true
	var sizes := []
	for far: float in [3.0, 60.0]:
		eye.global_position = n.global_position + Vector3(0, 0, far)
		main.powerups._process(0.0)
		sizes.append(tag.pixel_size / far)
	check(is_equal_approx(sizes[0] * 3.0, pu.TAG_SIZE) and sizes[1] > pu.TAG_SIZE / 15.0, "...its name as big as it was close by, and never smaller to the eye than from 13 m")
	eye.free()
	if was != null:
		was.make_current()
	main.powerups.hide_item(901, false)
	main.powerups.forget_other_team("angel")
	main.powerups.show_item(902, "heal", Vector3(0, 0.45, 0))
	main.powerups.forget_other_team("angel")
	check(not main.powerups.items.has(902), "...and it goes with the rest of it for somebody who changes sides")


# The synth cadet's blessing (Dec 26): a look of its own, wired everywhere a blessing is, and nothing but a look.
func _synth_blessing() -> void:
	const KIND := "synth_wave"
	var Blessings = load("res://scripts/blessings.gd")
	var Projectile = load("res://scripts/projectile.gd")
	var SynthWave = load("res://scripts/synth_wave.gd")
	var Sounds = load("res://scripts/blessing_sounds.gd")
	var Characters = load("res://scripts/characters.gd")
	check(KIND in Blessings.names() and Characters.own_trail("CadetAngel", "angel") == KIND and Characters.TRAILS["angel"].any(func(t): return t[0] == KIND),
			"the synth wave is a blessing in the Wardrobe, and its cadet's own")
	var style: int = Projectile.LOOKS[KIND]["style"]
	check(Projectile.LOOKS.values().filter(func(l): return l["style"] == style).size() == 1 and Projectile.RIBBON_SHADER.contains("style == %d)" % style),
			"...with a ribbon no other blessing has")
	var shot = Projectile.new()
	shot.kind = KIND
	shot.visual_only = true
	main.add_child(shot)
	shot.set_physics_process(false)
	var plain = Projectile.new()
	check(shot.damage == plain.damage and shot.gravity == plain.gravity and shot.size == plain.size and shot.velocity == plain.velocity, "...it hits, falls and hurts as any other blessing")
	plain.free()
	var parts: Array = shot.find_children("*", "MeshInstance3D", true, false).map(func(m): return m.mesh)
	check(parts.has(SynthWave.ball_mesh()) and parts.count(SynthWave.ring_mesh()) == 2, "...thrown, it is the ball of light in its two wave rings")
	var tris := 0
	for m: Mesh in [SynthWave.ball_mesh(), SynthWave.ring_mesh(), SynthWave.ring_mesh()]:
		tris += m.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() / 3
	check(tris <= 6000, "...of %d triangles" % tris)
	var far := 0.0
	for r: Array in SynthWave.RINGS:
		far = maxf(far, float(r[0]) + float(r[1]))
		check(is_equal_approx(r[2], roundf(r[2])), "...a ring's wave closes on itself (%s waves)" % r[2])
	check(SynthWave.R * 2.0 <= 0.24 and far < 0.22, "...hand-sized (a ball %.2f m across, its rings reaching %.2f m out)" % [SynthWave.R * 2.0, far])
	check([SynthWave.BALL_SHADER, SynthWave.RING_SHADER, SynthWave.SHAPES].all(func(c): return not c.contains("instance uniform")), "...no per-instance numbers in its shaders")
	var before := main.get_child_count()
	for normal in [Vector3.UP, Vector3.DOWN, Vector3.BACK]:
		SynthWave.impact(shot, main, Vector3(0, 1, 0), normal, false, 1.0)
	check(main.get_child_count() > before + 15, "...it lands on a floor, a ceiling and a wall (%d bits of light)" % (main.get_child_count() - before))
	shot.free()
	# its sounds: its own, as loud as the others, short, ending in silence
	for way in ["throw", "impact"]:
		var mine: AudioStreamWAV = Sounds.call(way, KIND)
		var other: AudioStreamWAV = Sounds.call(way, "mirror_ball")
		var a := _loudness(mine)
		var b := _loudness(other)
		check(mine.data != (Sounds.call(way, "holy_light") as AudioStreamWAV).data and mine.get_length() < 1.0 and mine.data.decode_s16(mine.data.size() - 2) == 0,
				"...its %s is a sound of its own (%.2f s)" % [way, mine.get_length()])
		check(a[0] <= b[0] * 1.5 and a[0] >= b[0] * 0.5 and a[1] <= Sounds.MAX_PEAK + 0.01, "...as loud as another blessing's (%.3f against %.3f, peak %.2f)" % [a[0], b[0], a[1]])


# The Blessed Djinn's and the Valkyrie's blessings (Dec 31): the same rules as the synth wave's.
func _own_blessing(kind: String, who: String, path: String, mesh: String) -> void:
	var Blessings = load("res://scripts/blessings.gd")
	var Projectile = load("res://scripts/projectile.gd")
	var Sounds = load("res://scripts/blessing_sounds.gd")
	var Characters = load("res://scripts/characters.gd")
	var S = load(path)
	check(kind in Blessings.names() and Characters.own_trail(who, "angel") == kind and Characters.TRAILS["angel"].any(func(t): return t[0] == kind),
			"%s is a blessing in the Wardrobe, and %s brings it" % [kind, who])
	var style: int = Projectile.LOOKS[kind]["style"]
	check(Projectile.LOOKS.values().filter(func(l): return l["style"] == style).size() == 1 and Projectile.RIBBON_SHADER.contains("style == %d)" % style),
			"...with a ribbon no other blessing has")
	var shot = Projectile.new()
	shot.kind = kind
	shot.visual_only = true
	main.add_child(shot)
	shot.set_physics_process(false)
	var plain = Projectile.new()
	check(shot.damage == plain.damage and shot.gravity == plain.gravity and shot.size == plain.size and shot.velocity == plain.velocity, "...it hits, falls and hurts as any other blessing")
	plain.free()
	var m: Mesh = S.call(mesh)
	check(shot.find_children("*", "MeshInstance3D", true, false).any(func(n): return n.mesh == m), "...thrown, it is its own thing")
	var tris: int = m.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() / 3
	check(tris <= 6000 and m.get_aabb().get_longest_axis_size() < 0.55, "...of %d triangles, hand-sized (%.2f m)" % [tris, m.get_aabb().get_longest_axis_size()])
	check(not FileAccess.get_file_as_string(path).contains("\tinstance uniform") and not FileAccess.get_file_as_string(path).contains("\nuniform instance"), "...no per-instance numbers in its shaders")
	var before := main.get_child_count()
	for normal in [Vector3.UP, Vector3.DOWN, Vector3.BACK]:
		S.impact(shot, main, Vector3(0, 1, 0), normal, false, 1.0)
	check(main.get_child_count() > before + 15, "...it lands on a floor, a ceiling and a wall (%d bits of light)" % (main.get_child_count() - before))
	shot.free()
	for way in ["throw", "impact"]:
		var mine: AudioStreamWAV = Sounds.call(way, kind)
		var a := _loudness(mine)
		var b := _loudness(Sounds.call(way, "mirror_ball"))
		check(mine.data != (Sounds.call(way, "holy_light") as AudioStreamWAV).data and mine.get_length() < 1.0 and mine.data.decode_s16(mine.data.size() - 2) == 0,
				"...its %s is a sound of its own (%.2f s)" % [way, mine.get_length()])
		check(a[0] <= b[0] * 1.5 and a[0] >= b[0] * 0.5 and a[1] <= Sounds.MAX_PEAK + 0.01, "...as loud as another blessing's (%.3f against %.3f, peak %.2f)" % [a[0], b[0], a[1]])


# [the RMS of a sound's loudest 50 ms, its peak]
func _loudness(s: AudioStreamWAV) -> Array:
	var n := s.data.size() / 2
	var wide := int(s.mix_rate * 0.05)
	var win := 0.0
	var best := 0.0
	var top := 0.0
	for i in n:
		var v := s.data.decode_s16(i * 2) / 32768.0
		top = maxf(top, absf(v))
		win += v * v
		if i >= wide:
			var w := s.data.decode_s16((i - wide) * 2) / 32768.0
			win -= w * w
		best = maxf(best, win)
	return [sqrt(best / wide), top]


# The demon synth cadet's own flame (Dec 26): a flame like the others, in the lists, with a look of its own that is warmed up; no
# bigger and no more of it than Hellfire, in the open or under a disguise. (The light it shows was measured in pictures.)
# (Dec 31: the Cursed Djinn's smoke and the Siren's fire are held to the same)
func _own_flame(KIND: String, who: String) -> void:
	var Effects = load("res://scripts/effects.gd")
	var Characters = load("res://scripts/characters.gd")
	var flames: Array = Characters.TRAILS["demon"]
	var mine: Array = flames.filter(func(e): return e[0] == KIND)
	check(mine.size() == 1 and Characters.own_trail(who, "demon") == KIND, "%s, the flame of %s, is in the demons' flames once, and the set brings it" % [KIND, who])
	var hexes := flames.map(func(e): return str(e[2]).to_lower())
	check(hexes.count(str(mine[0][2]).to_lower()) == 1, "...a color no other flame has: the players' code finds a flame's look by its color")
	check(Effects._kind_of_tint(Characters.trail_color("demon", {"trail": KIND})) == KIND, "...its color finds its look")
	var key: String = Effects.FLAME_LOOKS.get(KIND, "")
	var look: int = Effects.NEW_FLAME_LOOK.get(key, -1)
	check(look > 0 and Effects.NEW_FLAME_LOOK.values().count(look) == 1, "...a look of its own (LOOK %d)" % look)
	var code: String = Effects._mat(key).shader.code
	check(code.contains("const int LOOK = %d;" % look) and code.count("LOOK == %d" % look) >= 4, "...the shader draws it: the jet, the flames it sheds, its sparks, its colors")
	# the shed blocks' four columns, through every pose and every slide between two: always stairs, up or down from one side to the other. (An
	# inner column above those beside it makes a rude hand, one below them horns)
	var poses: Array = []
	for line in code.get_slice("STAIRS[8] = vec4[8](", 1).get_slice(";", 0).split("vec4(", false):
		if line.contains(","):
			poses.append(Array(line.get_slice(")", 0).split(",")).map(func(s): return s.to_float()))
	var bad := 0
	for i in poses.size():
		for k in 101:
			var s: Array = range(4).map(func(c): return lerpf(poses[i][c], poses[(i + 1) % poses.size()][c], k / 100.0))
			var steps: Array = range(3).map(func(c): return s[c + 1] - s[c])
			bad += int(steps.min() < -0.001 and steps.max() > 0.001)
	check(poses.size() == 8 and poses.all(func(p): return p.size() == 4 and p.max() == 1.0 and p.min() <= 0.5) and bad == 0,
			"...its shed blocks are stairs at every moment, never a tall middle or a dip (%d poses, %d bad moments)" % [poses.size(), bad])
	# (its solid blocks light more than ragged flames: at 0.58 of their room, 0.95 of Hellfire's lit area at most, at 0.9 up to 1.25)
	var block := code.get_slice("const float BLOCK_SIZE = ", 1).to_float()
	check(block > 0.0 and block <= 0.58, "...its blocks no bigger than was measured to be fair under a disguise (%.2f)" % block)
	check(FileAccess.get_file_as_string("res://scripts/fx_warmup.gd").contains("Effects.FLAME_LOOKS.values()"), "...the warm-up goes through every flame look, so this one too")
	var motion: Dictionary = Effects.FlyFlames.MOTION
	var lives := motion.keys().filter(func(k): return k != KIND).map(func(k): return motion[k][0])
	var m: Array = motion.get(KIND, [])
	check(m.size() == 7 and m[0] >= lives.min() and m[0] <= lives.max(), "...its flames last as long as other flames do")
	check(m.size() == 7 and m[5] <= motion.keys().filter(func(k): return k != KIND).map(func(k): return motion[k][5]).max(), "...its sparks are no bigger than other flames' are")
	var was: int = Effects.quality
	for q in 3:
		Effects.quality = q
		for form in ["", "barrel"]:
			var a := await _burning(KIND, form)
			var b := await _burning("fire", form)
			var where := "quality %d, %s" % [q, "in the open" if form == "" else "as a " + form]
			check(a["quads"] == b["quads"] and a["quads"] > 0 and a["lights"] == b["lights"] and a["room"] == b["room"],
					"%s: as many quads (%d), jet and little flames made as small for what it burns from %s, no more lights (%d) than Hellfire" % [where, a["quads"], a["room"], a["lights"]])
			# (a tenth to spare: each one's size is drawn by chance)
			check(a["wide"] > 0.0 and a["wide"] <= b["wide"] * 1.1, "%s: the flames it sheds are no bigger (%.2f, Hellfire's %.2f)" % [where, a["wide"], b["wide"]])
			# (not against Hellfire's biggest: on Low so few fly in a second that it is luck. Their size is compared above)
			check(a["spark"] > 0.0 and a["spark"] <= 0.09, "%s: its square sparks stay small (%.3f m)" % [where, a["spark"]])
			if form != "":
				check(a["room"][0] < 0.9, "%s: ...and trimmed, as every flame is under a solid disguise" % where)
	Effects.quality = was
	check(not FileAccess.get_file_as_string("res://scripts/effects.gd").contains("look == \"" + KIND), "...and nothing about its size is an exception of its own")


# A flier burning this flame for a second, itself or disguised: what the fire is made of. (Read from the fire's own numbers: without a
# screen a MultiMesh keeps nothing.)
func _burning(kind: String, form: String) -> Dictionary:
	var Effects = load("res://scripts/effects.gd")
	var n := Node3D.new()
	get_root().add_child(n)
	n.position = Vector3(0, 30, 0)
	var seen: Node3D = PropLib.make_visual(form) if form != "" else Node3D.new()
	n.add_child(seen)
	var f: CPUParticles3D = Effects.fly_flames()
	n.add_child(f)
	if form != "":
		Effects.flame_body(f, func() -> Array: return [seen, form])
	Effects.tint_flames(f, load("res://scripts/characters.gd").trail_color("demon", {"trail": kind}))
	f.emitting = true
	var wide := 0.0
	var spark := 0.0
	var fx = f.get_meta("fx")
	for i in 60:
		await process_frame
		if fx._mm != null:
			for e in fx._flames:
				wide = maxf(wide, e[5] if e[0] < 1.0 else 0.0)
			for e in fx._embers:
				spark = maxf(spark, e[5] if e[0] < 1.0 else 0.0)
	var out := {"quads": fx._mm.instance_count, "lights": n.find_children("*", "Light3D", true, false).size(), "wide": wide, "spark": spark,
			"room": [snappedf(fx._trim, 0.001), snappedf(fx._spread, 0.001), fx._tongue_count()]}
	n.queue_free()
	await process_frame
	return out


func _run() -> void:
	await frames(5)
	# ---- drawn once behind the loading screen (fx_warmup.gd) ----
	# (a script error in there gives back nothing at all, and headless runs never warm anything: Dec 22, a renamed function)
	var warm: Array = load("res://scripts/fx_warmup.gd")._materials()
	var keg: Array = load("res://scripts/extra_props.gd")._keg_mark()
	check(warm.size() > 100 and warm.all(func(m): return m is Material) and warm.any(func(m): return m is ShaderMaterial and m.shader.code == (keg[1] as ShaderMaterial).shader.code),
			"every material the loading screen warms can be made, the powder keg's mark among them (%d)" % warm.size())
	# (the smite's bell was made at the first smite: a fifth of a second's stop in the middle of a hunt, Dec 22)
	var warmup = load("res://scripts/fx_warmup.gd")
	warmup.sounds()
	var asked := Time.get_ticks_msec()
	while not warmup._kept.has("smite") and Time.get_ticks_msec() - asked < 60000:
		OS.delay_msec(10)
		await process_frame
	check(warmup._kept.has("smite") and warmup.smite_bell() == warmup._kept["smite"] and warmup.smite_bell().data.size() > 50000,
			"the smite's bell is made in the background with the other sounds, before anybody needs it (%.1f s)" % ((Time.get_ticks_msec() - asked) / 1000.0))
	_power_up_looks()
	# ---- a Radeon works out the normals on Low too (graphics.gd needs_normals: wood had black streaks) ----
	check(Graphics.needs_normals(0, "AMD Radeon(TM) Graphics AMD") and Graphics.needs_normals(0, "AMD Radeon RX 6700 XT Advanced Micro Devices")
			and not Graphics.needs_normals(1, "AMD Radeon(TM) Graphics AMD") and not Graphics.needs_normals(2, "AMD Radeon(TM) Graphics AMD")
			and not Graphics.needs_normals(0, "NVIDIA GeForce RTX 4090 NVIDIA") and not Graphics.needs_normals(0, "Intel(R) Iris(R) Xe Graphics Intel"),
			"only a Radeon, and only on Low and Potato, works out the normals before the colors")
	# ---- effects: the map format ----
	var cleaned: Dictionary = MapData.clean({"pieces": [
			{"type": "effect", "pos": [1, 2, 3], "rot": [0, 90, 0], "kind": "fireflies", "scale": 99, "amount": 0.0, "color": "#ff0000"},
			{"type": "effect", "pos": [0, 0, 0], "kind": "nonsense", "color": "#ffffff"}]})
	var fx: Array = cleaned["pieces"].filter(func(q): return q["type"] == "effect")
	check(fx.size() == 2 and fx[0]["kind"] == "fireflies" and fx[0]["scale"] == MapFx.MAX_SIZE and fx[0]["amount"] == MapFx.MIN_AMOUNT and fx[0]["color"] == "#ff0000" and fx[0]["rot"][1] == 90.0,
			"a map keeps an effect's kind, size, amount, colour and turn, each within its limits (%s)" % [fx[0]])
	check(fx[1]["kind"] == "sparkles" and fx[1].get("color", "") == "#ffffff" and not fx[1].has("scale"), "...an unknown kind is plain sparkles, and white is a colour like any other (it used to mean 'its own')")
	var again: Array = MapData.clean(MapData.from_text(MapData.to_text(cleaned)))["pieces"].filter(func(q): return q["type"] == "effect")
	check(again == fx, "...and it saves and loads unchanged")
	var lots := []
	for i in MapFx.MAX_PER_MAP + 25:
		lots.append({"type": "effect", "pos": [i, 0, 0], "kind": "embers"})
	check(MapData.clean({"pieces": lots})["pieces"].filter(func(q): return q["type"] == "effect").size() == MapFx.MAX_PER_MAP, "a map takes %d effects and no more" % MapFx.MAX_PER_MAP)

	# ---- effects: what one is ----
	var all_ok := true
	var most := 0
	for kind: String in MapFx.names():
		var node: Node3D = MapFx.make({"kind": kind})
		var sprites := node.get_node_or_null("Sprites") as MultiMeshInstance3D
		if sprites == null or sprites.multimesh.instance_count != MapFx.count(kind) or not sprites.material_override is ShaderMaterial or node.get_child_count() != (2 if MapFx.KINDS[kind].has("light") else 1):
			all_ok = false
			print("  (wrong: %s)" % kind)
		else:
			most = maxi(most, sprites.multimesh.instance_count)
		for c in node.find_children("*", "", true, false):
			if c is CollisionObject3D or c is GPUParticles3D or c is CPUParticles3D or (c is Light3D and (c as Light3D).shadow_enabled):
				all_ok = false
		node.free()
	check(all_ok and MapFx.names().size() >= 18, "every one of the %d effects is one batch of sprites (a fire has a plain lamp too) and nothing else: no particle system, nothing to bump into (the most sprites: %d)" % [MapFx.names().size(), most])
	var heavy := MapFx.names().filter(func(kn): return MapFx.count(kn) > 170)
	check(most <= 420 and heavy == ["fireworks_finale"], "...none draws more than 170 sprites as it comes but the grand finale (420) %s" % [heavy])
	# ---- colours: one, two or three of the mapper's own (Ted, Nov 29) ----
	var col3: Dictionary = MapData.clean({"pieces": [{"type": "effect", "pos": [0, 0, 0], "kind": "feathers", "color": "#101010", "color2": "#aa0000", "color3": "#00aa00"},
			{"type": "effect", "pos": [1, 0, 0], "kind": "leaves", "color2": "#aa0000"}, {"type": "effect", "pos": [2, 0, 0], "kind": "notes", "color": "#aa0000", "color2": "#ffffff", "color3": "#00aa00"}]})
	var fxs: Array = col3["pieces"].filter(func(q): return q["type"] == "effect")
	check(fxs[0].get("color3", "") == "#00aa00" and fxs[1].get("color2", "") == "#aa0000" and not fxs[1].has("color") and fxs[2].get("color2", "") == "#ffffff" and fxs[2].has("color3"),
			"a map keeps each of an effect's three colours on its own, white included (Ted, Nov 29: white meant 'none' and dropped the rest)")
	check(MapFx.colors_of(fxs[0]).size() == 3 and MapFx.colors_of(fxs[1]) == ["", "#aa0000"] and MapFx.colors_of(fxs[2]).size() == 3 and MapFx.colors_of({"kind": "fire"}).is_empty(), "...and the effect reads them back, by place")
	var m_black := MapFx.material("fire", ["#000000"])
	var m_gap := MapFx.material("fire", ["", "#000000"])
	check((m_black.get_shader_parameter("col_a") as Color).v < 0.01 and (m_black.get_shader_parameter("col_c") as Color).v < 0.01
			and (m_gap.get_shader_parameter("col_a") as Color).is_equal_approx(MapFx.KINDS["fire"]["a"]) and (m_gap.get_shader_parameter("col_b") as Color).v < 0.01
			and m_black.get_shader_parameter("additive") == 1.0 and MapFx.material("smoke").get_shader_parameter("additive") == 0.0 and "blend_premul_alpha" in m_black.shader.code,
			"a black fire is black all through (its heart isn't made white), a colour left out stays the fire's own, and one blend draws both glow and dark")
	var black_fire: Node3D = MapFx.make({"kind": "fire", "color": "#000000"})
	check((black_fire.get_node("Glow") as OmniLight3D).light_energy < 0.01, "...and a black fire lights nothing")
	black_fire.free()
	var m_own := MapFx.material("sparkles")
	var m_two := MapFx.material("sparkles", ["#ff0000", "#0000ff"])
	var m_three := MapFx.material("sparkles", ["#ff0000", "#0000ff", "#00ff00"])
	var m_roles := MapFx.material("feathers", ["#101010", "#aa0000"])
	check(m_own.get_shader_parameter("pickmode") == 0 and m_two.get_shader_parameter("pickmode") == 1 and m_three.get_shader_parameter("pickmode") == 2
			and m_roles.get_shader_parameter("pickmode") == 3 and (m_roles.get_shader_parameter("col_b") as Color).is_equal_approx(Color("#aa0000")),
			"sparks share two or three colours out among themselves; a feather's are its vane and its tip")
	check(m_two == MapFx.material("sparkles", ["#ff0000", "#0000ff"]) and m_two != m_three, "...one material for each set of colours")
	check(MapFx.PALETTES.size() >= 10 and MapFx.PALETTES.all(func(pl): return (pl[1] as Array).size() in [0, 3]), "%d ready-made palettes" % MapFx.PALETTES.size())
	for want: String in ["fire", "fire_big", "ghosts", "haunting", "fountain", "fireworks_hearts", "fireworks_finale", "fireworks_halos"]:
		if not MapFx.KINDS.has(want):
			check(false, "there is a %s effect" % want)
	var burst_home := Node3D.new()
	root.add_child(burst_home)
	var burst := MapFx.burst(burst_home, Vector3(0, 10, 0), MapFx.PATTERNS.find("heart"), ["#ff0000"], 1.0, 3.0, 0.2)
	check(burst.multimesh.instance_count == int(MapFx.BURST["n"]) and (burst.material_override as ShaderMaterial).get_shader_parameter("pattern") == 2, "a single burst can be set off anywhere (a rocket prop's)")
	await frames(30)
	check(not is_instance_valid(burst), "...and clears itself away when it has faded")
	burst_home.queue_free()
	var was: int = Graphics.quality
	Graphics.quality = 0
	var low := MapFx.count("fireflies")
	Graphics.quality = 2
	var high := MapFx.count("fireflies")
	Graphics.quality = was
	check(low * 2 == high and MapFx.count("fireflies", 3.0) > MapFx.count("fireflies", 1.0), "Low graphics draws half as many; a piece's amount draws more (%d / %d)" % [low, high])
	check(MapFx.material("embers") == MapFx.material("embers") and MapFx.material("embers", "#00ff00") != MapFx.material("embers") and MapFx.material("embers", "#00ff00") == MapFx.material("embers", ["#00ff00"]), "effects of a kind and colour share one material")
	var marked: Node3D = MapFx.make({"kind": "notes"}, true)
	check(marked.get_node_or_null("Marker") != null and (marked.get_node("Tag") as Label3D).text == "Music notes", "Creative's copy has a star and its name")
	marked.free()

	# ---- a flying demon's flames start on what is drawn (flame_roots.gd; Ted, Dec 20) ----
	var Roots = load("res://scripts/flame_roots.gd")
	var PL = load("res://scripts/prop_library.gd")
	var rooted := {}
	for want: String in ["dungeon/table_medium", "medieval/flag_blue", "barrel"]:
		var pv: Node3D = PL.make_visual(want)
		get_root().add_child(pv)
		var rt = Roots.new()
		rt.follow(pv, want)
		rt.update(0.016, 6)
		rooted[want] = [rt.ok, rt.many, rt.hollow, rt.centre, rt.wide, rt.spots.duplicate(), rt.trim]
		pv.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 2, 0))
		for i in 120:
			rt.update(0.016, 6)
		var lowest := INF
		for q in Roots._known[want]:
			lowest = minf(lowest, (pv.transform * q).y)
		rooted[want].append(rt.ok and absf(rt.centre.y - lowest) < 0.06)
		pv.free()
	var tb: Array = rooted["dungeon/table_medium"]
	var fl: Array = rooted["medieval/flag_blue"]
	check(tb[0] and tb[1] == 4 and tb[2] and (tb[5] as PackedVector3Array)[0].y < 0.05 and tb[6] > 0.7, "flying as a table: a flame at each of its four feet, none in the empty middle (%s)" % [tb.slice(0, 3)])
	check(fl[0] and not fl[2] and fl[4] < 0.3 and absf((fl[3] as Vector3).z) > 0.5, "as a flag: from the foot of its pole, off to the side, not under its cloth (%s)" % [fl[3]])
	check(rooted["barrel"][6] < 0.75 and fl[6] > 0.8, "a solid disguise, which used to hide half its fire, burns with less of it now, a bare pole with nearly all (%.2f, %.2f)" % [rooted["barrel"][6], fl[6]])
	check(rooted.values().all(func(r): return r[-1]), "tipped over, from whatever is lowest then")

	# ---- eyes in the hellish bushes, wings and halos in the holy ones (peepers.gd; Ted, Dec 20) ----
	var Plants = load("res://scripts/plants.gd")
	var Peep = load("res://scripts/peepers.gd")
	var was_q: int = Graphics.quality
	Graphics.quality = 1
	var peeping := []
	for pk: String in Plants.kinds():
		var plant: Node3D = Plants.make(pk)
		if plant.get_node_or_null("Peepers") != null:
			peeping.append(pk)
		plant.free()
	check(peeping == ["evil_bush_small", "evil_bush_med", "evil_bush_large", "divine_gilded_bush", "divine_cloud_blossom"], "the hell garden's bushes and heaven's have something looking out of them now and then %s" % [peeping])
	check(peeping.all(func(k): return not PL.TYPES.has(k)), "...and none of those can be a disguise")
	var told := []
	for kind: String in PL.TYPES:
		if kind.begins_with("evil_") or kind.begins_with("flower_") or "cactus" in kind:
			var pv: Node3D = PL.make_visual(kind)
			if not pv.find_children("Peepers*", "", true, false).is_empty():
				told.append(kind)
			pv.free()
	check(told.is_empty(), "no potted plant, which a demon can be, ever has any %s" % [told])
	for hk: String in ["hedge_tall_thorn", "hedge_tall_blossom"]:
		var hedge: Node3D = load("res://scripts/ground_block.gd").make(hk, Vector3(6, 2.4, 0.9))
		var has: bool = hedge.get_children().any(func(q): return q is MeshInstance3D and (q as MeshInstance3D).material_override == Peep.material())
		check(has, "%s has them too" % hk)
		hedge.free()
		# (Dec 26: eyes hung in the open gap between two hedges.) Bent or cut off for a corner, they stay among its leaves
		var far := 0.0
		for spec: Array in [[60.0, 0.0, 0.0], [0.0, 30.0, 30.0], [0.0, -45.0, 45.0], [-45.0, 20.0, -20.0]]:
			var secs: Array = load("res://scripts/run_bend.gd").sections(6.0, 0.9, spec[0], spec[1], spec[2])
			hedge = load("res://scripts/ground_block.gd").make(hk, Vector3(6, 2.4, 0.9), Color.WHITE, 0, false, secs)
			var solid: Array = load("res://scripts/run_bend.gd").shapes(secs, 2.4, 0.9).map(func(sh: ConvexPolygonShape3D) -> PackedVector2Array:
				var flat := PackedVector2Array()
				for q: Vector3 in sh.points:
					flat.append(Vector2(q.x, q.z))
				return Geometry2D.convex_hull(flat))
			for part in hedge.get_children().filter(func(q): return q is MeshInstance3D and (q as MeshInstance3D).material_override == Peep.material()):
				for q: Vector3 in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
					var off := INF
					for hull: PackedVector2Array in solid:
						for j in hull.size() - 1:
							off = minf(off, Geometry2D.get_closest_point_to_segment(Vector2(q.x, q.z), hull[j], hull[j + 1]).distance_to(Vector2(q.x, q.z)))
						if Geometry2D.is_point_in_polygon(Vector2(q.x, q.z), hull):
							off = 0.0
					far = maxf(far, off)
			hedge.free()
		check(far < 0.16, "...in a bend or at a mitred corner too: never more than a hand from the hedge itself (%.2f m)" % far)
	Graphics.quality = 0
	var bare: Node3D = Plants.make("evil_bush_large")
	check(bare.get_node_or_null("Peepers") == null and Peep.hedge_part(6.0, 2.4, 0.9, true, 0, Basis()).is_empty(), "none on Low graphics")
	bare.free()
	Graphics.quality = was_q
	check(not "instance uniform" in Peep.SHADER and MapFx.names().slice(-3) == ["demon_eyes", "little_wings", "little_halo"], "the three placeable ones come last in the list, so what older maps hold is as it was")

	# ---- the last round's look at the props, still at work as the next round begins (Dec 25: on a busy PC it slid two of
	# Snowed In's barrels 0.8 m along the floor: it goes by number, and found each stuck in a body it didn't know, its own new one) ----
	main.load_map(MapData.clean({"pieces": [prop("barrel", [5, 0.5, 25]), prop("barrel", [9, 0.5, 25])]}))
	main.role = "demon"
	main.settle_share = 0.0001   # (as on a PC that busy: a step a frame)
	main.start_practice()
	for wait in 120:
		if main._settling != null:
			break
		await frames(1)
	var last_look = main._settling
	main.start_practice()
	check(last_look != null and last_look.stop and main._settling == null, "a new round stops the last one's look at the props")
	main.settle_share = 1.0

	# ---- props fall, flop and roll off as the round starts ----
	var crate_h: float = PropLib.height("crate")
	var pieces := [
		prop("crate", [5, 3, 25]),                                        # 0 in mid-air
		prop("crate", [8, 3, 25], {"fixed": true}),                       # 1 in mid-air, fixed
		prop("barrel", [11, 0, 25], {"rot": [0, 0, 35]}),                 # 2 leaning
		prop("books", [14, 0, 25]),                                       # 3 on the ground
		{"type": "block", "pos": [17, 0.5, 25], "size": [2, 1, 2], "color": "#808080"},
		prop("crate", [18.3, 1.0, 25]),                                   # 4 half off the block's edge
		prop("crate", [20, 0, 20]),                                       # 5 on the ground
		prop("crate", [23, 0, 25]),                                       # 6 something stands on it...
		prop("books", [23, 0.9, 25]),                                     # 7 ...this
		prop("barrel", [26, 0, 25], {"no_possess": true}),                # 8 can't be possessed
		prop("lamp", [29, 0, 25], {"rot": [80, 0, 0]}),                   # 9 a tall thing laid nearly flat
		prop("books", [11, 2.0, 20]),                                     # 10 in mid-air, hung on a hook
		{"type": "building", "kind": "hook_wall", "pos": [11, 2.0 + PropLib.height("books") - 0.035, 19.93]},
		# (Dec 20: hung stacks, Locked and Fixed props) 11-15 a stack of five crates hung in mid-air, not in order; 16 a
		# Locked crate in mid-air; 17 a crate with 18, a Fixed pile of books, on it; 19 a Locked barrel leaning
		prop("crate", [5, 2.0 + 4 * crate_h, 12]), prop("crate", [5, 2.0 + crate_h, 12]), prop("crate", [5, 2.0, 12]),
		prop("crate", [5, 2.0 + 3 * crate_h, 12]), prop("crate", [5, 2.0 + 2 * crate_h, 12]),
		prop("crate", [9, 3, 12], {"locked": true}),
		prop("crate", [23, 0, 12]), prop("books", [23, crate_h, 12], {"fixed": true}),
		prop("barrel", [14, 0, 12], {"rot": [0, 0, 35], "locked": true}),
		# (Dec 20, "a pseudo-structure") 20 a Fixed crate in mid-air with 21 and 22 stacked on it; 23 a Fixed crate hung at chest
		# height; 24 a Fixed crate with 25 hung well above it; 26 a Fixed barrel leaning
		prop("crate", [-8, 1.0, 12], {"fixed": true}), prop("crate", [-8, 1.0 + crate_h, 12]), prop("crate", [-8, 1.0 + 2 * crate_h, 12]),
		prop("crate", [-12, 0.6, 12], {"fixed": true}),
		prop("crate", [-16, 1.0, 12], {"fixed": true}), prop("crate", [-16, 5.0, 12]),
		prop("barrel", [-20, 0.5, 12], {"rot": [0, 0, 35], "fixed": true}),
		{"type": "effect", "pos": [0, 0, 30], "kind": "fireworks"},
		{"type": "effect", "pos": [4, 0, 30], "kind": "exhaust", "rot": [0, 45, 0], "scale": 2.0},
	]
	main.load_map(MapData.clean({"pieces": pieces}))
	main.role = "demon"
	main.start_practice()
	await frames(4)
	var shown: Array = get_nodes_in_group("map_effect").filter(func(n): return main.world_root.is_ancestor_of(n))
	check(shown.size() == 2 and shown.all(func(n): return n.get_node_or_null("Marker") == null), "a map's effects are in the round, without Creative's markers (%d)" % shown.size())
	check(main.props.size() >= 10 and is_equal_approx(main.props[0].global_position.y, 3.0), "as the round starts a prop is where the map put it")
	var p: Array = main.props
	var stack_ids := [13, 12, 15, 14, 11]   # (bottom to top)
	await frames(46)   # (the first look is a quarter of a second in)
	# (worked out to a time budget a frame since Dec 21: on a busy PC it can take a few frames more; until it's done)
	for wait in 240:
		if main._settling == null and stack_ids.all(func(i): return p[i].global_position.y < (main.PLACED_PROPS[i][1] as Vector3).y - 0.1):
			break
		await frames(1)
	check(stack_ids.all(func(i): return p[i].global_position.y < (main.PLACED_PROPS[i][1] as Vector3).y - 0.1), "a stack hung in the air starts down all together as the round loads %s" % [stack_ids.map(func(i): return "%.2f" % p[i].global_position.y)])
	await frames(194)
	check(p[0].global_position.y < 0.05, "a prop placed in mid-air falls to the ground (%.2f)" % p[0].global_position.y)
	check(is_equal_approx(p[1].global_position.y, 3.0), "...unless it is fixed in place")
	check(range(5).all(func(k): return absf(p[stack_ids[k]].global_position.y - k * crate_h) < 0.03 and Vector2(p[stack_ids[k]].global_position.x - 5.0, p[stack_ids[k]].global_position.z - 12.0).length() < 0.05),
			"...and lands still stacked, in the same order %s" % [stack_ids.map(func(i): return "%.2f" % p[i].global_position.y)])
	check(p[16].global_position.y < 0.05, "a Locked prop (K: can't be moved by accident in Creative) falls like any other (%.2f)" % p[16].global_position.y)
	check(PropLib.at_rest("barrel", p[19].global_transform.basis), "...and a Locked leaning one goes over (up %.2f)" % p[19].global_transform.basis.y.y)
	# ---- fixed in place: nothing moves it (Ted: bumped, it "becomes live... and gravity pulls it down") ----
	for push: Vector3 in [Vector3(3.0, 0.0, 0.0), Vector3(0.0, 6.0, 9.0), Vector3.ZERO]:
		main.bump(p[1], push, main.player)
		main.knock_prop(1, push * 3.0)
		await frames(70)
	check(p[1].global_position.is_equal_approx(main.PLACED_PROPS[1][1]) and p[1].is_in_group("prop"), "a prop fixed in mid-air stays there however it is bumped (%s)" % p[1].global_position)
	var same := func(i: int) -> bool:   # (still exactly as the map has it)
		return p[i].global_position.is_equal_approx(main.PLACED_PROPS[i][1]) and p[i].global_transform.basis.is_equal_approx(Basis.from_euler(main.PLACED_PROPS[i][2]))
	check(same.call(20) and absf(p[21].global_position.y - 1.0 - crate_h) < 0.02 and absf(p[22].global_position.y - 1.0 - 2 * crate_h) < 0.02,
			"a stack rests on a fixed prop in mid-air (%.2f, %.2f)" % [p[21].global_position.y, p[22].global_position.y])
	check(same.call(24) and absf(p[25].global_position.y - 1.0 - crate_h) < 0.02, "a prop that falls on a fixed one lands on it, and doesn't shift it (%.2f)" % p[25].global_position.y)
	check(same.call(26), "a fixed prop keeps its lean (up %.2f)" % p[26].global_transform.basis.y.y)
	var legs = main.player
	legs.frozen = false
	legs.velocity = Vector3.ZERO
	legs.global_position = Vector3(-12, 0.1, 15)
	legs.rotation = Vector3.ZERO   # (facing -z, at it)
	var bumps := [0]
	var count := func(thing, _push): bumps[0] += 1 if thing == p[23] else 0
	legs.bumped.connect(count)
	await frames(5)
	legs.test_input = {"dir": Vector2(0, -1), "run": true}
	await frames(90)
	legs.test_input = {}
	legs.bumped.disconnect(count)
	check(bumps[0] > 0 and same.call(23), "running into a fixed prop doesn't budge it (%d bumps)" % bumps[0])
	check(legs.global_position.z > 12.3, "...and it stops us like a wall (z %.2f)" % legs.global_position.z)
	legs.global_position = Vector3(-12, 0.6 + crate_h + 1.5, 12)
	legs.velocity = Vector3.ZERO
	await frames(70)
	var stood: float = legs.global_position.y
	legs.queue_jump()
	await frames(80)
	check(absf(stood - 0.6 - crate_h) < 0.1 and same.call(23), "landing and jumping on a fixed prop in mid-air: it holds us up (%.2f) and stays" % stood)
	main._blast_props(p[23].global_position + Vector3(0.5, 0, 0), 4.0, 9.0)
	main._vortex_fx([p[23].global_position + Vector3(1.0, 0, 0), false])
	await frames(70)
	check(same.call(23), "...nor can a blast or a vacuum orb shift it (%s)" % p[23].global_position)
	check(main.prop_state()[1].all(func(m): return not m[0] in [1, 18, 20, 23, 24, 26]), "someone joining late is told of no fixed prop having moved")
	check(PropLib.at_rest("barrel", p[2].global_transform.basis) and absf(p[2].global_position.y - float(p[2].get_meta("ground_offset", 0.0))) < 0.05,
			"a barrel placed leaning ends up standing or lying, on the ground (up %.2f)" % p[2].global_transform.basis.y.y)
	check(PropLib.hangs("dungeon/keyring_hanging") and not PropLib.hangs("crate"), "anything made to hang would stay hanging (no such prop yet: they are all scenery)")
	# (Dec 21: it tips over the edge as a real one would, so it may land on its side)
	check(p[4].global_position.y - float(p[4].get_meta("ground_offset", 0.0)) < 0.05 and p[4].global_position.x > 18.0, "a crate half off an edge goes over it, down to the floor (%s)" % p[4].global_position)
	check(p[5].global_position.distance_to(Vector3(20, 0, 20)) < 0.01 and p[5].get_node_or_null("Knock") == null, "a prop standing on the ground is left alone")
	check(absf(p[7].global_position.y - 0.9) < 0.02, "a prop standing on another prop stays there (%.2f)" % p[7].global_position.y)
	# (Dec 21: lying on its shade and the foot of its pole, as a real one does, not on its box. It is placed in the map's
	# wall, on the floor's very edge: it comes in off the wall first; it once went out under it, 27 m down)
	var lamp_low: float = p[9].global_position.y - float(p[9].get_meta("ground_offset", 0.0))
	check(p[9].global_transform.basis.y.y < 0.3 and lamp_low < 0.03 and lamp_low > -0.05 and p[9].global_position.x < main.MAP_HALF + 0.5,
			"a lamp placed nearly flat, in the map's wall, ends up lying on the ground inside it (up %.2f, its lowest %.3f, at %s)" % [p[9].global_transform.basis.y.y, lamp_low, p[9].global_position])
	# ---- hooks hold things up ----
	check(main.HOOK_SPOTS.size() == 1 and is_equal_approx(p[10].global_position.y, 2.0) and p[10].get_node_or_null("Knock") == null,
			"a prop placed with a hook at its top hangs there (%.2f)" % p[10].global_position.y)
	main.knock_prop(10, Vector3(2.0, 0.0, 0.0))
	await frames(200)
	check(p[10].global_position.y < 0.3 and p[10].global_position.y > -0.2, "...until something knocks it down (%.2f)" % p[10].global_position.y)
	var Hooks = load("res://scripts/hooks.gd")
	var hooks_ok := true
	for hk: String in Hooks.KINDS:
		var hn: Node3D = HollowBuildings.make(hk)
		root.add_child(hn)
		var hbox := AABB()
		var tris := 0
		var first := true
		for c in hn.find_children("*", "MeshInstance3D", true, false):
			var hm: MeshInstance3D = c
			hbox = hm.mesh.get_aabb() if first else hbox.merge(hm.mesh.get_aabb())
			first = false
			for si in hm.mesh.get_surface_count():
				tris += hm.mesh.surface_get_array_index_len(si) / 3
		var want: Vector3 = Hooks.size(hk)
		if first or tris > 6000 or (hbox.size - want).abs().length() > 0.03 or (hbox.position.z < -0.002 and hk != "hook_ceiling") or hbox.position.y < -0.002 or Hooks.spots(hk).is_empty() or not MapData.clean({"pieces": [{"type": "building", "kind": hk, "pos": [0, 1, 0]}]})["pieces"].any(func(q): return q.get("kind", "") == hk):
			hooks_ok = false
			print("  hook %s: %s (wants %s), %d triangles" % [hk, hbox, want, tris])
		hn.free()
	check(hooks_ok and Hooks.KINDS.size() >= 5, "%d kinds of hook, each the size it says, its back flat against the wall" % Hooks.KINDS.size())

	# ---- can't be possessed, all the way through a round ----
	var player = main.player
	player.global_position = Vector3(26, 0.1, 22)
	await frames(2)
	main._authority_possess(player, 1, 8)
	check(not main._possessions.has(1) and p[8].is_in_group("prop") and p[8].get_meta("no_possess", false), "the referee refuses a prop marked \"can't be possessed\"")
	player.global_position = Vector3(23, 0.1, 22)
	await frames(2)
	main._authority_possess(player, 1, 6)
	check(main._possessions.get(1, -1) == 6, "...and allows the one next to it")
	await frames(140)
	check(p[7].global_position.y > 0.85, "what stood on a prop that got possessed stands on them now, as it did on the real one (%.2f)" % p[7].global_position.y)

	player.global_position = Vector3(23, 0.1, 9)
	await frames(2)
	main._authority_possess(player, 1, 17)
	main._settle_props(p[16].global_position)
	await frames(140)
	check(p[7].global_position.y < 0.2, "...and falls once they have gone (%.2f)" % p[7].global_position.y)
	check(is_equal_approx(p[18].global_position.y, crate_h), "a fixed prop stays even when what it stood on is possessed (%.2f)" % p[18].global_position.y)

	player.global_position = Vector3(-8, 0.1, 9)
	await frames(2)
	main._authority_possess(player, 1, 20)
	await frames(3)
	check(player.possessed_type == "crate!", "a demon may take a fixed prop over, and still passes for a fixed one: bumping it gives nothing away (%s)" % player.possessed_type)
	var took: Vector3 = player.global_position
	# (Ted, Dec 21: "Hang until it moves". The real one stays in mid-air, so a demon who dropped out of it was found out)
	var hung_at: Vector3 = main.PLACED_PROPS[20][1]
	await frames(120)
	check(player.hanging and player.global_position == hung_at, "...hanging in the air just where it was (%s)" % player.global_position)
	player.rotation.y += 1.0
	main.bump(player, Vector3(6, 0, 0), null)
	await frames(30)
	check(player.global_position == hung_at, "...looking round or being bumped doesn't bring it down")
	player.test_input = {"dir": Vector2(0, -1), "run": true}
	await frames(60)
	player.test_input = {}
	check(player.global_position.distance_to(took) > 1.0, "...walking off with it as usual (%.1f m)" % player.global_position.distance_to(took))
	await frames(140)
	check(p[21].global_position.y < 0.05 and absf(p[22].global_position.y - crate_h) < 0.05, "...and what stood on it comes down, still stacked (%.2f, %.2f)" % [p[21].global_position.y, p[22].global_position.y])
	check(not player.hanging and player.global_position.y < 0.2, "...and once it has moved it falls and stands like any other (%.2f)" % player.global_position.y)

	# keys still held from flying up to it don't count; letting go and pressing again does; what throws a demon still does
	player.unpossess()
	await frames(2)
	for way: String in ["held", "fly", "jump", "pull"]:
		player.global_position = Vector3(-12, 0.1, 15)
		player.velocity = Vector3.ZERO
		player.loadout["demon"] = ["possess", "fly"]
		player.hatred = 100.0
		player.test_input = {"dir": Vector2(0, -1), "fly": true} if way == "held" else {}
		await frames(2)
		player.become_possessed("crate!", Vector3(-12, 4.0, 18), 0.0, 23)
		await frames(40)
		var kept: bool = player.hanging and player.global_position == Vector3(-12, 4.0, 18)
		match way:
			"held":
				player.test_input = {}
				await frames(3)
				kept = kept and player.hanging
				player.test_input = {"dir": Vector2(0, -1)}
			"fly":
				player.test_input = {"fly": true}
			"jump":
				player.queue_jump()
			"pull":
				player.pull_to(Vector3(-12, 0.1, 24), 1.0)
		await frames(20)
		var off: Vector3 = player.global_position - Vector3(-12, 4.0, 18)
		var right: bool = off.y > 0.1 if way == "fly" else (off.y < -0.1)
		check(kept and not player.hanging and right, "...%s: hangs, then lets go (%s)" % [way, off])
		player.test_input = {}
		player.possessed_index = -1
		player.unpossess()
		await frames(2)
	# a real one stays when what it stands on goes; so does a disguise
	var stand := StaticBody3D.new()
	var stand_box := CollisionShape3D.new()
	stand_box.shape = BoxShape3D.new()
	stand.add_child(stand_box)
	main.world_root.add_child(stand)
	stand.global_position = Vector3(-12, 0.5, 18)
	await frames(2)
	player.become_possessed("crate!", Vector3(-12, 1.0, 18), 0.0, 23)
	await frames(20)
	stand.free()
	await frames(60)
	check(player.global_position == Vector3(-12, 1.0, 18), "a demon in a fixed prop stays when what it stood on is gone, as the real one does (%s)" % player.global_position)
	player.possessed_index = -1
	player.unpossess()
	player.become_possessed("crate", Vector3(-12, 3.0, 18), 0.0, 23)
	await frames(90)
	check(not player.hanging and player.global_position.y < 0.1, "...and in an ordinary prop left in the air they fall (%.2f)" % player.global_position.y)
	player.possessed_index = -1
	player.unpossess()
	await frames(2)

	# ---- the coin piles are scenery; two heaps of treasure ----
	check(not PropLib.TYPES.has("dungeon/coin_stack_large") and Models.entry("dungeon/coin_stack_small")["kind"] == "structure" and PropLib.TYPES.has("dungeon/coin"),
			"the coin stacks are structures now; a single coin is still a prop")
	var old: Dictionary = MapData.clean({"pieces": [prop("dungeon/coin_stack_medium", [1, 0, 1], {"scale": 1.5})]})["pieces"].filter(func(q): return q["type"] in ["prop", "model"])[0]
	check(old["type"] == "model" and old["model"] == "dungeon/coin_stack_medium" and old.get("size", [1, 1, 1])[0] == 1.5, "an older map's coin-stack prop loads as that structure, the size it was (%s)" % [old])
	for heap: String in ["dungeon/coin_heap", "dungeon/coin_hoard"]:
		var made := Models.instance(heap)
		root.add_child(made)
		var tris := 0
		var solid := 0
		for c in made.find_children("*", "MeshInstance3D", true, false):
			var f: int = (c as MeshInstance3D).mesh.get_faces().size() / 3
			tris += f
			if not c.has_meta("no_collide"):
				solid += f
		check(tris > 8000 and tris < 40000 and solid < tris / 3, "%s: a mound to stand on under its coins (%d triangles, %d of them solid)" % [heap.get_slice("/", 1), tris, solid])
		made.queue_free()

	# ---- the standing picture frames ----
	for frame: String in ["furniture/pictureframe_standing_A", "furniture/pictureframe_standing_B"]:
		var v: Node3D = PropLib.make_visual(frame)
		root.add_child(v)
		PropAnims.press(v, frame, 1)
		var anim: Node = v.get_node("PropAnim")
		var page: Array = anim._p.get("page", [])
		var pic := v.find_child("Picture", true, false) as MeshInstance3D
		var covers := false
		if page.size() == 5 and pic != null:
			var front: Vector3 = page[1]
			covers = front.y > 0.15 and front.z > 0.8   # (leaning back with the frame, not upright)
			for vert in pic.mesh.get_faces():
				var q: Vector3 = Models._to_holder(pic, v) * vert - (page[0] as Vector3)
				if absf(q.dot(front)) > 0.004 or absf(q.dot(page[3])) > (page[2] as Vector2).x * 0.5 + 0.004 or absf(q.dot(page[4])) > (page[2] as Vector2).y * 0.5 + 0.004:
					covers = false
		check(covers, "%s: the picture E swaps in lies flat on the whole painting" % frame.get_slice("/", 1))
		v.queue_free()

	# ---- the chapel's bell ----
	var chapel: Node3D = HollowBuildings.make("chapel", 0)
	root.add_child(chapel)
	var bell: Node3D = chapel.get_node("Bell")
	check(bell.scale.x >= 1.8, "the chapel's bell is a real bell (%.1f times the first one)" % (bell.scale.x / 0.72))
	chapel.queue_free()

	# ---- Creative ----
	main.open_editor()
	await frames(5)
	var ed = main.editor
	if ed != null:
		var a: int = ed.place("effect", Vector3(30, 0, 30))
		check(ed.map["pieces"][a]["kind"] == "sparkles" and ed.nodes[a].find_child("Marker", true, false) != null and ed.piece_name(ed.map["pieces"][a]) == "Effect: Magic sparkles",
				"in Creative an effect is placed as sparkles, with its marker")
		ed.select(a)
		ed.set_value(a, "kind", "fireworks")
		ed.set_value(a, "scale", 2.0)
		ed.set_value(a, "amount", 1.5)
		ed.set_value(a, "color", "#00ff88")
		var ep: Dictionary = MapData.clean(ed.map)["pieces"].filter(func(q): return q["type"] == "effect")[0]
		check(ep["kind"] == "fireworks" and ep["scale"] == 2.0 and ep["amount"] == 1.5 and ep["color"] == "#00ff88" and ed.piece_name(ed.map["pieces"][a]) == "Effect: Fireworks (a mix)",
				"...and can be made another kind, bigger, busier and another colour")
		ed.set_effect_colors(a, MapFx.PALETTES[1][1])
		var pp: Dictionary = MapData.clean(ed.map)["pieces"].filter(func(q): return q["type"] == "effect")[0]
		check(pp["color"] == MapFx.PALETTES[1][1][0] and pp["color3"] == MapFx.PALETTES[1][1][2], "...given a ready-made palette (%s)" % MapFx.PALETTES[1][0])
		ed.set_effect_colors(a, [])
		pp = MapData.clean(ed.map)["pieces"].filter(func(q): return q["type"] == "effect")[0]
		check(not pp.has("color") and not pp.has("color2"), "...and put back in its own colours")
		# (Ted, Nov 29: white and black are colours; each of the three is set and cleared on its own)
		ed.set_value(a, "color2", "#000000")
		ed.set_value(a, "color3", "#ffffff")
		pp = MapData.clean(ed.map)["pieces"].filter(func(q): return q["type"] == "effect")[0]
		var fx_k: String = pp["kind"]
		check(not pp.has("color") and pp.get("color2", "") == "#000000" and pp.get("color3", "") == "#ffffff" and ed._fx_color1.color.is_equal_approx(MapFx.own_color(fx_k, 0))
				and ed._fx_color2.color.is_equal_approx(Color.BLACK) and (ed._fx_clear[0] as Button).disabled and not (ed._fx_clear[1] as Button).disabled,
				"...a second colour of black and a third of white are kept without a first; the first picker shows the effect's own")
		ed.clear_effect_color(a, "color2")
		pp = MapData.clean(ed.map)["pieces"].filter(func(q): return q["type"] == "effect")[0]
		check(not pp.has("color2") and pp.get("color3", "") == "#ffffff" and ed._fx_color2.color.is_equal_approx(MapFx.own_color(fx_k, 1)), "...and its x puts one colour back to the effect's own, leaving the others")
		ed.set_effect_colors(a, [])
		ed.wheel_size(1.25)
		check(float(ed.map["pieces"][a]["scale"]) == 2.5, "Alt + wheel sizes it")
		var open_before := 0
		for sec in ed._palette_sections:
			open_before += int((sec[1] as Control).visible)
		ed.collapse_palette()
		var open_after := 0
		var arrows := true
		for sec in ed._palette_sections:
			open_after += int((sec[1] as Control).visible)
			arrows = arrows and not (sec[0] as Button).text.begins_with("▼")
		check(open_before > 0 and open_after == 0 and arrows, "\"Collapse all\" shuts every list in the palette (%d were open)" % open_before)
		# (Sara, Dec 7: Appearance on every paving kind; sizes in metres)
		var cz := GroundBlock.KINDS.keys().find("crazy")
		check(MapData.clean(MapData.from_text(MapData.to_text(MapData.clean({"pieces": [{"type": "ground", "look": cz, "wear": 2, "pos": [0, 0, 0]}]}))))["pieces"][0].get("wear") == 2, "a crazy paving with Appearance 2 saves and loads")
		check(not MapData.clean({"pieces": [{"type": "ground", "look": 0, "wear": 3, "pos": [0, 0, 0]}]})["pieces"][0].has("wear"), "grass takes no Appearance")
		# (Ted, Dec 21: a border row's "Rough neighborhood")
		var rough_of := func(kind: String, v) -> Variant:
			var row := {"type": "ground", "look": GroundBlock.KINDS.keys().find(kind), "size": [12, 7.5, 6], "pos": [0, 0, 0]}
			if v != null:
				row["rough"] = v
			return MapData.clean(MapData.from_text(MapData.to_text(MapData.clean({"pieces": [row]}))))["pieces"][0].get("rough")
		check(rough_of.call("border_houses", true) == true and rough_of.call("border_cottages", true) == true, "a rough row of houses or cottages saves and loads")
		check(["border_houses", "border_cottages"].all(func(k: String) -> bool: return [null, false, 1, "yes", [], {}].all(func(v) -> bool: return rough_of.call(k, v) == null))
				and rough_of.call("border_wall", true) == null and rough_of.call("grass", true) == null, "...left out when off, when it is nonsense, and on anything else")
		var rs := Vector3(20, 7.5, 6)
		# (a run-down row's lamps have a number each off the same dice as everything broken: alike means all of it is)
		var lamps := func(q: int) -> Dictionary:
			var out := {}
			for e: Array in GroundBlock._build_edging("border_houses", Vector3(150, rs.y, rs.z), Color.WHITE, q, true):
				if e[0] is ArrayMesh:
					for c: Color in e[0].surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
						if int(c.a * 16.0) == 15:
							out[c.to_html()] = true
			return out
		var lamps_low: Dictionary = lamps.call(0)
		var lamps_high: Dictionary = lamps.call(2)
		check(lamps_low.size() > 2 and lamps_low.has_all(lamps_high.keys()) and lamps_high.size() == lamps_low.size(), "a rough row is broken the same way whatever the graphics (%d lamps, %d)" % [lamps_low.size(), lamps_high.size()])
		# (what is solid in them: test_edges.gd)
		var ri: int = ed.place("model:city/road_straight", Vector3(10, 0, 3))
		ed.select(ri)
		ed.size_in_meters = true
		ed._sync_inspector()
		ed._spins["size0"].value = 2.0
		check(is_equal_approx(float(ed.map["pieces"][ri]["size"][0]), 0.22222), "size 2.0 m on a road straight (9 m) gives scale 0.22222")
	else:
		check(false, "the editor opened for the Creative checks")

	# ---- the Master Crafter's blessing (Dec 23): a look of its own, wired everywhere a blessing is ----
	var Blessings = load("res://scripts/blessings.gd")
	var Projectile = load("res://scripts/projectile.gd")
	var CircuitBlock = load("res://scripts/circuit_block.gd")
	var Characters = load("res://scripts/characters.gd")
	check("circuit_block" in Blessings.names() and Characters.own_trail("TheoAngel", "angel") == "circuit_block"
			and Characters.TRAILS["angel"].any(func(t): return t[0] == "circuit_block"), "the Circuit Block is a blessing in the Wardrobe, and the Master Crafter's own")
	var style: int = Projectile.LOOKS["circuit_block"]["style"]
	check(Projectile.LOOKS.values().filter(func(l): return l["style"] == style).size() == 1 and Projectile.RIBBON_SHADER.contains("style == %d)" % style),
			"...with a ribbon no other blessing has")
	var shot = Projectile.new()
	shot.kind = "circuit_block"
	shot.visual_only = true
	main.add_child(shot)
	shot.set_physics_process(false)
	var stone: Mesh = CircuitBlock.mesh()
	check(shot.find_children("*", "MeshInstance3D", true, false).any(func(m): return m.mesh == stone), "...thrown, it is the block")
	var arrays := stone.surface_get_arrays(0)
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var facing: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var inside_out := 0
	for i in range(0, at.size(), 3):
		if (at[i + 2] - at[i]).cross(at[i + 1] - at[i]).dot(facing[i]) <= 0.0:
			inside_out += 1
	check(at.size() > 0 and at.size() / 3 <= 6000 and inside_out == 0, "...of %d triangles, every one facing out (%d don't)" % [at.size() / 3, inside_out])
	check(stone.get_aabb().size.length() < 0.36 and CircuitBlock.light_line_count() <= CircuitBlock.LIGHT_LINES,
			"...hand-sized (%s), its lines of light (%d) all fitting the shader" % [stone.get_aabb().size, CircuitBlock.light_line_count()])
	check(not CircuitBlock.BLOCK_SHADER.contains("instance uniform") and not CircuitBlock.SHAPES.contains("instance uniform"), "...no per-instance numbers in its shaders")
	shot.free()

	_synth_blessing()
	_own_blessing("arc_spark", "DjinnAngel", "res://scripts/arc_spark.gd", "ring_mesh")
	_own_blessing("singing_bolt", "Valkyrie", "res://scripts/singing_bolt.gd", "bolt_mesh")
	for e in [["overdrive_flame", "CadetDemon"], ["curse_smoke", "DjinnDemon"], ["siren_song", "Siren"]]:
		await _own_flame(e[0], e[1])

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)
