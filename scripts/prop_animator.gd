# Plays one prop's animation (prop_anims.gd says which). It sits inside the prop's visual, at the holder's
# origin, so everything here is in the prop's own space: x across, y up, +z its front. Pieces that move are
# lifted out of the model's mesh into their own MeshInstances under this node (PropAnims.islands()).
# Visual only, and local: every screen runs its own copy from the presses the host passes along.
extends Node3D

# (load(), not preload: these have all been read by the time the first prop moves, and a preload reads the whole text of each once more)
static var PropAnims: GDScript = load("res://scripts/prop_anims.gd")
const Look = preload("res://scripts/prop_anim_look.gd")
static var Sounds: GDScript:
	get:
		if Sounds == null:
			Sounds = load("res://scripts/prop_anim_sounds.gd")
		return Sounds
static var Refined: GDScript:
	get:
		if Refined == null:
			Refined = load("res://scripts/refined_models.gd")
		return Refined
static var Models: GDScript = load("res://scripts/models.gd")
static var Surfaces: GDScript = load("res://scripts/surfaces.gd")
static var Sfx: GDScript = load("res://scripts/sfx.gd")
# (Of the props' own scripts only the one that is asked for: prop_kits.gd.)
static var Kits: GDScript = load("res://scripts/prop_kits.gd")
static var BandPlayer: GDScript:
	get: return Kits.of("band_player")
static var CPP: GDScript:
	get: return Kits.of("classic_props")
static var ToolProps: GDScript:
	get: return Kits.of("tool_props")
static var MedievalProps: GDScript:
	get: return Kits.of("medieval_props")
static var Outhouse: GDScript:
	get: return Kits.of("outhouse")
static var SportsProps: GDScript:   # (Dec 21)
	get: return Kits.of("sports_props")
static var SandboxProps: GDScript:   # (Dec 22)
	get: return Kits.of("sandbox_props")
static var YardProps: GDScript:   # (Dec 22)
	get: return Kits.of("yard_props")
static var LostProps: GDScript:   # (Dec 28: its umbrellas)
	get: return Kits.of("lost_props")
static var TropicalFruit: GDScript:   # (Dec 23)
	get: return Kits.of("tropical_fruit")
static var TownProps: GDScript:   # (Dec 25)
	get: return Kits.of("town_props")
static var OfficeProps: GDScript:   # (Dec 26)
	get: return Kits.of("office_props")
static var Sandcastle: GDScript:   # (Dec 25)
	get: return Kits.of("sandcastle")
static var FlatTV: GDScript:   # (Dec 25)
	get: return Kits.of("flat_tv")
static var ElectronicsProps: GDScript:   # (Dec 26)
	get: return Kits.of("electronics_props")
static var ClockProps: GDScript:   # (Dec 26)
	get: return Kits.of("clock_props")
static var ToyProps: GDScript:   # (Dec 27)
	get: return Kits.of("toy_props")
static var HouseholdProps: GDScript:   # (Dec 27)
	get: return Kits.of("household_props")
static var PropaneProp: GDScript:   # (Dec 27)
	get: return Kits.of("propane_prop")
static var ShopKit: GDScript:   # (Dec 27)
	get: return Kits.of("coffee_props_kit")
static var CoffinDance: GDScript:   # (Dec 26)
	get: return Kits.of("coffin_dance")
static var PoolProps: GDScript:   # (Dec 24)
	get: return Kits.of("pool_props")

var id := ""
var e := {}
var holder: Node3D
var presses := 0
var placed := 0       # the state its type says it was put on the map in (prop_anims.gd)
var quiet := false    # (set_state: no sounds)
var _built := false
var _p := {}          # what each kind keeps between presses
var _orig := {}       # source MeshInstance path -> {mesh, mats, gone: {surface: {tri: true}}}
var _tw := {}         # running tweens by name
var _clock := 0.0
var _rng := RandomNumberGenerator.new()
var _drops: MultiMeshInstance3D
var _drop_v := []
var _drop_t := 0.0


func setup(type_id: String, entry: Dictionary, visual: Node3D) -> void:
	id = type_id
	e = entry
	holder = visual
	_rng.seed = hash(id)
	if e["kind"] in ["light", "lamp", "jack"]:
		_build()
		_set_lit(_default_on())
	elif e["kind"] == "frost":
		_build()


func press(n: int) -> void:
	if not _built:
		_build()
	presses = n
	var odd := n % 2 == 1
	match e["kind"]:
		"light", "jack":
			_set_lit(_default_on() != odd)
			_sound("lighter", -12.0)
		"lamp":
			_set_lit(_default_on() != odd)
			_sound("chain", -12.0)
		"lid": _lid()   # (this one, the fridge, the sofa bed, the recliner and the rocking chair: SAYS)
		"fridge": _fridge()
		"oven": _oven(odd)
		"bite": _bite()
		"hop": _hop()
		"spill": _spill(odd)
		"disarray": _disarray(odd)
		"dirty": _overlay_parts("dirty", odd)
		"blood": _overlay_parts("blood", odd)
		"squirt": _squirt()
		"scribble": _scribble()
		"unroll": _unroll()
		"burners": _burners()
		"drain": _drain()
		"cork": _cork()
		"bed": _bed(odd)
		"sofabed": _sofabed(odd)
		"recline": _recline(odd)
		"picture": _picture(n)
		"ooze": _ooze()
		"rock": _rock()
		"fuse": _fuse()
		"swarm": _swarm(odd)
		"rocket": _rocket()
		"band": _band(odd)
		"arrows": _arrows(n)
		"mixer": _mixer(odd)
		"grate": _grate()
		"frost": _frost()
		"royal": _royal()
		"storm": _storm()
		"roar": _roar()
		"poke": _poke()
		"slide": _slide()
		"roll": _roll()
		"gnash": _gnash(n)
		"rainbow": _rainbow()
		"eyes": _eyes(n)
		"squeak": _squeak(n)
		"print": _print()   # ("HP" the printer: Dec 11)
		"disco": _disco(odd)   # (Dec 13: the disco ball prop)
		"carol": _carol()   # (Dec 13: the snow angel)
		"pelt": _pelt()   # (Dec 13: the snow demon)
		"foam": _foam()   # (Dec 16: the fire extinguisher)
		"flutter", "chomp", "secret", "topple", "rattle": _shelf_act()   # (Dec 20: the bookshelves)
		"b_grill", "b_dent":   # (Dec 25: town_props.gd)
			_toggle_act(odd)
			_hum(odd)
		"b_toss": _tool_act()
		"w_lid", "w_glug", "w_rustle": _tool_act()   # (Dec 26: office_props.gd)
		"c_dance": _dance()   # (Dec 26: coffin_dance.gd)
		"p_fold":   # (real recordings, Dec 30: pressed again, what still sounds stops)
			_hush()
			_toggle_act(odd)
		"p_lounge": _toggle_act(odd)   # (Dec 24: pool_props.gd)
		LostProps.BROLLY: _toggle_act(odd)   # (Dec 28: lost_props.gd)
		"n_lid":   # (Dec 27: toy_props.gd; pressed again, the creak or the roll still sounding stops)
			_hush()
			_toggle_act(odd)
		"n_roll", "g_hiss":   # (g_hiss: propane_prop.gd)
			_hush()
			_tool_act()
		"h_closet": _two_way(odd)   # (Dec 27: household_props.gd)
		"c_crumble": _toggle_act(odd)   # (Dec 25: sandcastle.gd)
		"v_tv":   # (Dec 25: flat_tv.gd: a press is on or off, whatever is on)
			if _find_acts():
				(_p["acts"]["Body"] as Node3D).set_meta("program", placed / 2)
			_toggle_act(odd)
		"e_monitor", "e_crt", "e_tower", "e_computer", "e_laptop", "e_console", "e_arcade": _toggle_act(odd)   # (Dec 26: electronics_props.gd)
		"e_speaker", "e_boombox", "e_phone":
			_hush()
			_tool_act()
		"p_laugh":   # (Dec 29: pool_props.gd; pressed again while it laughs, it stops and laughs the other way)
			_hush()
			_tool_act()
		"w_spin", "w_vend", "w_stuck", "p_squeak", "p_wobble", "p_bounce", "p_puff", "w_tip", "t_open", "m_spin", "m_roll", "m_door", "m_wobble", "m_look", "m_whirl", "o_peek":
			# (real recordings, Dec 29 and 30: pressed again, what still sounds stops)
			_hush()
			_tool_act()
		"p_slats", "p_boing", "p_bob", "p_dance": _tool_act()
		_:
			if HouseholdProps.TOGGLES.has(e["kind"]):   # (Dec 27: household_props.gd; pressed again, what still sounds stops)
				_hush()
				_toggle_act(odd)
			elif HouseholdProps.TIME.has(e["kind"]):
				_hush()
				_tool_act()
			elif ShopKit.has(e["kind"]):   # (Dec 27: coffee_props_kit.gd; pressed again, what still sounds stops)
				_hush()
				if ShopKit.toggles(e["kind"]).is_empty():
					_tool_act()
				else:
					_toggle_act(odd)
			elif ClockProps.TIME.has(e["kind"]):
				_tool_act()   # (Dec 26: clock_props.gd)
			elif YardProps.TOGGLES.has(e["kind"]):
				if e["kind"] == "y_fold":
					_hush()
				_toggle_act(odd)   # (Dec 22: yard_props.gd)
			elif ToolProps.TIME.has(e["kind"]) or MedievalProps.TIME.has(e["kind"]) or Outhouse.TIME.has(e["kind"]) or SportsProps.TIME.has(e["kind"]) or SandboxProps.TIME.has(e["kind"]) or YardProps.TIME.has(e["kind"]) or TropicalFruit.TIME.has(e["kind"]):
				_tool_act()   # (Dec 20: tool_props.gd)


func _process(delta: float) -> void:
	_clock += delta
	if _p.has("bees") and (_p["bees"] as Node3D).visible:
		_step_bees()
	if _drops != null and _drops.visible:
		_step_drops(delta)
	if _p.get("mixing", false):
		_step_mixer()
	if _p.has("shreds") and (_p["shreds"] as Node3D).visible:
		_step_shreds(delta)
	if _p.has("queen_t"):
		_step_queen(delta)
	if _p.has("dc_spin"):
		_step_disco(delta)
	if _p.has("packets") and (_p["packets"] as Node3D).visible:
		_step_packets(delta)


# ---------- building: find and lift the pieces each kind needs ----------

func _build() -> void:
	_built = true
	var isl: Array = [] if id in _hand_built() else PropAnims.islands(id, holder)
	if Refined.has(id) and _named_parts():
		return
	match e["kind"]:
		"light": _build_light(isl)
		"lamp": _build_lamp(isl)
		"jack":
			_p["face"] = holder.find_child("Face", true, false)
			_p["lights"] = [holder.find_child("Candle", true, false)]
		"lid":
			# (a rebuilt chest or trunk has its lid as named meshes, wood and ironwork, all hung on one hinge)
			var lids := holder.find_children("*lid*", "MeshInstance3D", true, false)
			if Refined.has(id) and not lids.is_empty():
				_p["pivot"] = _pivot_for(lids, Models._to_holder(lids[0], holder).origin)
			elif e.has("node"):
				var lid: MeshInstance3D = lids[0]
				_p["pivot"] = _pivot_for([lid], Models._to_holder(lid, holder).origin)
			else:
				_build_trunk(isl)
		"fridge":
			var doors := []
			for c in holder.find_children("*door*", "MeshInstance3D", true, false):
				doors.append(_pivot_for([c], Models._to_holder(c, holder).origin))
			_p["doors"] = doors
		"oven":
			var door: MeshInstance3D = holder.find_child("oven_door", true, false)
			_p["pivot"] = _pivot_for([door], Models._to_holder(door, holder).origin)
		"bite": _build_bite(isl)
		"mixer", "grate", "frost": _build_bakery()
		"royal", "storm", "roar", "poke": _build_keepsake()
		"gnash": _build_gnash()
		"squeak": _build_squeak()
		"print": _build_print()
		"disco": _build_disco()
		"carol", "pelt": _build_snowman()
		"foam": _build_foam()
		"flutter", "chomp", "secret", "topple", "rattle": _build_shelf_act()
		"rainbow", "eyes": _build_potion()
		"slide":
			var loaves := []
			for c in holder.find_children("Bread*", "Node3D", true, false):
				if not is_ancestor_of(c):
					loaves.append([c, (c as Node3D).transform])
			_p["loaves"] = loaves
		"roll":
			var pin := []
			for c in holder.find_children("Pin*", "Node3D", true, false):
				if not is_ancestor_of(c):
					pin.append([c, (c as Node3D).transform, String(c.name).begins_with("PinBarrel")])
			_p["pin"] = pin
		"hop":
			var picks := []
			for d in isl:
				if not e.has("pick") or _near_any(d["col"], e["pick"]):
					picks.append(d)
			_p["parts"] = _lift_each(picks)
		"spill", "disarray":
			var picks := []
			for d in isl:
				if d["box"].position.y >= float(e.get("min_y", -1.0)) - 0.01:
					picks.append(d)
			_p["parts"] = _lift_each(picks)
			_p["boxes"] = picks.map(func(d): return d["box"])
		"dirty":
			var picks := []
			for d in isl:
				var c: Color = d["col"]
				if d["box"].position.y >= float(e["min_y"]) and c.s < 0.15 and c.v > 0.5:
					picks.append(d)
			_p["parts"] = _lift_each(picks)
		"blood":
			var h := _height(isl)
			var cut := []
			for d in isl:
				for tr in PropAnims.triangles(holder, d):
					if tr["c"].y > h * 0.36:
						cut.append([d, tr["t"]])
			_p["parts"] = [_lift_tris(cut, "blade")]
		"cork":
			var h := _height(isl)
			var body := Color(0, 0, 0, 0)
			var tris := []
			for d in isl:
				tris.append_array(PropAnims.triangles(holder, d).map(func(tr): tr["isl"] = d; return tr))
			for tr in tris:
				if tr["c"].y < h * 0.6:
					body += tr["col"]
			body /= maxf(body.a, 1.0)
			var cut := []
			for tr in tris:
				var col: Color = tr["col"]
				if tr["c"].y > h * 0.8 and absf(col.r - body.r) + absf(col.g - body.g) + absf(col.b - body.b) > 0.25:
					cut.append([tr["isl"], tr["t"]])
			_p["cork"] = _lift_tris(cut, "cork") if not cut.is_empty() else null
		"bed":
			var pil := []
			var blk := []
			for d in isl:
				if PropAnims.colour_near(d["col"], e["pillow"], 0.03):
					pil.append(d)
				elif PropAnims.colour_near(d["col"], e["blanket"], 0.03):
					blk.append(d)
			_p["pillows"] = _lift_each(pil)
			_p["blankets"] = _lift_each(blk)
			var pc := Vector3.ZERO
			for d in pil:
				pc += d["box"].get_center()
			_p["foot"] = -signf(pc.z) if pc.z != 0.0 else 1.0
		"sofabed":
			var seat := []
			for d in isl:
				if PropAnims.colour_near(d["col"], Color("f89f49")):
					seat.append(d)
			_p["seat"] = _lift_each(seat)
		"scribble", "picture", "squirt", "unroll", "burners", "drain":
			_p["isl"] = isl


# Refined furniture (refined_furniture.gd) names the parts its animation moves, so they're taken as they are
# (moved under the animator, in holder space) instead of being found as triangle islands by colour.
func _named_parts() -> bool:
	var take := func(pattern: String) -> Array:
		var out := []
		for c in holder.find_children(pattern, "MeshInstance3D", true, false):
			var mi: MeshInstance3D = c
			if mi.get_parent() == self:
				continue
			var xf: Transform3D = Models._to_holder(mi, holder)
			mi.get_parent().remove_child(mi)
			add_child(mi)
			mi.transform = xf
			mi.set_meta("box", xf * mi.get_aabb())
			mi.set_meta("col", Color(0.6, 0.6, 0.6))
			out.append(mi)
		return out
	match e["kind"]:
		"bed":
			_p["pillows"] = take.call("Pillow*")
			_p["blankets"] = take.call("Blanket*")
			var pc := Vector3.ZERO
			for mi in _p["pillows"]:
				pc += (mi.get_meta("box") as AABB).get_center()
			_p["foot"] = -signf(pc.z) if pc.z != 0.0 else 1.0
		"sofabed":
			_p["seat"] = take.call("Seat*")
		"recline":
			pass
		# the rebuilt kitchen set (refined_kitchen.gd): plates in the rack, things on the prep table, dirty dishes
		"hop":
			var plates: Array = take.call("Plate*")
			if plates.is_empty():
				return false
			_p["parts"] = plates
			_p["stack"] = e.get("stack", false)
		"disarray", "spill":
			var items: Array = take.call("Item*")
			if items.is_empty():
				return false
			_p["parts"] = items
			_p["boxes"] = items.map(func(mi): return mi.get_meta("box"))
		"dirty":
			var dishes: Array = take.call("Dish*")
			if dishes.is_empty():
				return false
			_p["parts"] = dishes
		"lamp":
			var shade: Array = take.call("LampShade")
			var bulb: Array = take.call("LampBulb")
			if shade.is_empty() or bulb.is_empty():
				return false
			_p["shade"] = shade[0]
			_p["bulb"] = bulb[0]
			(bulb[0] as MeshInstance3D).set_meta("own_mat", (bulb[0] as MeshInstance3D).material_override)
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.82, 0.55)
			l.light_energy = 0.9
			l.omni_range = 5.0
			l.position = ((bulb[0] as MeshInstance3D).get_meta("box") as AABB).get_center()
			add_child(l)
			_p["lights"] = [l]
		"picture":
			var pic := holder.find_child("Picture", true, false) as MeshInstance3D
			if pic == null:
				return false
			var xf: Transform3D = Models._to_holder(pic, holder)
			# The painting is flat, facing its frame's front, but a standing frame leans back: take the plane
			# from the painting's own triangles, not from its upright bounding box (Ted, Nov 29: on the standing
			# frames only the top half of the picture changed, the rest was behind the leaning canvas).
			var verts := pic.mesh.get_faces()
			if verts.size() < 3:
				return false
			var front := (xf.basis * (verts[1] - verts[0]).cross(verts[2] - verts[0])).normalized()
			if front.dot(xf.basis * Vector3.BACK) < 0.0:
				front = -front
			var u := xf.basis.x.normalized()
			u = (u - front * u.dot(front)).normalized()
			var w := front.cross(u).normalized()
			var lo := Vector2(INF, INF)
			var hi := Vector2(-INF, -INF)
			var depth := 0.0
			for p in verts:
				var q: Vector3 = xf * p
				var uv := Vector2(q.dot(u), q.dot(w))
				lo = Vector2(minf(lo.x, uv.x), minf(lo.y, uv.y))
				hi = Vector2(maxf(hi.x, uv.x), maxf(hi.y, uv.y))
				depth = q.dot(front)
			var mid := (lo + hi) * 0.5
			_p["page"] = [u * mid.x + w * mid.y + front * depth, front, hi - lo, u, w]
			_p["isl"] = []
		_:
			return false
	return true


func _hand_built() -> Array:
	if id.begins_with("bookshelf_") or id.begins_with("bookcase_"):
		return [id]   # (bookshelves.gd: the moving books are nodes of their own)
	if id.begins_with("tool_"):
		return [id]   # (tool_props.gd: the same)
	if id.begins_with("med_") and e["kind"] != "light":
		return [id]   # (medieval_props.gd: the same; the candle stand is a light)
	if id.begins_with(Outhouse.PROP):
		return [id]   # (outhouse.gd: the same)
	if TownProps.has(id) or Sandcastle.has(id) or FlatTV.has(id) or ElectronicsProps.has(id) or ClockProps.has(id) or OfficeProps.has(id) or ToyProps.has(id) or HouseholdProps.has(id) or ShopKit.has(id):
		return [id]   # (town_props.gd, sandcastle.gd, flat_tv.gd: the same, Dec 25; electronics_props.gd, clock_props.gd, office_props.gd: Dec 26)
	if PropaneProp.has(id) or LostProps.has(id):
		return [id]   # (propane_prop.gd: the same, Dec 27; lost_props.gd: Dec 28)
	if id.begins_with("sport_"):
		return [id]   # (sports_props.gd: the same, Dec 21)
	if SandboxProps.act(id) != "" or YardProps.has(id) or id.begins_with("fruit_"):
		return [id]   # (sandbox_props.gd, yard_props.gd: the same, Dec 22)
	if id.begins_with("pool_"):
		return [id]   # (pool_props.gd: the same, Dec 24)
	if id == "sarge_penguin" or id == "printer_hp":
		return [id]   # (penguin_prop.gd: named parts, nothing to cut into islands)
	if id.begins_with("rocket_") or e["kind"] == "band" or id.begins_with("potion_"):
		return [id]
	if Refined.has(id):
		if id.begins_with("restaurant/") or id.begins_with("dungeon/"):
			return []   # (the rebuilt kitchen and dungeon sets are cut into islands like the KayKit ones)
		return [id]   # (rebuilt in code: its flames are marked, refined_models.gd)
	return ["stand_mixer", "cheese_grater", "bakery_baguette", "bakery_rolling_pin", "cakie", "honey_pot", "server_rack", "pteranodon_jessique", "pteranodon_father_sky", "pokey_cactus", "medieval/target", "lamp", "pickle", "rocking_chair", "tnt_crate", "dynamite_bundle", "powder_keg",
			"jack_o_lantern_grin", "jack_o_lantern_scary", "jack_o_lantern_goofy", "evil_pot_gnasher",
			"party_disco_ball", "snowman_angel", "snowman_demon", "fire_extinguisher"]   # (Dec 13: whole parts, no islands to find)


func _height(isl: Array) -> float:
	var h := 0.0
	for d in isl:
		h = maxf(h, d["box"].end.y)
	return h


func _near_any(c: Color, list: Array) -> bool:
	for x in list:
		if PropAnims.colour_near(c, x):
			return true
	return false


# The material each surface of a MeshInstance really draws with.
func _mats(mi: MeshInstance3D) -> Array:
	var out := []
	for si in mi.mesh.get_surface_count():
		var m := mi.get_surface_override_material(si)
		if mi.material_override != null:
			m = mi.material_override   # (models built in code wear one material over the whole mesh)
		out.append(m if m != null else mi.mesh.surface_get_material(si))
	return out


# Lift these triangles ([island, triangle number] pairs, all from one model) out into one new MeshInstance,
# and take them out of the model's own mesh.
func _lift_tris(pairs: Array, tag: String) -> MeshInstance3D:
	var by_mi := {}
	for pr in pairs:
		var d: Dictionary = pr[0]
		var path: NodePath = d["mi"]
		if not by_mi.has(path):
			by_mi[path] = {}
		if not by_mi[path].has(d["s"]):
			by_mi[path][d["s"]] = PackedInt32Array()
		by_mi[path][d["s"]].append(pr[1])
	var part: MeshInstance3D = null
	for path in by_mi:
		var src: MeshInstance3D = holder.get_node(path)
		var o := _original(src, path)
		var mesh: ArrayMesh = PropAnims.sub_mesh(o["mesh"], by_mi[path], o["mats"], "%s|%s|%s|%d" % [id, path, tag, hash(str(by_mi[path]))])
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_overlay = src.material_overlay
		for prm in ["seed", "look"]:
			var v = src.get_instance_shader_parameter(prm)
			if v != null:
				mi.set_instance_shader_parameter(prm, v)
		mi.transform = Models._to_holder(src, holder)
		if part == null:
			part = mi
			add_child(mi)
		else:
			part.add_child(mi)
			mi.transform = part.transform.affine_inverse() * mi.transform
		for s in by_mi[path]:
			for t in by_mi[path][s]:
				o["gone"][s] = o["gone"].get(s, {})
				o["gone"][s][t] = true
		_trim(src, path)
	return part


func _lift_each(list: Array) -> Array:
	var out := []
	for d in list:
		var pairs := []
		for t in d["tris"]:
			pairs.append([d, t])
		var mi := _lift_tris(pairs, "isl%d" % hash(d["box"]))
		mi.set_meta("box", d["box"])
		mi.set_meta("col", d["col"])
		out.append(mi)
	return out


func _original(src: MeshInstance3D, path: NodePath) -> Dictionary:
	if not _orig.has(path):
		_orig[path] = {"mesh": src.mesh, "mats": _mats(src), "gone": {}}
	return _orig[path]


# The model's own mesh, without the lifted triangles.
func _trim(src: MeshInstance3D, path: NodePath) -> void:
	var o: Dictionary = _orig[path]
	var keep := {}
	var src_mesh: ArrayMesh = o["mesh"]
	for si in src_mesh.get_surface_count():
		var n := src_mesh.surface_get_array_index_len(si) / 3 if src_mesh.surface_get_array_index_len(si) > 0 else src_mesh.surface_get_array_len(si) / 3
		var k := PackedInt32Array()
		var gone: Dictionary = o["gone"].get(si, {})
		for t in n:
			if not gone.has(t):
				k.append(t)
		keep[si] = k
	var key := "%s|%s|rest|%d" % [id, path, hash(str(o["gone"]))]
	src.mesh = PropAnims.sub_mesh(src_mesh, keep, o["mats"], key)
	for si in src.mesh.get_surface_count():
		src.set_surface_override_material(si, null)


# A hinge: a Node3D here at `at`, with these pieces moved under it (so turning it swings them about `at`).
func _pivot_for(parts: Array, at: Vector3) -> Node3D:
	var pv := Node3D.new()
	pv.position = at
	add_child(pv)
	for p in parts:
		var mi := p as Node3D
		var xf: Transform3D = Models._to_holder(mi, holder) if mi.get_parent() != self else mi.transform
		mi.get_parent().remove_child(mi)
		pv.add_child(mi)
		mi.transform = pv.transform.affine_inverse() * xf
	return pv


func _tween(key: String) -> Tween:
	if _tw.has(key) and _tw[key].is_valid():
		_tw[key].kill()
	var t := create_tween() if not quiet else (Engine.get_main_loop() as SceneTree).create_tween()   # (bound to nothing till `arrive`: one that is needn't be in the world for that)
	_tw[key] = t
	return t


# Put in a state (prop_anims.gd set_state): what was on its way there is there. Nothing moves by itself as it comes into the world, a disguise as little as
# the real thing beside it, and one kept on the disk is kept as it ends up (finished_pieces.gd: a tween can't be).
func arrive() -> void:
	for key: String in _tw.keys():
		var t: Tween = _tw[key]
		if not t.is_valid():
			continue
		if t.get_loops_left() < 0:
			t.bind_node(self)   # (one that goes round and round)
		else:
			t.custom_step(60.0)
			t.kill()


static var ear: Callable   # (tests/twin_probe.gd: told of every sound, on games that have none)


func _sound(sound_name: String, db := -8.0, at := Vector3.ZERO) -> void:
	if ear.is_valid() and not quiet:
		ear.call(self, sound_name, db)
	if quiet or not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var asp := AudioStreamPlayer3D.new()
	Sfx.put(asp, Sounds.get_sound(sound_name))
	asp.volume_db = db
	asp.unit_size = 5.0
	asp.max_distance = 45.0
	asp.position = at
	add_child(asp)
	asp.finished.connect(asp.queue_free)
	asp.play()


# What the acts further down say that have no kit with a list of its own: [when, sound, dB], or two such lists for one that stays as it is left
# (out, back). Real recordings (Dec 30); pressed again, what still sounds stops.
const SAYS := {
	"lid": [[0.0, "n_creak", -6.1], [1.36, "n_shut", -4.1]],
	"fridge": [[0.0, "fridge_opens", -9.0], [2.15, "fridge_shut", -5.0]],
	"sofabed": [[[0.0, "sofabed_out", -9.0]], [[0.0, "sofabed_in", -9.0]]],
	"recline": [[[0.0, "recliner_up", -9.0]], [[0.0, "recliner_down", -9.0]]],
	"rock": [[0.02, "rocker_a", -5.0], [0.80, "rocker_b", -9.0], [1.40, "rocker_c", -5.0], [2.22, "rocker_d", -9.0]],
}


func _say(rows: Array) -> void:
	_hush()
	if quiet:
		return
	var t := _tween("say")
	var at := 0.0
	for r: Array in rows:
		if r[0] <= 0.0:
			_sound(r[1], r[2])
			continue
		t.tween_interval(r[0] - at)
		t.tween_callback(_sound.bind(r[1], r[2]))
		at = r[0]
	if at == 0.0:
		t.kill()   # (nothing left to wait for)


# A tune starts over when E is pressed again: the one still playing stops (Dec 26, electronics_props.gd).
func _hush() -> void:
	for c in get_children():
		if c is AudioStreamPlayer3D:
			(c as AudioStreamPlayer3D).stop()
			c.queue_free()


# ---------- lights ----------

# Everything starts out (Ted, Nov 26: "defaults to off for things like candles and lights"); a prop placed on a
# map can start lit (its "state").
func _default_on() -> bool:
	return false


static func _is_flame(c: Color) -> bool:
	return c.r > 0.85 and c.g > 0.5 and c.g < 0.85 and c.b < 0.45


func _build_light(isl: Array) -> void:
	var natives := []
	var wicks := []
	for d in isl:
		var b: AABB = d["box"]
		if _is_flame(d["col"]) and b.size.y < 0.4:
			natives.append(d)
		elif d["tris"].size() <= 14 and d["col"].v < 0.45 and b.size.y < 0.16 and b.size.x < 0.1:
			wicks.append(d)
	_p["natives"] = _lift_each(natives)
	var spots := []
	var marked := false
	for n in [holder] + holder.find_children("*", "Node3D", true, false):
		if n.has_meta("flame_spots"):
			marked = true
	# (a model that says where its flames go is not searched for bare wicks: on the rebuilt dungeon table the
	# teeth of the keys beside the candle passed for four of them)
	if natives.is_empty() and not marked:
		for d in wicks:
			spots.append([d["top"], 1.0])
	for n in [holder] + holder.find_children("*", "Node3D", true, false):
		if n.has_meta("flame_spots"):
			var xf: Transform3D = Models._to_holder(n, holder) if n != holder else Transform3D.IDENTITY
			for sp in n.get_meta("flame_spots"):
				spots.append([xf * (sp as Vector3), float(n.get_meta("flame_size", 1.0))])   # (a torch's flame is a big one)
	if not marked:
		for a in e.get("at", []):
			spots.append([a, float(e.get("flame", 1.0))])
	# (a model with flames of its own, meshes marked "own_flame" (the lanterns: lanterns.gd), shows and hides
	# those instead of getting flame cards; and parts marked "lit_mat" / "unlit_mat" (a lantern's glass and
	# candle) swap material as it's lit and put out)
	var flames := []
	var swaps := []
	for n in holder.find_children("*", "MeshInstance3D", true, false):
		if n.has_meta("own_flame"):
			flames.append(n)
		if n.has_meta("lit_mat"):
			swaps.append(n)
	_p["swaps"] = swaps
	var own := not flames.is_empty()
	var sum := Vector3.ZERO
	for s in spots:
		if not own:
			var f := Look.flame(s[1], float(flames.size()) * 1.7 + float(hash(id) % 100))
			f.position = s[0]
			add_child(f)
			flames.append(f)
		sum += s[0]
	for n in _p["natives"]:
		sum += (n as Node3D).position + (n.get_meta("box") as AABB).get_center()
	_p["flames"] = flames
	var lights := []
	for l in holder.find_children("*", "OmniLight3D", true, false):
		lights.append(l.get_parent() if l.get_parent() != holder else l)
	if lights.is_empty() and (spots.size() + natives.size()) > 0:
		_p["light_at"] = sum / float(spots.size() + natives.size()) + Vector3.UP * 0.1   # (made when first lit)
	_p["lights"] = lights


func _build_lamp(isl: Array) -> void:
	if e.get("classic", false):
		for c in holder.find_children("*", "MeshInstance3D", true, false):
			var m := (c as MeshInstance3D).material_override as StandardMaterial3D
			if m != null and m.emission_enabled:
				_p["shade_mat"] = m
		_p["lights"] = []   # (just the glowing shade: practice maps scatter lots of these)
		return
	var pale := []
	for d in isl:
		if d["col"].v > 0.75 and d["col"].s < 0.2:
			pale.append(d)
	pale.sort_custom(func(a, b): return a["box"].get_volume() > b["box"].get_volume())
	var parts := _lift_each(pale.slice(0, 2))
	_p["shade"] = parts[0] if parts.size() > 0 else null
	_p["bulb"] = parts[1] if parts.size() > 1 else null
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.82, 0.55)
	l.light_energy = 0.9
	l.omni_range = 5.0
	l.position = (pale[1]["box"] as AABB).get_center() if pale.size() > 1 else Vector3(0.0, _height(isl) * 0.8, 0.0)
	add_child(l)
	_p["lights"] = [l]


static var _bulb_mat: StandardMaterial3D


func _set_lit(on: bool) -> void:
	_p["on"] = on
	if on and _p.has("light_at") and (_p["lights"] as Array).is_empty():
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.4)
		l.light_energy = 0.7
		l.omni_range = 4.0
		l.position = _p["light_at"]
		add_child(l)
		_p["lights"].append(l)
	for n in _p.get("natives", []):
		n.visible = on
	for f in _p.get("flames", []):
		f.visible = on
	for sw in _p.get("swaps", []):
		(sw as GeometryInstance3D).material_override = sw.get_meta("lit_mat" if on else "unlit_mat")
	for l in _p.get("lights", []):
		if l != null:
			l.visible = on
	if _p.has("shade_mat"):
		(_p["shade_mat"] as StandardMaterial3D).emission_enabled = on
	if _p.get("shade") != null:
		(_p["shade"] as MeshInstance3D).material_overlay = Look.shader_mat("glow") if on else null
	if _p.get("bulb") != null:
		if _bulb_mat == null:
			_bulb_mat = StandardMaterial3D.new()
			_bulb_mat.albedo_color = Color(1.0, 0.95, 0.8)
			_bulb_mat.emission_enabled = true
			_bulb_mat.emission = Color(1.0, 0.85, 0.55)
			_bulb_mat.emission_energy_multiplier = 2.5
		var bm := _p["bulb"] as MeshInstance3D
		bm.material_override = _bulb_mat if on else bm.get_meta("own_mat", null)
	if _p.get("face") != null:
		(_p["face"] as GeometryInstance3D).set_instance_shader_parameter("lit", 1.0 if on else 0.0)


# ---------- lids and doors ----------

# A trunk is one closed box (its sides run right up to the top), so it can't just be cut in two. While it's
# open it's drawn as two copies of itself: below the seam (the box, hollow, its inside shaded) and above it
# (the lid, swinging up from the back edge). Closed again, it's the ordinary model.
const CLIP := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float cut = 0.0;
uniform float keep_above = 1.0;
varying float my;
void vertex() { my = VERTEX.y; }
void fragment() {
	if ((my - cut) * (keep_above * 2.0 - 1.0) < 0.0) discard;
	ALBEDO = texture(tex, UV).rgb * (FRONT_FACING ? 1.0 : 0.35);
	ROUGHNESS = 0.8;
}
"""
static var _clip_shader: Shader


func _clip_mat(tex: Texture2D, cut: float, above: bool) -> ShaderMaterial:
	if _clip_shader == null:
		_clip_shader = load("res://scripts/shader_ahead.gd").of(CLIP)
	var m := ShaderMaterial.new()
	m.shader = _clip_shader
	m.set_shader_parameter("tex", tex)
	m.set_shader_parameter("cut", cut)
	m.set_shader_parameter("keep_above", 1.0 if above else 0.0)
	return m


func _build_trunk(isl: Array) -> void:
	var src: MeshInstance3D = holder.get_node(isl[0]["mi"])
	var xf: Transform3D = Models._to_holder(src, holder)
	var box: AABB = isl[0]["box"]
	for d in isl:
		box = box.merge(d["box"])
	var seam: float = box.size.y * float(e["seam"]) + box.position.y
	var local_cut: float = (xf.affine_inverse() * Vector3(0.0, seam, 0.0)).y
	var smat := src.mesh.surface_get_material(0) as StandardMaterial3D
	var tex: Texture2D = smat.albedo_texture if smat != null else null
	var lid := MeshInstance3D.new()
	lid.mesh = src.mesh
	lid.material_override = _clip_mat(tex, local_cut, true)
	lid.transform = xf
	add_child(lid)
	_p["pivot"] = _pivot_for([lid], Vector3(0.0, seam, box.position.z))
	_p["pivot"].visible = false
	_p["src"] = src
	_p["base_mat"] = _clip_mat(tex, local_cut, false)
	# the shadowy inside
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.09, 0.06, 0.04)
	_p["inside"] = _box_mesh(Vector3(box.size.x * 0.9, 0.01, box.size.z * 0.86), dark,
			Vector3(box.get_center().x, seam - box.size.y * 0.12, box.get_center().z), self)
	_p["inside"].visible = false


func _lid() -> void:
	var pv: Node3D = _p["pivot"]
	var t := _tween("lid")
	if _p.has("src"):
		_trunk_open(true)
	t.tween_property(pv, "rotation:x", -0.85, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)   # (Dec 13: far enough to see the empty inside)
	t.tween_interval(0.8)
	t.tween_property(pv, "rotation:x", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_say(SAYS["lid"])
	if _p.has("src"):
		t.tween_callback(_trunk_open.bind(false))


func _trunk_open(open: bool) -> void:
	var src: MeshInstance3D = _p["src"]
	if open and not _p.has("own_overlay"):
		_p["own_overlay"] = src.material_overlay
	src.material_override = _p["base_mat"] if open else null
	src.material_overlay = null if open else _p.get("own_overlay")
	(_p["pivot"] as Node3D).visible = open
	(_p["inside"] as Node3D).visible = open


func _fridge() -> void:
	var t := _tween("doors")
	var doors: Array = _p["doors"]
	var swing := func(k: float):
		for pv in doors:
			pv.rotation.y = k
	t.tween_method(swing, 0.0, 1.25, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_interval(1.5)
	t.tween_method(swing, 1.25, 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_say(SAYS["fridge"])
	# a little food tumbles out
	var foods := ["restaurant/food_ingredient_tomato", "restaurant/food_ingredient_carrot", "restaurant/food_ingredient_cheese",
			"restaurant/food_ingredient_onion"]
	for k in 2:
		var f: Node3D = Models.instance(foods[(presses + k) % foods.size()])
		f.scale = Vector3.ONE * 0.6
		f.position = Vector3(-0.15 + 0.25 * k, 0.9 + 0.3 * k, -0.04)
		add_child(f)
		var land := Vector3(-0.35 + 0.55 * k + _rng.randf_range(-0.1, 0.1), 0.0, 0.85 + _rng.randf_range(0.0, 0.4))
		var ft := create_tween()
		ft.tween_interval(0.25 + 0.12 * k)
		ft.tween_property(f, "position", land, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		ft.parallel().tween_property(f, "rotation", Vector3(_rng.randf_range(-1.5, 1.5), _rng.randf_range(-3, 3), 0.0), 0.45)
		ft.tween_callback(_sound.bind("thump", -14.0, land))
		ft.tween_interval(2.5)
		ft.tween_property(f, "scale", Vector3.ONE * 0.01, 0.3)
		ft.tween_callback(f.queue_free)


func _oven(open: bool) -> void:
	var pv: Node3D = _p["pivot"]
	var t := _tween("oven")
	t.tween_property(pv, "rotation:x", 1.35 if open else 0.0, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if open else Tween.EASE_IN)
	if open:
		_sound("ding", -10.0)


# ---------- food ----------

func _build_bite(isl: Array) -> void:
	var food := []
	for d in isl:
		var b: AABB = d["box"]
		var c: Color = d["col"]
		if b.position.y < float(e.get("min_y", -1.0)) or b.size.y > float(e.get("max_h", 0.7)):
			continue
		if not e.get("dull", false) and c.s < 0.3:
			continue
		food.append(d)
	var tris := []
	var per := []
	for d in food:
		per.append(PropAnims.triangles(holder, d))   # (before lifting: triangle numbers are the model's own)
	for i in food.size():
		var parts := _lift_each([food[i]])
		for tr in per[i]:
			tr["part"] = parts[0]
			tris.append(tr)
	_p["tris"] = tris
	_p["bites"] = []
	_p["caps"] = []
	var c := Vector3.ZERO
	for tr in tris:
		c += tr["c"]
	_p["centre"] = c / maxf(tris.size(), 1)


const BITE_DIRS := [Vector3(0.0, 1.0, 0.7), Vector3(-0.9, 0.8, 0.2), Vector3(0.9, 0.8, 0.2), Vector3(0.0, 0.9, -0.8),
		Vector3(0.6, 1.0, 0.6)]


func _bite() -> void:
	var tris: Array = _p["tris"]
	if tris.is_empty():
		return
	var bites: Array = _p["bites"]
	if bites.size() >= BITE_DIRS.size():
		_regrow()
		bites = _p["bites"]
	var r := float(e.get("r", 0.1))
	var dir: Vector3 = BITE_DIRS[bites.size()].normalized()
	var best := Vector3.ZERO
	var best_d := -INF
	for tr in tris:
		for v in tr["v"]:
			var far := false
			for b in bites:
				if v.distance_to(b) < r * 1.2:
					far = true
			var dd: float = (v - _p["centre"]).dot(dir)
			if not far and dd > best_d:
				best_d = dd
				best = v
	bites.append(best)
	# rebuild each bitten piece without the triangles inside the bite
	var by_part := {}
	var removed_col := Color(0, 0, 0, 0)
	for tr in tris:
		var inside := false
		for b in bites:
			if (tr["c"] as Vector3).distance_to(b) < r * 0.95:
				inside = true
		if not by_part.has(tr["part"]):
			by_part[tr["part"]] = []
		if not inside:
			by_part[tr["part"]].append(tr)
		elif (tr["c"] as Vector3).distance_to(best) < r:
			removed_col += tr["col"]
	for part in by_part:
		_rebuild_part(part, by_part[part])
	var flesh: Color = (removed_col / maxf(removed_col.a, 1.0)) if removed_col.a > 0.0 else Color(0.8, 0.5, 0.4)
	flesh = flesh.lerp(Color(0.92, 0.66, 0.52), 0.35)
	var out := (best - (_p["centre"] as Vector3)).normalized()
	var cap := Look.bite_cap(r * 0.92, out, flesh)
	cap.position = best
	add_child(cap)
	_p["caps"].append(cap)
	_sound("gag" if e.get("gag", false) else "chew", -10.0)
	var t := _tween("regrow")
	t.tween_interval(3.5)
	t.tween_callback(_regrow)


# A bitten piece keeps only these triangles (cached: the bites always land in the same places).
func _rebuild_part(part: MeshInstance3D, keep_tris: Array) -> void:
	if not part.has_meta("full"):
		part.set_meta("full", part.mesh)
	var full: ArrayMesh = part.get_meta("full")
	var k := PackedInt32Array()
	var lookup := {}
	for tr in keep_tris:
		lookup[tr["t"]] = true
	# the part's mesh holds exactly its island's triangles, in order: map island triangle numbers to its own
	var own: Array = part.get_meta("tri_list", [])
	if own.is_empty():
		for tr in _p["tris"]:
			if tr["part"] == part:
				own.append(tr["t"])
		part.set_meta("tri_list", own)
	for i in own.size():
		if lookup.has(own[i]):
			k.append(i)
	part.mesh = PropAnims.sub_mesh(full, {0: k}, [full.surface_get_material(0)], "%s|bite|%d|%d" % [id, part.get_index(), hash(str(k))])


func _regrow() -> void:
	for cap in _p.get("caps", []):
		if is_instance_valid(cap):
			cap.queue_free()
	_p["caps"] = []
	_p["bites"] = []
	for c in get_children():
		if c is MeshInstance3D and c.has_meta("full"):
			c.mesh = c.get_meta("full")


# ---------- dishes, coins, clutter ----------

func _hop() -> void:
	var parts: Array = _p["parts"]
	for i in parts.size():
		var mi: Node3D = parts[i]
		if not mi.has_meta("home"):
			mi.set_meta("home", mi.transform)
		var home: Transform3D = mi.get_meta("home")
		var t := _tween("hop%d" % i)
		if _p.get("stack", false):
			# (Dec 15: plates nested in a stack fan up together, each higher one a little higher, so none passes
			# through the one over it; only a slight tilt)
			var rank := 0
			for o: Node3D in parts:
				if o != mi and (o.get_meta("box") as AABB).position.y < (mi.get_meta("box") as AABB).position.y:
					rank += 1
			t.tween_property(mi, "position:y", home.origin.y + 0.04 + 0.035 * rank, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(mi, "rotation:z", mi.rotation.z + _rng.randf_range(-0.03, 0.03), 0.12)
			t.tween_property(mi, "transform", home, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			continue
		t.tween_interval(0.05 * i)
		t.tween_property(mi, "position:y", home.origin.y + 0.07 + 0.02 * (i % 2), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(mi, "rotation:z", mi.rotation.z + _rng.randf_range(-0.08, 0.08), 0.12)
		t.tween_property(mi, "transform", home, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_sound("clatter", -11.0)


func _spill(spill: bool) -> void:
	var parts: Array = _p["parts"]
	var centre := Vector3.ZERO
	for mi in parts:
		centre += (mi.get_meta("box") as AABB).get_center()
	centre /= maxf(parts.size(), 1)
	for i in parts.size():
		var mi: Node3D = parts[i]
		if not mi.has_meta("home"):
			mi.set_meta("home", mi.transform)
		var home: Transform3D = mi.get_meta("home")
		var box: AABB = mi.get_meta("box")
		var out := Vector3(box.get_center().x - centre.x, 0.0, box.get_center().z - centre.z)
		out = out.normalized() if out.length() > 0.02 else Vector3(cos(i * 2.4), 0.0, sin(i * 2.4))
		var edge := Vector3(box.get_center().x, box.position.y, box.get_center().z) + out * minf(box.size.x, box.size.z) * 0.5
		var axis := out.cross(Vector3.UP).normalized()
		var on_table := box.position.y > 0.5   # (on a table they lean over and spill there, not off the edge)
		var ang := 0.0
		if spill:
			ang = -(0.35 + 0.25 * _rng.randf()) if on_table else -(1.35 + 0.25 * _rng.randf())
		var t := _tween("spill%d" % i)
		var from_t: Transform3D = mi.transform
		var target := Transform3D(Basis(axis, ang), Vector3.ZERO)
		target = Transform3D(Basis.IDENTITY, edge) * target * Transform3D(Basis.IDENTITY, -edge) * home
		if spill and not on_table:
			target.origin += out * 0.08 * float(i % 3)
		t.tween_interval(0.06 * i if spill else 0.0)
		t.tween_method(func(k: float): mi.transform = from_t.interpolate_with(target, k), 0.0, 1.0, 0.45 if spill else 0.35) \
				.set_trans(Tween.TRANS_BOUNCE if spill else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# loose coins skittering out
	for c in _p.get("loose", []):
		if is_instance_valid(c):
			c.queue_free()
	_p["loose"] = []
	if spill:
		var floor_y := (parts[0].get_meta("box") as AABB).position.y if not parts.is_empty() else 0.0
		var reach := 0.3 if floor_y > 0.5 else 0.7
		var coin_mesh := CylinderMesh.new()
		coin_mesh.top_radius = 0.055
		coin_mesh.bottom_radius = 0.055
		coin_mesh.height = 0.016
		coin_mesh.radial_segments = 10
		coin_mesh.rings = 1
		var gold := StandardMaterial3D.new()
		gold.albedo_color = Color(1.0, 0.72, 0.25)
		gold.metallic = 0.9
		gold.roughness = 0.3
		for k in 7:
			var c := MeshInstance3D.new()
			c.mesh = coin_mesh
			c.material_override = gold
			c.position = centre + Vector3(0.0, 0.2, 0.0)
			add_child(c)
			_p["loose"].append(c)
			var a := k * 0.9 + _rng.randf()
			var land := Vector3(centre.x + cos(a) * reach * _rng.randf_range(0.5, 1.0), floor_y + 0.008, centre.z + sin(a) * reach * _rng.randf_range(0.5, 1.0))
			var t := _tween("coin%d" % k)
			t.tween_property(c, "position", land, 0.4 + 0.05 * k).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(c, "rotation", Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf() * TAU, _rng.randf_range(-0.2, 0.2)), 0.4)
	_sound("coins_spill", -5.0)


func _disarray(messy: bool) -> void:
	var parts: Array = _p["parts"]
	for i in parts.size():
		var mi: Node3D = parts[i]
		if not mi.has_meta("home"):
			mi.set_meta("home", mi.transform)
		var home: Transform3D = mi.get_meta("home")
		var box: AABB = mi.get_meta("box")
		var base := Vector3(box.get_center().x, box.position.y, box.get_center().z)
		var target := home
		if messy:
			var topple := i % 3 == 0 and box.size.y > 0.15
			var axis := Vector3(_rng.randf_range(-1, 1), 0.0, _rng.randf_range(-1, 1)).normalized()
			var ang := (1.45 if topple else _rng.randf_range(0.2, 0.55)) * (1.0 if _rng.randf() < 0.5 else -1.0)
			var lift := box.size.y * 0.35 if topple else 0.0
			target = Transform3D(Basis(axis, ang), base + Vector3(_rng.randf_range(-0.12, 0.12), -lift + minf(box.size.x, box.size.z) * 0.5 * float(topple), _rng.randf_range(-0.12, 0.12))) \
					* Transform3D(Basis.IDENTITY, -base) * home
			target = target.rotated_local(Vector3.UP, _rng.randf_range(-0.6, 0.6))
		var from_t: Transform3D = mi.transform
		var t := _tween("mess%d" % i)
		t.tween_interval(0.04 * i)
		t.tween_method(func(k: float): mi.transform = from_t.interpolate_with(target, k), 0.0, 1.0, 0.35) \
				.set_trans(Tween.TRANS_BOUNCE if messy else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_sound("rustle", -10.0)


func _overlay_parts(look: String, on: bool) -> void:
	var mat := Look.shader_mat("dirt" if look == "dirty" else "blood")
	for mi in _p.get("parts", []):
		if mi == null:
			continue
		var g := mi as GeometryInstance3D
		if not g.has_meta("own_overlay"):
			g.set_meta("own_overlay", g.material_overlay)
		g.material_overlay = mat if on else g.get_meta("own_overlay", null)   # (Low graphics: no overlay to put back)


# ---------- squirts, scribbles, pours ----------

func _top(isl: Array) -> Vector3:
	var best := Vector3.ZERO
	for d in isl:
		if d["top"].y > best.y:
			best = d["top"]
	return best


func _squirt() -> void:
	if _drops == null:
		var s := SphereMesh.new()
		s.radius = 0.022
		s.height = 0.044
		s.radial_segments = 8
		s.rings = 4
		var m := StandardMaterial3D.new()
		m.albedo_color = e["color"]
		m.roughness = 0.12
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = s
		mm.instance_count = 22
		_drops = MultiMeshInstance3D.new()
		_drops.multimesh = mm
		_drops.material_override = m
		_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_drops)
	_drop_v.clear()
	var tip := _top(_p["isl"]) + Vector3.UP * 0.01
	for i in 22:
		_drop_v.append([tip, Vector3(_rng.randf_range(-0.12, 0.12), 2.5 + _rng.randf_range(-0.2, 0.2), 0.45 + _rng.randf_range(-0.1, 0.1)), i * 0.015])
	_drop_t = 0.0
	_drops.visible = true
	_sound("squirt", -10.0)


func _step_drops(delta: float) -> void:
	_drop_t += delta
	var alive := false
	for i in _drop_v.size():
		var d: Array = _drop_v[i]
		var t: float = _drop_t - d[2]
		var xf := Transform3D(Basis.from_scale(Vector3.ONE * 0.001), d[0])
		if t > 0.0:
			var p: Vector3 = d[0] + d[1] * t + Vector3.DOWN * 4.9 * t * t
			if p.y > 0.0:
				xf = Transform3D(Basis.from_scale(Vector3(1.0, 1.6, 1.0)), p)
				alive = true
		elif t <= 0.0:
			alive = true
		_drops.multimesh.set_instance_transform(i, xf)
	if not alive:
		_drops.visible = false


# The flattest pale patch of the model (a menu's page, a frame's picture): [centre, normal, size].
func _page(isl: Array) -> Array:
	var c := Vector3.ZERO
	var nrm := Vector3.ZERO
	var area := 0.0
	var pts := []
	for d in isl:
		var mid: float = (d["box"] as AABB).get_center().z
		for tr in PropAnims.triangles(holder, d):
			var col: Color = tr["col"]
			if col.v < 0.78 or col.s > 0.18:
				continue   # (pale)
			var v: Array = tr["v"]
			var n: Vector3 = (v[1] - v[0]).cross(v[2] - v[0])
			if n.length() < 1e-7 or tr["c"].z < mid and n.z >= 0.0:
				continue   # (on the front half, or facing the front: a page on a leaning board)
			if n.z < 0.0:
				n = -n
			if n.normalized().z < 0.3:
				continue
			nrm += n
			area += n.length()
			c += tr["c"] * n.length()
			pts.append_array(v)
	if area <= 0.0:
		return []
	c /= area
	nrm = nrm.normalized()
	if nrm.z < 0.0:
		nrm = -nrm   # (pictures face the front)
	var u := Vector3.UP.cross(nrm).normalized()
	if u.length() < 0.5:
		u = Vector3.RIGHT
	var w := nrm.cross(u).normalized()
	var su := 0.0
	var sw := 0.0
	for p in pts:
		su = maxf(su, absf((p - c).dot(u)))
		sw = maxf(sw, absf((p - c).dot(w)))
	return [c, nrm, Vector2(su * 2.0, sw * 2.0), u, w]


func _scribble() -> void:
	if not _p.has("page"):
		var pg := _page(_p["isl"])
		var q := Look.quad(pg[2] * 0.82 if not pg.is_empty() else Vector2(0.28, 0.4), "scribble")
		if pg.is_empty():
			q.position = Vector3(0.0, 0.35, 0.12)
		else:
			q.transform = Transform3D(Basis(pg[3], pg[4], pg[1]), pg[0] + pg[1] * 0.004)
		add_child(q)
		_p["page"] = q
	var q: MeshInstance3D = _p["page"]
	q.visible = true
	q.set_instance_shader_parameter("fade", 1.0)
	var t := _tween("scribble")
	t.tween_method(func(k: float): q.set_instance_shader_parameter("progress", k), 0.0, 1.0, 1.25)
	t.tween_interval(4.0)
	t.tween_method(func(k: float): q.set_instance_shader_parameter("fade", k), 1.0, 0.0, 0.6)
	_sound("scribble", -12.0)


func _picture(n: int) -> void:
	if not _p.has("pic"):
		var pg: Array = _p["page"] if _p.has("page") else _page(_p["isl"])
		if pg.is_empty():
			return
		var q := Look.quad(pg[2] * 0.98, "picture")
		q.transform = Transform3D(Basis(pg[3], pg[4], pg[1]), pg[0] + pg[1] * 0.003)
		add_child(q)
		_p["pic"] = q
	(_p["pic"] as MeshInstance3D).set_instance_shader_parameter("pic", float((n - 1) % 4 + 1))


func _unroll() -> void:
	if not _p.has("sheet"):
		var isl: Array = _p["isl"]
		var h := _height(isl)
		var r := 0.0
		for d in isl:
			r = maxf(r, d["box"].size.z * 0.5)
		var q := QuadMesh.new()
		q.size = Vector2(0.5, h * 0.72)
		q.center_offset = Vector3(0.25, 0.0, 0.0)
		q.subdivide_width = 10
		q.subdivide_depth = 3
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = Look.shader_mat("paper")
		mi.position = Vector3(0.0, h * 0.5, r * 0.92)
		mi.scale = Vector3(0.01, 1.0, 1.0)
		mi.rotation.y = -0.35
		add_child(mi)
		_p["sheet"] = mi
	var s: MeshInstance3D = _p["sheet"]
	var t := _tween("unroll")
	t.tween_property(s, "scale:x", 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(s, "rotation:y", -0.9, 0.5)
	t.tween_interval(1.8)
	t.tween_property(s, "scale:x", 0.01, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(s, "rotation:y", -0.35, 0.45)


func _burners() -> void:
	if not _p.has("rings"):
		var rings := []
		var isl: Array = _p["isl"]
		var h := _height(isl)
		for d in isl:
			var c: Color = d["col"]
			var b: AABB = d["box"]
			if c.r > 0.5 and c.r < 0.8 and c.g < 0.25 and c.b < 0.2 and b.position.y > 0.6 and b.size.y < 0.1 and minf(b.size.x, b.size.z) > 0.16:   # (the stovetop)
				var ring := Look.burner(minf(b.size.x, b.size.z) * 0.32)
				ring.position += Vector3(b.get_center().x, b.end.y, b.get_center().z)
				ring.visible = false
				add_child(ring)
				rings.append(ring)
		var l := OmniLight3D.new()
		l.light_color = Color(0.5, 0.6, 1.0)
		l.light_energy = 0.0
		l.omni_range = 3.0
		l.position = Vector3(0.0, h + 0.2, 0.0)
		add_child(l)
		_p["rings"] = rings
		_p["light"] = l
	var t := _tween("burn")
	var rings: Array = _p["rings"]
	var heat := func(k: float):
		for r in rings:
			r.set_instance_shader_parameter("heat", k)
	for r in rings:
		r.visible = true
	# (a step joined "in parallel" right after a pause runs during the pause: so one method for all the rings)
	t.tween_method(heat, 0.0, 1.0, 0.2)
	t.parallel().tween_property(_p["light"], "light_energy", 0.8, 0.2)
	t.tween_interval(1.7)
	t.tween_method(heat, 1.0, 0.0, 0.3)
	t.parallel().tween_property(_p["light"], "light_energy", 0.0, 0.3)
	_sound("rush", -12.0)


func _drain() -> void:
	if not _p.has("stream"):
		var isl: Array = _p["isl"]
		var tap: AABB = AABB()
		var best := -INF
		for d in isl:
			if d["tris"].size() < 60 and d["box"].end.z > best:
				best = d["box"].end.z
				tap = d["box"]
		var spout := Vector3(tap.get_center().x, tap.position.y, tap.end.z - 0.03)
		var s := Look.stream(spout.y, 0.022)
		s.position = Vector3(spout.x, spout.y * 0.5, spout.z)
		s.visible = false
		add_child(s)
		var p := Look.puddle(0.45, "beer")
		p.position = Vector3(spout.x, 0.012, spout.z + 0.12)
		p.visible = false
		add_child(p)
		_p["stream"] = s
		_p["puddle"] = p
	var s: MeshInstance3D = _p["stream"]
	var p: MeshInstance3D = _p["puddle"]
	s.visible = true
	p.visible = true
	p.set_instance_shader_parameter("fade", 1.0)
	var t := _tween("drain")
	t.tween_method(func(k: float): s.set_instance_shader_parameter("flow", k), 0.0, 1.0, 0.25)
	t.parallel().tween_method(func(k: float): p.set_instance_shader_parameter("grow", k), 0.05, 1.0, 1.3)
	t.tween_method(func(k: float): s.set_instance_shader_parameter("flow", k), 1.0, 0.0, 0.25)
	t.tween_callback(func(): s.visible = false)
	t.tween_interval(2.5)
	t.tween_method(func(k: float): p.set_instance_shader_parameter("fade", k), 1.0, 0.0, 0.8)
	_sound("glug", -10.0)


func _cork() -> void:
	var c: MeshInstance3D = _p.get("cork")
	if c == null:
		return
	if not c.has_meta("home"):
		c.set_meta("home", c.transform)
	var home: Transform3D = c.get_meta("home")
	var side := Vector3(_rng.randf_range(-0.4, 0.4), 0.0, _rng.randf_range(-0.4, 0.4))
	var t := _tween("cork")
	c.transform = home
	c.visible = true
	t.tween_property(c, "position", home.origin + Vector3.UP * 1.1 + side * 0.5, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(c, "rotation", Vector3(5.0, 0.0, 3.0), 0.6)
	t.tween_property(c, "position", home.origin + Vector3.UP * 0.4 + side, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(c, "scale", Vector3.ONE * 0.01, 0.25)
	t.tween_callback(func(): c.visible = false)
	t.tween_interval(1.3)
	t.tween_callback(func(): c.transform = home.scaled_local(Vector3.ONE * 0.01); c.visible = true)
	t.tween_property(c, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_sound("pop", -9.0)


# ---------- furniture ----------

func _bed(unmade: bool) -> void:
	var foot: float = _p["foot"]
	var i := 0
	for mi in _p["pillows"]:
		if not mi.has_meta("home"):
			mi.set_meta("home", mi.transform)
		var home: Transform3D = mi.get_meta("home")
		var box: AABB = mi.get_meta("box")
		var c := box.get_center()
		var target := home
		if unmade:
			var turn := Transform3D(Basis(Vector3.UP, 0.45 * (1.0 if i % 2 == 0 else -1.0)) * Basis(Vector3.RIGHT, 0.2), Vector3.ZERO)
			target = Transform3D(Basis.IDENTITY, c + Vector3(0.12 * (1.0 if c.x >= 0.0 else -1.0), 0.03, 0.1 * foot)) * turn \
					* Transform3D(Basis.IDENTITY, -c) * home
		_move(mi, target, "pillow%d" % i)
		i += 1
	if _rumple(unmade):
		return
	i = 0
	var lump_col := Color(0.6, 0.6, 0.6)
	var bed := AABB()
	for mi in _p["blankets"]:
		if not mi.has_meta("home"):
			mi.set_meta("home", mi.transform)
		var home: Transform3D = mi.get_meta("home")
		var box: AABB = mi.get_meta("box")
		lump_col = mi.get_meta("col")
		bed = box if i == 0 else bed.merge(box)
		var target := home
		if unmade:
			# the covers twisted and shoved down toward the foot
			var c := box.get_center()
			target = Transform3D(Basis(Vector3.UP, 0.22 * foot), c + Vector3(0.05, 0.025, foot * box.size.z * 0.18)) \
					* Transform3D(Basis.IDENTITY, -c) * home
		_move(mi, target, "blanket%d" % i)
		i += 1
	# and a rumpled heap of them at the foot
	if not _p.has("lumps") and bed.size != Vector3.ZERO:
		var lumps := []
		var m := _cloth(lump_col)
		for k in 2:
			var s := SphereMesh.new()
			s.radius = 0.5
			s.height = 1.0
			s.radial_segments = 12
			s.rings = 6
			var mi := MeshInstance3D.new()
			mi.mesh = s
			mi.material_override = m
			mi.position = Vector3(bed.get_center().x + (k - 0.5) * bed.size.x * 0.35, bed.end.y, bed.get_center().z + foot * bed.size.z * 0.32)
			mi.set_meta("size", Vector3(bed.size.x * (0.5 - 0.12 * k), 0.14, 0.32))
			mi.scale = Vector3.ONE * 0.01
			mi.rotation.y = 0.3 - 0.6 * k
			add_child(mi)
			lumps.append(mi)
		_p["lumps"] = lumps
	for mi in _p.get("lumps", []):
		var t := _tween("lump%d" % mi.get_index())
		t.tween_property(mi, "scale", mi.get_meta("size") if unmade else Vector3.ONE * 0.01, 0.35).set_trans(Tween.TRANS_SINE)


# A bed whose entry names a script under "rumpled" has its covers really thrown back: that script's
# `static func rumpled(part: String, id: String) -> Mesh` gives each Blanket* its rumpled shape, in that mesh's own space
# (null: it stays as it is). It stands in for the made-up one, in the same material and place, until the bed is made again.
# With a blend shape (the first: 0 made up, 1 rumpled) the cloth moves over; without one it just changes.
func _rumple(unmade: bool) -> bool:
	if not _p.has("rumpled"):
		var pairs := []   # [the made-up one, its rumpled one]
		if e.has("rumpled"):
			for mi: MeshInstance3D in _p["blankets"]:
				var mesh: Mesh = load(e["rumpled"]).rumpled(String(mi.name), id)
				if mesh == null:
					continue
				var c := MeshInstance3D.new()
				c.name = String(mi.name).replace("Blanket", "Rumpled")
				c.mesh = mesh
				c.transform = mi.transform
				c.visible = false
				add_child(c)
				pairs.append([mi, c])
		_p["rumpled"] = pairs
	var pairs: Array = _p["rumpled"]
	if pairs.is_empty():
		return false
	if not unmade and not pairs[0][1].visible:
		return true
	var moving := []
	for q: Array in pairs:   # (its colour and wear as they are now)
		q[1].material_override = q[0].material_override
		q[1].material_overlay = q[0].material_overlay
		if q[1].get_blend_shape_count() > 0:
			moving.append(q[1])
	var swap := func(to_rumpled: bool):
		for q: Array in pairs:
			q[0].visible = not to_rumpled
			q[1].visible = to_rumpled
	var t := _tween("rumple")
	if moving.is_empty():
		t.tween_callback(swap.bind(unmade))
		return true
	swap.call(true)
	t.tween_method(func(f: float):
		for c: MeshInstance3D in moving:
			c.set_blend_shape_value(0, f), moving[0].get_blend_shape_value(0), 1.0 if unmade else 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not unmade:
		t.tween_callback(swap.bind(false))
	return true


func _move(mi: Node3D, target: Transform3D, key: String, secs := 0.35) -> void:
	var from_t: Transform3D = mi.transform
	var t := _tween(key)
	t.tween_method(func(k: float): mi.transform = from_t.interpolate_with(target, k), 0.0, 1.0, secs) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _cloth(color: Color, kind := "cloth") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	Surfaces.apply(m, kind)
	return m


func _box_mesh(size: Vector3, mat: Material, at: Vector3, parent: Node3D) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)
	return mi


func _sofabed(out: bool) -> void:
	if not _p.has("bed"):
		var bed := Node3D.new()
		add_child(bed)
		var sheet := _cloth(Color(0.95, 0.94, 0.9))
		_box_mesh(Vector3(1.7, 0.16, 1.5), sheet, Vector3(0.0, 0.0, 0.75), bed)
		_box_mesh(Vector3(1.66, 0.04, 0.55), _cloth(Color(0.39, 0.64, 0.82)), Vector3(0.0, 0.09, 1.15), bed)   # folded blanket
		_box_mesh(Vector3(0.55, 0.1, 0.32), _cloth(Color(0.98, 0.98, 0.98)), Vector3(-0.42, 0.12, 0.25), bed)
		_box_mesh(Vector3(0.55, 0.1, 0.32), _cloth(Color(0.98, 0.98, 0.98)), Vector3(0.42, 0.12, 0.25), bed)
		var steel := _cloth(Color(0.35, 0.36, 0.38), "metal")
		for x in [-0.8, 0.8]:
			_box_mesh(Vector3(0.04, 0.22, 0.04), steel, Vector3(x, -0.17, 1.42), bed)
		bed.position = Vector3(0.0, 0.3, -0.9)
		bed.visible = false
		_p["bed"] = bed
	var bed: Node3D = _p["bed"]
	var t := _tween("sofabed")
	if out:
		bed.visible = true
		for s in _p["seat"]:
			s.visible = false
		t.tween_property(bed, "position:z", 0.45, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		t.tween_property(bed, "position:z", -0.9, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		t.tween_callback(func():
			bed.visible = false
			for s in _p["seat"]:
				s.visible = true)
	_say(SAYS["sofabed"][0 if out else 1])


func _recline(up: bool) -> void:
	if not _p.has("rest"):
		var pv := Node3D.new()
		pv.position = Vector3(0.0, 0.26, 0.56)
		add_child(pv)
		# (the chair's own cloth and colour: it was KayKit's orange, long after the chair had gone blue: Ted, Dec 1)
		var home: GDScript = load("res://scripts/finish_home.gd")
		var rest := MeshInstance3D.new()
		rest.mesh = home.footrest()
		rest.material_override = home.material("h_cloth")
		for mi: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
			if mi.material_overlay != null:   # (its wear, and a colour someone gave it)
				rest.material_overlay = mi.material_overlay
				break
		pv.add_child(rest)
		var steel := _cloth(Color(0.3, 0.31, 0.33), "metal")
		for x: float in [-0.36, 0.36]:
			_box_mesh(Vector3(0.025, 0.03, 0.34), steel, Vector3(x, -0.075, 0.12), pv)
		pv.rotation.x = PI * 0.5
		pv.visible = false
		_p["rest"] = pv
	var pv: Node3D = _p["rest"]
	var t := _tween("recline")
	if up:
		pv.visible = true
		t.tween_property(pv, "rotation:x", -0.12, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		t.tween_property(pv, "rotation:x", PI * 0.5, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		t.tween_callback(func(): pv.visible = false)
	_say(SAYS["recline"][0 if up else 1])


# ---------- the classic pickle and the new props ----------

func _ooze() -> void:
	if not _p.has("slime"):
		var p := Look.puddle(0.55, "slime")
		p.scale = Vector3(1.0, 1.0, 1.8)
		p.position.y = 0.012
		add_child(p)
		_p["slime"] = p
	var p: MeshInstance3D = _p["slime"]
	p.visible = true
	p.set_instance_shader_parameter("fade", 1.0)
	var t := _tween("ooze")
	t.tween_method(func(k: float): p.set_instance_shader_parameter("grow", k), 0.2, 1.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_interval(2.0)
	t.tween_method(func(k: float): p.set_instance_shader_parameter("fade", k), 1.0, 0.0, 0.8)
	t.tween_callback(func(): p.visible = false)
	_sound("squish", -11.0)


func _rock() -> void:
	var r: Node3D = holder.find_child("Rocker", true, false)
	if r == null:
		return
	var t := _tween("rock")
	t.tween_method(func(k: float): r.rotation.x = 0.22 * exp(-k * 1.1) * sin(k * 4.4), 0.0, 3.2, 3.2)
	t.tween_callback(func(): r.rotation.x = 0.0)
	_say(SAYS["rock"])


# The beehive (Ted's wife, Nov 27: "pressing e makes the bees swarm around the hive"): a cloud of bees looping
# round the skep, each on its own wobbly orbit, and a buzz that keeps going until E settles them again.
const BEE_SHADER := """
shader_type spatial;
render_mode cull_disabled;
void fragment() {
	float band = step(0.5, fract(UV.y * 3.2));
	ALBEDO = mix(vec3(0.85, 0.6, 0.05), vec3(0.03, 0.025, 0.02), band);
	ROUGHNESS = 0.5;
}
"""
const BEES := 34


func _swarm(on: bool) -> void:
	if not _p.has("bees"):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var body := CapsuleMesh.new()
		body.radius = 0.011
		body.height = 0.04
		body.radial_segments = 6
		body.rings = 2
		mm.mesh = body
		mm.instance_count = BEES
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		var mat := ShaderMaterial.new()
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(BEE_SHADER)
		mat.shader = sh
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		_p["bees"] = mmi
		var orbits := []
		for i in BEES:
			orbits.append([_rng.randf_range(0.28, 0.75), _rng.randf_range(1.6, 4.2) * (1.0 if _rng.randf() < 0.6 else -1.0),
					_rng.randf() * TAU, _rng.randf_range(-0.25, 0.45), _rng.randf_range(2.0, 7.0), _rng.randf() * TAU])
		_p["orbits"] = orbits
	(_p["bees"] as Node3D).visible = on
	if on:
		_step_bees()
		if not quiet and is_inside_tree() and DisplayServer.get_name() != "headless" and not _p.has("buzz"):
			var asp := AudioStreamPlayer3D.new()
			asp.stream = Sounds.get_sound("buzz")
			asp.bus = Sfx.BUS
			asp.volume_db = -14.0
			asp.unit_size = 4.0
			asp.max_distance = 30.0
			asp.position = holder.get_meta("hive_centre", Vector3(0, 0.5, 0))
			add_child(asp)
			asp.play()
			_p["buzz"] = asp
	elif _p.has("buzz"):
		(_p["buzz"] as Node).queue_free()
		_p.erase("buzz")


func _step_bees() -> void:
	var c: Vector3 = holder.get_meta("hive_centre", Vector3(0, 0.5, 0))
	var mm: MultiMesh = (_p["bees"] as MultiMeshInstance3D).multimesh
	var to = mm if is_inside_tree() else load("res://scripts/multi_fill.gd").of(mm)   # (just made: in one go, so that they can be kept)
	var orbits: Array = _p["orbits"]
	for i in BEES:
		var o: Array = orbits[i]
		var a: float = o[2] + _clock * o[1]
		var r: float = o[0] * (1.0 + 0.18 * sin(_clock * o[4] + o[5]))
		var p := c + Vector3(cos(a) * r, o[3] + 0.08 * sin(_clock * o[4] * 1.7 + o[5]), sin(a) * r)
		p += Vector3(sin(_clock * 23.0 + i), cos(_clock * 19.0 + i * 1.3), sin(_clock * 21.0 + i * 0.7)) * 0.012   # jitter
		var fwd := Vector3(-sin(a), 0.0, cos(a)) * signf(o[1])
		var bas := Basis.looking_at(fwd, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5)
		to.set_instance_transform(i, Transform3D(bas, p))
	if to != mm:
		to.done()


# A rocket lifting off (the player's own game does the flying, and the host the bang: prop_anims.gd): a jet
# of flame out of its tail until it bursts or its demon lets go of it.
func _rocket() -> void:
	if _p.has("jet") and is_instance_valid(_p["jet"]):
		return
	var jet := Node3D.new()
	jet.position = holder.get_meta("tail", Vector3(0.0, 0.08, 0.0))
	add_child(jet)
	_p["jet"] = jet
	for i in 3:   # (crossed, so it shows from every side; turned over, so it burns downward)
		var f := Look.flame(3.4 - i * 0.7, _rng.randf())
		f.rotation = Vector3(PI, i * 1.05, 0.0)
		jet.add_child(f)
	var sp := Look.spark()
	sp.scale = Vector3.ONE * 2.2
	jet.add_child(sp)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.7, 0.35)
	l.light_energy = 1.6
	l.omni_range = 5.0
	jet.add_child(l)
	_sound("rush", -3.0)
	var t := _tween("rocket")
	t.tween_interval(PropAnims.ROCKET_TIME + 0.4)
	t.tween_callback(jet.queue_free)


func _fuse() -> void:
	if _p.has("spark"):
		return
	var sp := Look.spark()
	sp.position = holder.get_meta("fuse_tip", Vector3(0.0, 0.6, 0.0))
	add_child(sp)
	_p["spark"] = sp
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.65, 0.3)
	l.light_energy = 0.7
	l.omni_range = 2.5
	sp.add_child(l)
	_sound("fuse", -6.0)
	# the spark eats its way down the fuse
	var down: Vector3 = holder.get_meta("fuse_base", sp.position)
	var t := _tween("fuse")
	t.tween_property(sp, "position", down, 1.5)


# The archery target (Ted, Dec 1: "a plain target, then when you hit 'e', a few arrows would strike it, with a
# woosh-smack of arrows hitting"): three arrows come in out of the air in front of it, one after another, strike
# where this press says (the same on every screen) and quiver. Three presses fill it; the next pulls them all out
# and starts again.
func _arrows(n: int) -> void:
	var mark: Node3D = holder.find_child("FaceMark", true, false)
	if mark == null:
		return
	if not _p.has("stuck"):
		_p["stuck"] = []
	if (n - 1) % 3 == 0:
		for a in _p["stuck"]:
			if is_instance_valid(a):
				a.queue_free()
		_p["stuck"] = []
	var face := Transform3D.IDENTITY
	var up: Node = mark
	while up != null and up != holder:
		face = (up as Node3D).transform * face
		up = up.get_parent()
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + n * 31
	for j in 3:
		var ang := rng.randf() * TAU
		var at := Vector2(cos(ang), sin(ang)) * (0.5 * pow(rng.randf(), 0.65))
		var hit := face * Vector3(at.x, 0.1, at.y)
		var dir := (face.basis * Vector3(rng.randf_range(-0.1, 0.1), 1.0, rng.randf_range(-0.06, 0.1))).normalized()
		var arrow: Node3D = Kits.of("armoury").arrow([Color(0.8, 0.15, 0.12), Color(0.16, 0.36, 0.72), Color(0.86, 0.68, 0.16)][j])
		var y := dir
		var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		var rest := Transform3D(Basis(x, y, x.cross(y)), hit)
		arrow.transform = rest.translated(dir * 7.0)
		arrow.visible = false
		add_child(arrow)
		(_p["stuck"] as Array).append(arrow)
		var t := arrow.create_tween()
		t.tween_interval(0.02 + j * 0.24 + rng.randf() * 0.06)
		t.tween_callback(func():
			arrow.visible = true
			_sound("whoosh", -9.0, hit))
		t.tween_method(func(k: float): arrow.transform = rest.translated(dir * 7.0 * (1.0 - k)), 0.0, 1.0, 0.19)
		t.tween_callback(_sound.bind("smack", -4.0, hit))
		t.tween_method(func(k: float):   # (it quivers)
			arrow.transform = Transform3D(Basis(x, 0.09 * exp(-k * 5.5) * sin(k * 62.0)) * rest.basis, hit), 0.0, 1.0, 1.0)
		t.tween_callback(func(): arrow.transform = rest)


# An instrument of the band (band.gd): E starts it playing its own part of the band's song, E again stops it
# (band_player.gd keeps it on the beat with every other instrument). One placed on a map already "playing"
# plays as the round starts, so this does not heed `quiet`.
func _band(playing: bool) -> void:
	if not _p.has("band"):
		if not playing:
			return
		var bp: Node3D = BandPlayer.new()
		bp.name = "Band"
		bp.setup(id, holder)
		add_child(bp)
		_p["band"] = bp
	_p["band"].set_on(playing)


# ---------- the bakery (bakery_props.gd: its moving parts are named nodes) ----------

const SHREDS := 40
const SHRED_TIME := 1.6


func _build_bakery() -> void:
	for n in ["Beater", "Head"]:
		var nd: Node3D = holder.find_child(n, true, false)
		if nd != null:
			_p[n] = [nd, nd.transform]
	# (the cakie's candle flames used to be stretched and leant here every frame; they are the shared flame now,
	# flame_fx.gd, which moves in its own shader, so they only squash with the cake)
	var parts := []   # (everything the cake is drawn with, for the squash)
	for c in holder.find_children("*", "MeshInstance3D", true, false):
		if not is_ancestor_of(c):
			parts.append([c, (c as Node3D).transform])
	_p["parts"] = parts


# The mixer: on, the beater turns on its shaft and walks round the bowl, the head hums; a looped motor sound.
func _mixer(on: bool) -> void:
	_p["mixing"] = on
	if not on:
		for n in ["Beater", "Head"]:
			if _p.has(n):
				(_p[n][0] as Node3D).transform = _p[n][1]
	if on and not quiet and is_inside_tree() and DisplayServer.get_name() != "headless" and not _p.has("motor"):
		var asp := AudioStreamPlayer3D.new()
		asp.stream = Sounds.get_sound("mixer")
		asp.bus = Sfx.BUS
		asp.volume_db = -16.0
		asp.unit_size = 4.0
		asp.max_distance = 30.0
		asp.position = Vector3(0, 0.6, 0)
		add_child(asp)
		asp.play()
		_p["motor"] = asp
	elif not on and _p.has("motor"):
		(_p["motor"] as Node).queue_free()
		_p.erase("motor")


func _step_mixer() -> void:
	if _p.has("Beater"):
		var b: Transform3D = _p["Beater"][1]
		var walk := _clock * 4.0
		(_p["Beater"][0] as Node3D).transform = Transform3D(Basis(Vector3.UP, -_clock * 16.0),
				b.origin + Vector3(cos(walk), 0.0, sin(walk)) * 0.035)
	if _p.has("Head"):
		var h: Transform3D = _p["Head"][1]
		(_p["Head"][0] as Node3D).transform = Transform3D(h.basis.rotated(Vector3.RIGHT, sin(_clock * 71.0) * 0.006),
				h.origin + Vector3(sin(_clock * 93.0) * 0.0015, sin(_clock * 77.0) * 0.001, 0.0))


# The grater: a shower of cheese shreds out of its slots, which drop and lie a moment, then go.
func _grate() -> void:
	if not _p.has("shreds"):
		var box := BoxMesh.new()
		box.size = Vector3(0.008, 0.005, 0.05)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.8, 0.28)
		mat.roughness = 0.45
		box.material = mat
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = box
		mm.instance_count = SHREDS
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		_p["shreds"] = mmi
	var bits := []
	for i in SHREDS:
		var a := _rng.randf() * TAU
		var from := Vector3(cos(a) * 0.12, _rng.randf_range(0.12, 0.55), sin(a) * 0.09)
		var vel := Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(0.4, 1.3) + Vector3(0, _rng.randf_range(0.2, 1.4), 0)
		bits.append([from, vel, Vector3(_rng.randf_range(-9, 9), _rng.randf_range(-9, 9), _rng.randf_range(-9, 9)),
				-_rng.randf_range(0.0, 0.5)])   # (start, velocity, spin, age: each leaves the slots a moment apart)
	_p["bits"] = bits
	(_p["shreds"] as Node3D).visible = true
	_step_shreds(0.0)
	_sound("grate", -10.0, Vector3(0, 0.4, 0))
	var t := _tween("grate")
	for k in 6:   # (the grater judders with each rasp)
		for c: Array in _p.get("parts", []):
			var nd: Node3D = c[0]
			t.parallel().tween_property(nd, "position", (c[1] as Transform3D).origin + Vector3(0.012 * (1 if k % 2 == 0 else -1), 0, 0), 0.1)
		t.tween_interval(0.1)
	for c: Array in _p.get("parts", []):
		t.parallel().tween_property(c[0], "position", (c[1] as Transform3D).origin, 0.1)


func _step_shreds(delta: float) -> void:
	var mm: MultiMesh = (_p["shreds"] as MultiMeshInstance3D).multimesh
	var bits: Array = _p["bits"]
	var live := false
	for i in bits.size():
		var b: Array = bits[i]
		b[3] += delta
		var age: float = b[3]
		if age < 0.0 or age > SHRED_TIME:
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
			live = live or age < 0.0
			continue
		live = true
		var p: Vector3 = b[0] + (b[1] as Vector3) * age + Vector3(0, -4.9, 0) * age * age
		var spin: Vector3 = b[2] * age
		if p.y < 0.004:   # (landed: lies flat where it fell, turned the way it was going)
			p.y = 0.004
			spin = Vector3(0, spin.y, 0)
		var shrink := clampf((SHRED_TIME - age) / 0.3, 0.0, 1.0)
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(spin).scaled(Vector3.ONE * shrink), p))
	if not live:
		(_p["shreds"] as Node3D).visible = false


# Cakie: a squash, a stretch, a little jump and a squirt of frosting; main.gd splats the presser's own screen.
func _frost() -> void:
	_sound("splat", -6.0, Vector3(0, 0.5, 0))
	var t := _tween("frost")
	var squat := Vector3(1.14, 0.8, 1.14)
	var tall := Vector3(0.9, 1.2, 0.9)
	t.tween_method(_squash, Vector3.ONE, squat, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_method(_squash, squat, tall, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_method(_squash, tall, Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _squash(s: Vector3) -> void:
	_p["squash"] = s
	for c: Array in _p.get("parts", []):
		var nd: Node3D = c[0]
		if is_instance_valid(nd):
			nd.transform = Transform3D(Basis.from_scale(s), Vector3.ZERO) * (c[1] as Transform3D)


# ---------- the keepsakes (keepsake_props.gd, pteranodons.gd: moving parts are named nodes) ----------

func _build_keepsake() -> void:
	var groups := {}   # part name prefix -> [[node, its transform as built], ...]
	for c in holder.find_children("*", "MeshInstance3D", true, false):
		if is_ancestor_of(c):
			continue
		var n := String(c.name)
		for pre in ["QueenWing", "Queen", "Lid", "Well", "Lights", "Beacon", "Head", "Jaw", "WingL", "WingR", "Poke", "Dart"]:
			if n.begins_with(pre):
				if not groups.has(pre):
					groups[pre] = []
				groups[pre].append([c, (c as Node3D).transform])
				break
	_p["groups"] = groups


func _group(pre: String) -> Array:
	return (_p.get("groups", {}) as Dictionary).get(pre, [])


func _set_group(pre: String, xf: Transform3D, relative := true) -> void:
	for g: Array in _group(pre):
		var nd: Node3D = g[0]
		if is_instance_valid(nd):
			nd.transform = (xf * (g[1] as Transform3D)) if relative else xf


# The honey pot: the lid lifts, the honey wells up, and the Queen takes a lap of honour round the pot.
const QUEEN_TIME := 3.4


func _royal() -> void:
	_sound("royal", -8.0, Vector3(0, 0.8, 0))
	var t := _tween("royal")
	t.tween_method(func(w: float) -> void:
		var lift := Transform3D(Basis(Vector3.RIGHT, -0.35 * w), Vector3(0, 0.12 * w, -0.06 * w))
		for g: Array in _group("Lid"):
			var b: Transform3D = g[1]
			(g[0] as Node3D).transform = Transform3D(lift.basis, b.origin + lift.origin)
		for g: Array in _group("Well"):
			var b2: Transform3D = g[1]
			(g[0] as Node3D).transform = Transform3D(Basis.from_scale(Vector3(1.0 + 0.08 * w, 1.0 + 2.6 * w, 1.0 + 0.08 * w)), b2.origin), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(QUEEN_TIME - 0.8)
	t.tween_method(func(w: float) -> void:
		for g: Array in _group("Lid"):
			var b: Transform3D = g[1]
			(g[0] as Node3D).transform = Transform3D(Basis(Vector3.RIGHT, -0.35 * w), b.origin + Vector3(0, 0.12 * w, -0.06 * w))
		for g: Array in _group("Well"):
			var b2: Transform3D = g[1]
			(g[0] as Node3D).transform = Transform3D(Basis.from_scale(Vector3(1.0 + 0.08 * w, 1.0 + 2.6 * w, 1.0 + 0.08 * w)), b2.origin), 1.0, 0.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_p["queen_t"] = 0.0


func _step_queen(delta: float) -> void:
	var t: float = _p["queen_t"] + delta
	_p["queen_t"] = t
	var queen := _group("Queen")
	if queen.is_empty():
		_p.erase("queen_t")
		return
	var home: Vector3 = (queen[0][1] as Transform3D).origin
	if t >= QUEEN_TIME:
		_p.erase("queen_t")
		_set_group("Queen", Transform3D.IDENTITY)
		_set_group("QueenWing", Transform3D.IDENTITY)
		return
	var f := t / QUEEN_TIME
	# up off the lid, round the pot once and a half at a good height, bobbing, then back down onto the lid
	var up := smoothstep(0.0, 0.15, f) * (1.0 - smoothstep(0.85, 1.0, f))
	var lap := smoothstep(0.1, 0.9, f) * TAU * 1.5
	var r := 0.62 * up
	var pos := Vector3(sin(lap) * r, home.y + 0.32 * up + 0.05 * sin(t * 9.0) * up, cos(lap) * r)
	var fwd := Vector3(cos(lap), 0.0, -sin(lap))   # (the way round she is flying)
	if up < 0.2:
		fwd = fwd.lerp(Vector3.BACK, 1.0 - up / 0.2).normalized()
	var bas := Basis.looking_at(-fwd, Vector3.UP) * Basis(Vector3.BACK, -0.35 * up)
	var move := Transform3D(bas, pos) * Transform3D(Basis(), -home)
	_set_group("Queen", move)
	var flap := 0.45 + 0.55 * absf(sin(t * 70.0))
	for g: Array in _group("QueenWing"):
		var b: Transform3D = g[1]
		(g[0] as Node3D).transform = move * Transform3D(Basis.from_scale(Vector3(flap, 1.0, 1.0)), Vector3.ZERO) * b if up > 0.02 else b


# Drew's Relay: every light goes frantic and a storm of glowing packets bursts out of it and swirls round it.
const PACKETS := 70
const STORM_TIME := 3.0


func _storm() -> void:
	_sound("packets", -9.0, Vector3(0, 1.0, 0.4))
	if not _p.has("storm_mats"):
		var mats := []
		for pre in ["Lights", "Beacon"]:
			for g: Array in _group(pre):
				var mi: MeshInstance3D = g[0]
				var m: Material = mi.material_override.duplicate()
				mi.material_override = m
				mats.append(m)
		_p["storm_mats"] = mats
	var t := _tween("storm")
	var set_storm := func(v: float) -> void:
		for m: ShaderMaterial in _p["storm_mats"]:
			m.set_shader_parameter("storm", v)
	t.tween_method(set_storm, 0.0, 1.0, 0.15)
	t.tween_interval(STORM_TIME - 0.8)
	t.tween_method(set_storm, 1.0, 0.0, 0.6)
	if not _p.has("packets"):
		var box := BoxMesh.new()
		box.size = Vector3.ONE * 0.035
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		box.material = mat
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = box
		mm.instance_count = PACKETS
		var cols := [Color(0.3, 1.0, 0.5), Color(0.3, 0.8, 1.0), Color(1.0, 0.4, 0.9), Color(1.0, 0.85, 0.3)]
		for i in PACKETS:
			mm.set_instance_color(i, cols[i % cols.size()])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		_p["packets"] = mmi
	var bits := []
	for i in PACKETS:
		bits.append([_rng.randf_range(0.2, 1.8), _rng.randf() * TAU, _rng.randf_range(2.0, 5.0) * (1.0 if _rng.randf() < 0.7 else -1.0),
				-_rng.randf_range(0.0, 0.9), _rng.randf_range(0.5, 1.2)])   # (height, angle, turn speed, age, how far out)
	_p["bits"] = bits
	_p["storm_t"] = 0.0
	(_p["packets"] as Node3D).visible = true


func _step_packets(delta: float) -> void:
	var mm: MultiMesh = (_p["packets"] as MultiMeshInstance3D).multimesh
	var bits: Array = _p["bits"]
	_p["storm_t"] = float(_p["storm_t"]) + delta
	var live := false
	for i in bits.size():
		var b: Array = bits[i]
		b[3] += delta
		var age: float = b[3]
		var life := STORM_TIME - 0.9
		if age < 0.0 or age > life:
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
			live = live or age < 0.0
			continue
		live = true
		var f := age / life
		var r: float = lerpf(0.1, float(b[4]), smoothstep(0.0, 0.4, f))
		var a: float = b[1] + age * b[2]
		var p := Vector3(sin(a) * r, float(b[0]) + f * 0.6, 0.42 * (1.0 - smoothstep(0.0, 0.3, f)) + cos(a) * r)
		var s := sin(f * PI) * (1.0 + 0.4 * sin(age * 30.0 + i))
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(age * 5.0, a, 0)).scaled(Vector3.ONE * s), p))
	if not live:
		(_p["packets"] as Node3D).visible = false


# The pteranodons: rear back, then throw the head forward with the beak open and the wings half spread, a
# shake of the head (Jessique's is fiercer), and settle.
func _roar() -> void:
	var fierce: bool = e.get("fierce", false)
	_sound("screech" if fierce else "croon", -9.0 if fierce else -11.0, Vector3(0, 1.0, 0.4))
	var t := _tween("roar")
	t.tween_method(_roar_pose, 0.0, 1.0, 1.7 if fierce else 2.0)


func _roar_pose(f: float) -> void:
	var fierce: bool = e.get("fierce", false)
	var head := _group("Head")
	if head.is_empty():
		return
	var pivot: Vector3 = (head[0][1] as Transform3D).origin
	var back := smoothstep(0.0, 0.22, f) * (1.0 - smoothstep(0.22, 0.38, f))
	var thrust := smoothstep(0.22, 0.38, f) * (1.0 - smoothstep(0.78, 1.0, f))
	var shake := sin(f * (70.0 if fierce else 30.0)) * (0.05 if fierce else 0.02) * thrust
	var pitch := -0.55 * back + (0.22 if fierce else 0.1) * thrust
	var hb := Basis(Vector3.UP, shake) * Basis(Vector3.RIGHT, pitch)
	var head_xf := Transform3D(hb, pivot)
	for g: Array in head:
		(g[0] as Node3D).transform = head_xf * Transform3D(Basis(), -pivot) * (g[1] as Transform3D)
	var open := smoothstep(0.25, 0.4, f) * (1.0 - smoothstep(0.75, 0.92, f)) * (0.62 if fierce else 0.4)
	for g: Array in _group("Jaw"):
		var hinge: Transform3D = g[1]
		(g[0] as Node3D).transform = head_xf * Transform3D(Basis(), -pivot) * hinge * Transform3D(Basis(Vector3.RIGHT, open), Vector3.ZERO)
	var spread := smoothstep(0.15, 0.4, f) * (1.0 - smoothstep(0.75, 1.0, f)) * (0.55 if fierce else 0.4)
	for side in ["WingL", "WingR"]:
		var sx := -1.0 if side == "WingL" else 1.0
		for g: Array in _group(side):
			var b: Transform3D = g[1]
			(g[0] as Node3D).transform = Transform3D(Basis(Vector3.BACK, sx * spread) * Basis(Vector3.UP, -sx * spread * 0.5), b.origin)


# The Pokey Cactus: the right arm swings round to the front and jabs, a spine flies off its tip out the front
# (straight ahead, never at anyone: aiming would tell an angel which props are players), and a new one grows back.
# The baguette (bakery_props.gd, Dec 6): the loaf slides a hand's width out of its paper bag and back.
func _slide() -> void:
	var t := _tween("slide")
	t.tween_method(_slide_to, 0.0, 1.0, 1.2)


func _slide_to(f: float) -> void:
	var out := sin(f * PI) * 0.15
	for g: Array in _p.get("loaves", []):
		var nd: Node3D = g[0]
		if is_instance_valid(nd):
			nd.transform = Transform3D(Basis(), Vector3(out, 0, 0)) * (g[1] as Transform3D)


# The rolling pin (bakery_props.gd, Ted, Dec 7): it rolls a hand's width across its dough and back, the barrel
# turning as far as it travels (the handles only ride along: they turn on their own axle).
func _roll() -> void:
	var t := _tween("roll")
	t.tween_method(_roll_to, 0.0, 1.0, 1.6)


func _roll_to(f: float) -> void:
	var dz := sin(f * TAU) * 0.13
	for g: Array in _p.get("pin", []):
		var nd: Node3D = g[0]
		if is_instance_valid(nd):
			var base: Transform3D = g[1]
			var turn := Basis(Vector3.RIGHT, dz / 0.078) if g[2] else Basis()
			nd.transform = Transform3D(base.basis * turn, base.origin + Vector3(0, 0, dz))


func _poke() -> void:
	_sound("poke", -7.0, Vector3(0.2, 1.0, 0.2))
	var t := _tween("poke")
	t.tween_method(_poke_pose, 0.0, 1.0, 1.1)


# A spine that meets an angel knocks them back a little (Ted, Dec 6). Only on the angel's own screen, to their own
# body, once a throw; the spine flies straight ahead whoever is there, so it points at nobody.
func _spine_hit(at: Vector3, dir: Vector3) -> void:
	if _p.get("poke_hit", false) or not is_inside_tree():
		return
	var mg := get_tree().get_first_node_in_group("main_game")
	if mg == null or mg.get("player") == null:
		return
	var pl = mg.player
	if pl.role != "angel" or not pl.is_inside_tree():
		return
	var body: Vector3 = pl.global_position + Vector3.UP * 0.9
	var off := at - body
	if Vector2(off.x, off.z).length() > 0.55 or absf(off.y) > 1.0:
		return
	_p["poke_hit"] = true
	var push := Vector3(dir.x, 0.0, dir.z).normalized() * 6.5 + Vector3.UP * 2.5
	pl.knock(push)


func _poke_basis(jab: float) -> Basis:
	return Basis(Vector3.UP, 0.25 * jab) * Basis(Vector3.RIGHT, 1.3 * jab)   # (tipped forward, a little out)


func _poke_pose(f: float) -> void:
	var arm := _group("Poke")
	if arm.is_empty():
		return
	var pivot: Vector3 = (arm[0][1] as Transform3D).origin
	var jab := smoothstep(0.0, 0.16, f) * (1.0 - smoothstep(0.5, 0.85, f))
	var b := _poke_basis(jab)
	for g: Array in arm:
		(g[0] as Node3D).transform = Transform3D(b, pivot)
	for g: Array in _group("Dart"):
		var nd: Node3D = g[0]
		var rest: Transform3D = g[1]
		var held := pivot + b * (rest.origin - pivot)   # (where the arm's tip is now)
		if f < 0.17:
			nd.visible = true
			nd.transform = Transform3D(b, held)
			_p["poke_hit"] = false
		elif f < 0.62:
			var d := (f - 0.17) / 0.45
			# Straight out of the cactus's front, nearly level (Ted, Dec 6: with Shift turning the prop, the spine still
			# went off to one side and up: it flew along the jabbing arm, 14 degrees out and 15 up).
			var dir := Vector3(0.0, 0.05, 1.0).normalized()
			var from := pivot + _poke_basis(1.0) * (rest.origin - pivot)
			var up := dir
			var side := up.cross(Vector3.UP).normalized()
			nd.visible = true
			nd.transform = Transform3D(Basis(side, up, side.cross(up)), from + dir * 4.5 * d - Vector3(0, 0.35 * d * d, 0))
			_spine_hit(nd.global_position, (nd.global_transform.basis * Vector3.UP).normalized())
		elif f < 0.8:
			nd.visible = false
		else:
			nd.visible = true   # (a new spine grows on the tip)
			var g2 := smoothstep(0.8, 1.0, f)
			nd.transform = Transform3D(Basis.from_scale(Vector3(1.0, maxf(g2, 0.01), 1.0)), rest.origin)


# ---------- the potted gnasher (evil_flora.gd, Sara, Dec 8: "make scary noises and open and snap closed its mouth") ----------
# It rears back with a wet hiss, its jaws gape wide and tremble, then it lunges and SNAPS shut (a woody crunch of teeth,
# the head and pot shuddering), opens a little and snaps again, and settles. Two snaps, three every third press: all of
# it from the press count and the time since the press, so every screen plays the same thing. The parts are
# evil_flora.gd's named meshes (Plant, Stem, Head, JawUpper, JawLower, Tongue), each turned about its "pivot" meta.
const GNASH_SHUT := 0.035   # rad each jaw stands off the face line when shut (their teeth cross, their lips just apart)
const GNASH_WIDE := 1.06


func _build_gnash() -> void:
	var parts := {}
	for nm in ["Plant", "Stem", "Head", "JawUpper", "JawLower", "Tongue"]:
		var nd := holder.find_child(nm, true, false) as Node3D
		if nd != null and not is_ancestor_of(nd) and nd.has_meta("axis"):
			parts[nm] = [nd, nd.transform]
	_p["gn_parts"] = parts


func _gnash(n: int) -> void:
	var parts: Dictionary = _p.get("gn_parts", {})
	if not parts.has("JawUpper"):
		return
	var rest: float = (parts["JawUpper"][0] as Node3D).get_meta("gape")
	var snaps := 3 if n % 3 == 0 else 2
	# keys: [time, rear (stem leans back), pitch (head tips up), jaw (each jaw off the face line), how it eases in]
	var keys := [[0.0, 0.0, 0.0, rest, "io"], [0.38, 0.2, 0.18, GNASH_WIDE - 0.04, "out"], [0.56, 0.22, 0.2, GNASH_WIDE, "io"]]
	var t := 0.56
	var snap_at := []
	var growl_at := []
	for i in snaps:
		if i > 0:
			growl_at.append(t)
			t += 0.17
			keys.append([t, 0.07, 0.09, 0.78, "out"])   # (open again, not so wide)
		t += 0.07 if i == 0 else 0.06
		keys.append([t, -0.1, -0.12, GNASH_SHUT, "in"])   # SNAP: a lunge, the jaws shut hard
		snap_at.append(t)
		t += 0.17
		keys.append([t, -0.06, -0.06, GNASH_SHUT + 0.015, "io"])
	t += 0.12
	keys.append([t, -0.05, -0.05, GNASH_SHUT + 0.015, "io"])
	t += 0.5
	keys.append([t, 0.0, 0.0, rest, "io"])
	_p["gn_keys"] = keys
	_p["gn_snaps"] = snap_at
	_p["gn_growls"] = growl_at
	_p["gn_from"] = _p.get("gn_now", [0.0, 0.0, rest])   # (pressed again mid-snap: eases over from where it is)
	_p["gn_last"] = -1.0
	_sound("gnash_hiss", -9.0, Vector3(0.03, 0.74, 0.1))
	var tw := _tween("gnash")
	tw.tween_method(_gnash_pose, 0.0, t, t)


func _gnash_ease(x: float, how: String) -> float:
	match how:
		"out": return 1.0 - (1.0 - x) * (1.0 - x)
		"in": return x * x * x
	return x * x * (3.0 - 2.0 * x)


# [rear, pitch, jaw] at time t, and how hard the snaps are still shaking it.
func _gnash_curve(t: float) -> Array:
	var keys: Array = _p["gn_keys"]
	var out: Array = [keys[-1][1], keys[-1][2], keys[-1][3]]
	for i in range(1, keys.size()):
		var a: Array = keys[i - 1]
		var b: Array = keys[i]
		if t <= b[0]:
			var w := _gnash_ease(clampf((t - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001), 0.0, 1.0), b[4])
			out = [lerpf(a[1], b[1], w), lerpf(a[2], b[2], w), lerpf(a[3], b[3], w)]
			break
	var shake := 0.0
	for ts: float in _p["gn_snaps"]:
		if t >= ts:
			shake += exp(-(t - ts) * 12.0) * sin((t - ts) * 80.0)
	if t > 0.36 and t < 0.6:   # (trembling, wide open)
		out[2] += 0.025 * sin(t * 47.0) * smoothstep(0.36, 0.42, t) * (1.0 - smoothstep(0.54, 0.6, t))
	out.append(shake)
	return out


func _gnash_pose(t: float) -> void:
	var parts: Dictionary = _p.get("gn_parts", {})
	if not parts.has("JawUpper"):
		return
	var c := _gnash_curve(t)
	var from: Array = _p["gn_from"]
	var bw := smoothstep(0.0, 0.12, t)
	var rear := lerpf(from[0], c[0], bw)
	var pitch := lerpf(from[1], c[1], bw)
	var jaw := lerpf(from[2], c[2], bw)
	var sh: float = c[3]
	_p["gn_now"] = [rear, pitch, jaw]
	var last: float = _p["gn_last"]
	_p["gn_last"] = t
	for ts: float in _p["gn_snaps"]:
		if last < ts and t >= ts:
			_sound("gnash_snap", -6.0, Vector3(0.03, 0.74, 0.12))
	for tg: float in _p["gn_growls"]:
		if last < tg and t >= tg:
			_sound("gnash_growl", -10.0, Vector3(0.03, 0.74, 0.1))
	var jw: Node3D = parts["JawUpper"][0]
	var axis: Vector3 = jw.get_meta("axis")
	var face: Vector3 = jw.get_meta("face")
	var rest: float = jw.get_meta("gape")
	# the pot shudders on its foot, the stem leans from the soil, the head tips and shakes on top of it
	var pot := Transform3D(Basis(Vector3.BACK, 0.03 * sh) * Basis(Vector3.RIGHT, 0.012 * sh), Vector3.ZERO)
	var about := func(nm: String, b: Basis) -> Transform3D:
		var p: Vector3 = (parts[nm][0] as Node3D).get_meta("pivot")
		return Transform3D(b, p) * Transform3D(Basis(), -p)
	var stem: Transform3D = pot * about.call("Stem", Basis(axis, rear))
	var head: Transform3D = stem * about.call("Head", Basis(Vector3.UP, 0.09 * sh) * Basis(axis, pitch))
	# the tongue goes back into the head as the jaws shut on it, and lolls out a little when they gape
	var sc := 1.0
	var thin := 1.0
	var droop := 0.0
	if jaw <= rest:
		var k := smoothstep(GNASH_SHUT, rest, jaw)
		sc = lerpf(0.45, 1.0, k)
		thin = lerpf(0.8, 1.0, k)
	else:
		var w := clampf((jaw - rest) / (GNASH_WIDE - rest), 0.0, 1.0)
		sc = 1.0 + 0.1 * w
		droop = (-0.7 + 0.1 * sin(t * 23.0)) * w   # (down along the lower jaw, wagging)
	var d := sc - thin   # (stretched along the face line only: thin * I + (sc - thin) * face face)
	var tb := Basis(Vector3(thin, 0, 0) + face * face.x * d, Vector3(0, thin, 0) + face * face.y * d, Vector3(0, 0, thin) + face * face.z * d)
	var xf := {"Plant": pot, "Stem": stem, "Head": head,
			"JawUpper": head * about.call("JawUpper", Basis(axis, jaw - rest)),
			"JawLower": head * about.call("JawLower", Basis(axis, rest - jaw)),
			"Tongue": head * about.call("Tongue", Basis(axis, droop) * tb)}
	for nm in parts:
		(parts[nm][0] as Node3D).transform = (xf[nm] as Transform3D) * (parts[nm][1] as Transform3D)


# ---------- the Demon Store's potions (potion_props.gd; Ted, Dec 9, note S1) ----------
# "rainbow" (the rack of test tubes): the brews run through a brief rainbow, a wave along the rack from one end to the
# other, and settle back to their own colours (or the chosen one): the brew shader's `rainbow` 0..1 on this copy's own
# material. "eyes" (the jar of eyes): every eye wakes and darts about on its own (saccades, a slow bob in the brew),
# then all of them stare out the front together, swell a little, and drift back to where they were. Everything comes
# from the press count, so every screen plays the same.
const RAINBOW_TIME := 2.6
const EYES_TIME := 3.6
const EYES_STARE := [1.75, 2.75]   # when they all turn out the front, and when they let go


func _build_potion() -> void:
	var brews := []
	for c in holder.find_children("*Brew*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		if is_ancestor_of(mi) or mi.material_override == null:
			continue
		mi.material_override = mi.material_override.duplicate()   # (this copy's own: the rainbow runs on it alone)
		brews.append(mi)
	_p["pot_brews"] = brews
	var eyes := []
	for c in holder.find_children("Eye*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		if not is_ancestor_of(mi):
			eyes.append([mi, mi.transform])
	eyes.sort_custom(func(a: Array, b: Array) -> bool: return String((a[0] as Node).name) < String((b[0] as Node).name))
	_p["pot_eyes"] = eyes


func _rainbow() -> void:
	_sound("rainbow", -10.0, Vector3(0, 0.4, 0))
	var tw := _tween("pot_rainbow")
	tw.tween_method(_rainbow_at, 0.0, 1.0, RAINBOW_TIME)
	tw.tween_callback(_rainbow_at.bind(-1.0))


func _rainbow_at(x: float) -> void:
	for mi: MeshInstance3D in _p.get("pot_brews", []):
		if is_instance_valid(mi):
			(mi.material_override as ShaderMaterial).set_shader_parameter("rainbow", x)


func _eyes(n: int) -> void:
	var eyes: Array = _p.get("pot_eyes", [])
	if eyes.is_empty():
		return
	# each eye: [[when, where it looks (holder space), how fast it gets there], ...]
	var plans := []
	for i in eyes.size():
		var r := RandomNumberGenerator.new()
		r.seed = n * 7919 + i * 131 + 17
		var home: Transform3D = eyes[i][1]
		var keys := []
		var t := r.randf_range(0.05, 0.3)
		while t < EYES_STARE[0] - 0.25:
			var yaw := r.randf_range(-1.5, 1.5)
			var pitch := r.randf_range(-0.55, 0.6)
			keys.append([t, Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -pitch) * Vector3.BACK, r.randf_range(0.05, 0.09)])
			t += r.randf_range(0.22, 0.5)
		var stare := (Vector3(0.0, 0.3, 2.2) - home.origin).normalized()   # (out the front, all on one spot)
		keys.append([EYES_STARE[0] + r.randf_range(0.0, 0.06), stare, 0.08])
		keys.append([EYES_STARE[1] + r.randf_range(0.0, 0.2), home.basis * Vector3.BACK, 0.6])
		plans.append(keys)
	_p["pot_plans"] = plans
	_p["pot_last"] = -1.0
	_sound("eyes_wake", -9.0, Vector3(0, 0.3, 0))
	var tw := _tween("pot_eyes")
	tw.tween_method(_eyes_at, 0.0, EYES_TIME, EYES_TIME)


func _eyes_at(t: float) -> void:
	var eyes: Array = _p.get("pot_eyes", [])
	var plans: Array = _p.get("pot_plans", [])
	var last: float = _p.get("pot_last", -1.0)
	if last < EYES_STARE[0] and t >= EYES_STARE[0]:
		_sound("eyes_stare", -8.0, Vector3(0, 0.3, 0.2))
	_p["pot_last"] = t
	var awake := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(EYES_TIME - 0.7, EYES_TIME, t))
	var swell := smoothstep(EYES_STARE[0], EYES_STARE[0] + 0.15, t) * (1.0 - smoothstep(EYES_STARE[1], EYES_STARE[1] + 0.4, t))
	for i in mini(eyes.size(), plans.size()):
		var mi: MeshInstance3D = eyes[i][0]
		if not is_instance_valid(mi):
			continue
		var home: Transform3D = eyes[i][1]
		var q := home.basis.get_rotation_quaternion()
		for k: Array in plans[i]:
			if t < float(k[0]):
				break
			var to := Basis.looking_at(-(k[1] as Vector3), Vector3.UP).get_rotation_quaternion()
			var x := clampf((t - float(k[0])) / float(k[2]), 0.0, 1.0)
			q = q.slerp(to, 1.0 - (1.0 - x) * (1.0 - x))
		var bob := Vector3(sin(t * 2.3 + i * 1.7) * 0.006, sin(t * 3.1 + i * 2.9) * 0.011, cos(t * 2.0 + i) * 0.005) * awake
		var shiver := Vector3(sin(t * 61.0 + i), sin(t * 53.0 + i * 3.0), 0.0) * 0.0025 * swell
		mi.transform = Transform3D(Basis(q).scaled(Vector3.ONE * (1.0 + 0.1 * swell)), home.origin + bob + shiver)


# ---------- Sarge the penguin (penguin_prop.gd, Ted, Dec 10: "flap its wings a little and squeak") ----------
# He bobs down, pops up onto his toes with a squeak (beak open, eyes squeezed happy), flaps his flippers and settles;
# every third press he squeaks twice. penguin_prop.gd's pose() places every named part from the press count and the
# time since the press, and sounds() says when each sound goes, so every screen plays the same thing.
static var PenguinProp: GDScript:
	get: return Kits.of("penguin_prop")


func _build_squeak() -> void:
	var parts := {}
	for nm in ["Body", "Feet", "EyeL", "EyeR", "HappyL", "HappyR", "BeakUpper", "BeakLower", "FlipperL", "FlipperR", "Cap"]:
		var nd := holder.find_child(nm, true, false) as Node3D
		if nd != null and not is_ancestor_of(nd) and nd.has_meta("pivot"):
			parts[nm] = nd
	_p["sg_parts"] = parts


func _squeak(n: int) -> void:
	if (_p.get("sg_parts", {}) as Dictionary).is_empty():
		return
	_p["sg_n"] = n
	_p["sg_last"] = -1.0
	var t: float = PenguinProp.length(n)
	var tw := _tween("squeak")
	tw.tween_method(_squeak_pose, 0.0, t, t)


func _squeak_pose(t: float) -> void:
	var n: int = _p.get("sg_n", 1)
	var last: float = _p.get("sg_last", -1.0)
	_p["sg_last"] = t
	for s: Array in PenguinProp.sounds(n):
		if last < float(s[0]) and t >= float(s[0]):
			_sound(s[1], s[2], s[3])
	PenguinProp.pose(_p["sg_parts"], t, n)


# ---------- "HP" the printer (printer_prop.gd, Ted, Dec 11: "it will say HP on it") ----------
# The page in the tray goes back inside, the printer whirrs, and a fresh one slides out of the slot and lands in the
# tray while the status light blinks. All from the time since the press (printer_prop.gd's sheet_at / led_on).
static var PrinterProp: GDScript:
	get: return Kits.of("printer_prop")


func _build_print() -> void:
	var sheets := []
	for c in holder.find_children("Sheet*", "Node3D", true, false):
		if not is_ancestor_of(c):
			sheets.append([c, (c as Node3D).transform])
	_p["pr_sheets"] = sheets
	var leds := []
	for c in holder.find_children("Led*", "Node3D", true, false):
		if not is_ancestor_of(c):
			leds.append(c)
	_p["pr_leds"] = leds


func _print() -> void:
	var tw := _tween("print")
	tw.tween_method(_print_at, 0.0, PrinterProp.PRINT_TIME, PrinterProp.PRINT_TIME)
	tw.tween_callback(_print_at.bind(PrinterProp.PRINT_TIME))
	_sound("print_run", -9.0)


func _print_at(t: float) -> void:
	var off: Vector3 = PrinterProp.sheet_at(t)
	for g: Array in _p.get("pr_sheets", []):
		var nd: Node3D = g[0]
		if is_instance_valid(nd):
			nd.transform = Transform3D(Basis(), off) * (g[1] as Transform3D)
	var lit: bool = PrinterProp.led_on(t)
	for nd: Node3D in _p.get("pr_leds", []):
		if is_instance_valid(nd):
			nd.visible = lit


# ---------- the bookshelves (bookshelves.gd, Ted, Dec 20) ----------
# A book flies, bites, opens a secret, falls over with its neighbours or tugs at its chain, by the style of the shelf.
# bookshelves.gd's pose() places every moving book from the time since the press, so every screen shows the same; at the
# end each is back exactly on its shelf.
static var Bookshelves: GDScript:
	get: return Kits.of("bookshelves")


func _build_shelf_act() -> void:
	var acts := {}
	for c in holder.find_children("Act_*", "Node3D", true, false):
		if not is_ancestor_of(c):
			c.set_meta("rest", (c as Node3D).transform)
			acts[String(c.name).trim_prefix("Act_")] = c
	_p["acts"] = acts


# The tools (tool_props.gd): each kind says what plays when and where every part is t seconds in.
func _tool_act() -> void:
	if not _find_acts():
		return
	_p["act_last"] = -1.0
	if ShopKit.turns(e["kind"]) > 1:
		_hush()   # (a wooden cutout has one voice: Dec 29)
	(_p["acts"]["Body"] as Node3D).set_meta("n", presses)   # (which press this is: camera_props.gd shows another picture each time)
	var T: float = _tool_kit().TIME[e["kind"]]
	_tween("tool").tween_method(_tool_act_at, 0.0, T, T)


# The skeleton in the decorated coffin (Dec 26, coffin_dance.gd). A press while he is up doesn't start him over from his pillow: he
# goes on from there.
func _dance() -> void:
	if not _p.has("acts"):
		_p["acts"] = CoffinDance.wake(holder)
	if (_p["acts"] as Dictionary).is_empty():
		return
	var box: Node3D = _p["acts"]["Dancer"]
	var was: float = box.get_meta("t", 0.0)
	var from: float = CoffinDance.again(was)
	if was > 0.0 and from != was:
		box.set_meta("from", box.get_meta("now"))
		box.set_meta("since", from)
	_p["act_last"] = from - 0.001
	var T: float = CoffinDance.TIME[e["kind"]]
	_tween("tool").tween_method(_tool_act_at, from, T, T - from)


# One that stays as it is left (Dec 22, yard_props.gd TOGGLES): from as far open as it is now to all the way there or back.
func _toggle_act(shut: bool) -> void:
	if not _find_acts():
		return
	var tw := _tween("tool")   # (whatever it was still doing)
	var from: float = _p.get("open", 1.0)
	var to := 0.0 if shut else 1.0
	if quiet or is_equal_approx(from, to):
		tw.kill()
		_toggle_to(to)
		return
	_p["act_last"] = -1.0
	var T: float = _tool_kit().TIME[e["kind"]] * absf(to - from)
	tw.tween_method(_toggle_at.bind(from, to), 0.0, 1.0, T)


func _toggle_at(x: float, from: float, to: float) -> void:
	var last: float = _p.get("act_last", -1.0)
	_p["act_last"] = x
	for s: Array in _tool_kit().toggle_sounds(e["kind"], to > from):
		if last < float(s[0]) and x >= float(s[0]):
			_sound(s[1], s[2], Vector3(0, float(_tool_kit().SPECS[id][1].y) * 0.7, 0))
	_toggle_to(to if x >= 1.0 else lerpf(from, to, _tool_kit().ease_of(e["kind"], to > from, x)))


func _toggle_to(u: float) -> void:
	_p["open"] = u
	_tool_kit().toggle(id.get_slice("!", 0).get_slice("^", 0).get_slice("#", 0).get_slice("@", 0), _p["acts"], u)


# What goes on sounding while a toggle is at 0 (town_props.gd HUMS: a grill's fire), as the beehive's buzz does.
func _hum(on: bool) -> void:
	if _p.has("hum"):
		(_p["hum"] as Node).queue_free()
		_p.erase("hum")
	var h: Array = TownProps.HUMS.get(e["kind"], [])
	if not on or h.is_empty() or quiet or not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var asp := AudioStreamPlayer3D.new()
	Sfx.put(asp, Sounds.get_sound(h[0]))
	asp.volume_db = -60.0
	asp.unit_size = 4.0
	asp.max_distance = 30.0
	asp.position = Vector3(0, 0.9, 0)
	add_child(asp)
	_p["hum"] = asp
	asp.play()
	var tw := asp.create_tween()
	tw.tween_interval(h[1])
	tw.tween_property(asp, "volume_db", h[2], 0.4)


func _find_acts() -> bool:
	var acts := {}
	if not _p.has("acts"):
		for c: Node3D in holder.find_children("Act_*", "Node3D", true, false):
			if not is_ancestor_of(c):
				c.set_meta("rest", c.transform)
				c.set_meta("shown", c.visible)
				acts[String(c.name).trim_prefix("Act_")] = c
		_p["acts"] = acts
	return (_p["acts"] as Dictionary).has("Body")


var _kit: GDScript     # (asked for in every frame of a move)

func _tool_kit() -> GDScript:
	if _kit == null:
		_kit = _whose()
	return _kit


func _whose() -> GDScript:   # (medieval_props.gd works the same way: Dec 21)
	if id.begins_with("sport_"):
		return SportsProps   # (Dec 21)
	if SandboxProps.act(id) != "":
		return SandboxProps   # (Dec 22)
	if YardProps.has(id):
		return YardProps   # (Dec 22)
	if LostProps.has(id):
		return LostProps   # (Dec 28)
	if id.begins_with("fruit_"):
		return TropicalFruit   # (Dec 23)
	if id.begins_with("pool_"):
		return PoolProps   # (Dec 24)
	if TownProps.has(id):
		return TownProps   # (Dec 25)
	if OfficeProps.has(id):
		return OfficeProps   # (Dec 26)
	if Sandcastle.has(id):
		return Sandcastle   # (Dec 25)
	if FlatTV.has(id):
		return FlatTV   # (Dec 25)
	if ElectronicsProps.has(id):
		return ElectronicsProps   # (Dec 26)
	if ClockProps.has(id):
		return ClockProps   # (Dec 26)
	if ToyProps.has(id):
		return ToyProps   # (Dec 27)
	if HouseholdProps.has(id):
		return HouseholdProps   # (Dec 27)
	if PropaneProp.has(id):
		return PropaneProp   # (Dec 27)
	if ShopKit.has(id):
		return ShopKit   # (Dec 27)
	if CoffinDance.has(id):
		return CoffinDance   # (Dec 26)
	if id.begins_with(Outhouse.PROP):
		return Outhouse   # (Dec 21)
	return MedievalProps if id.begins_with("med_") else ToolProps


func _tool_act_at(t: float) -> void:
	var last: float = _p.get("act_last", -1.0)
	_p["act_last"] = t
	for s: Array in PoolProps.sounds(e["kind"], presses) if PoolProps.TURNS.has(e["kind"]) else (ShopKit.sounds(e["kind"], presses) if ShopKit.has(e["kind"]) else _tool_kit().sounds(e["kind"])):
		if last < float(s[0]) and t >= float(s[0]):
			_sound(s[1], s[2], Vector3(0, 0.3, 0))
	_tool_kit().pose(id.get_slice("!", 0).get_slice("^", 0).get_slice("#", 0).get_slice("@", 0), _p["acts"], t)


# One that comes back another way than it went (Dec 27, household_props.gd TWO_WAY: the closet): from wherever it is, to the end of that way.
func _two_way(on: bool) -> void:
	if not _find_acts():
		return
	_hush()
	var kit := _tool_kit()
	var tw := _tween("tool")   # (whatever it was still doing)
	var T: float = kit.way_time(e["kind"], on)
	var from: Array = kit.now(id, _p["acts"])
	if quiet:
		tw.kill()
		kit.go(id, _p["acts"], on, T, from)
		return
	_p["act_last"] = -1.0
	tw.tween_method(_two_way_at.bind(on, from), 0.0, T, T)


func _two_way_at(t: float, on: bool, from: Array) -> void:
	var last: float = _p.get("act_last", -1.0)
	_p["act_last"] = t
	for s: Array in _tool_kit().way_sounds(e["kind"], on):
		if last < float(s[0]) and t >= float(s[0]):
			_sound(s[1], s[2], Vector3(0, 1.2, 0.2))
	_tool_kit().go(id, _p["acts"], on, t, from)


func _shelf_act() -> void:
	if (_p.get("acts", {}) as Dictionary).is_empty():
		return
	_p["act_last"] = -1.0
	var T: float = Bookshelves.ACT_TIME[e["kind"]]
	if e["kind"] == "secret":
		_hush()   # (real recordings: Dec 30)
	var tw := _tween("shelf")
	tw.tween_method(_shelf_act_at, 0.0, T, T)


func _shelf_act_at(t: float) -> void:
	var last: float = _p.get("act_last", -1.0)
	_p["act_last"] = t
	for s: Array in Bookshelves.sounds(e["kind"]):
		if last < float(s[0]) and t >= float(s[0]):
			_sound(s[1], s[2], Vector3(0, 0.9, 0.2))
	Bookshelves.pose(e["kind"], _p["acts"], t)


# ---------- the disco ball prop (disco.gd; Sara, Dec 13: "It should sparkle and reflect light and maybe spin") ----------
# A toggle. On: the ball eases into a slow turn (DISCO_PERIOD a turn), its tiles take the gentle "spinning" mirror
# material (wide, soft glints held under the glow threshold, and tiles twinkling slowly on their own), a few soft star
# glints come and go round it, and a light inside throws the ball's spots round the room, turning with it. Off: it eases
# to a stop and goes back to its own look. Flicker rule: every glint lasts well over a second, nothing pulses faster
# than ~0.2 Hz, the spots sweep at the ball's own slow pace, and nothing glows past the threshold.
static var DiscoBall: GDScript:
	get: return Kits.of("disco")
const DISCO_PERIOD := 26.0
const DISCO_SPOTS := 5.0


func _build_disco() -> void:
	var parts := []
	for nm in ["Tiles", "Core"]:
		var nd := holder.find_child(nm, false, false) as MeshInstance3D
		if nd != null:
			parts.append(nd)
	if parts.is_empty():
		return
	var at := Vector3(0.0, DiscoBall.PROP_R, 0.0)
	_p["dc_parts"] = parts
	_p["dc_own"] = (parts[0] as MeshInstance3D).material_override
	var pv := _pivot_for(parts, at)
	_p["dc_spin"] = pv
	_p["dc_speed"] = 0.0
	var l := OmniLight3D.new()
	l.name = "DiscoSpots"
	l.light_color = Color(1.0, 0.98, 0.94)
	l.light_energy = 0.0
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.omni_range = 9.0
	l.omni_attenuation = 1.2
	l.light_projector = DiscoBall.spot_texture()
	DiscoBall.use_projector_filter()
	l.shadow_enabled = true   # (never "dual paraboloid": disco.gd says why)
	l.shadow_bias = 0.08
	l.visible = false
	pv.add_child(l)
	_p["dc_light"] = l
	var stars: MultiMeshInstance3D = DiscoBall.sparkle_stars(DiscoBall.PROP_R)
	stars.visible = false
	pv.add_child(stars)
	_p["dc_stars"] = stars


func _disco(on: bool) -> void:
	if not _p.has("dc_spin"):
		return
	_p["dc_on"] = on
	var parts: Array = _p["dc_parts"]
	var l: OmniLight3D = _p["dc_light"]
	(parts[0] as MeshInstance3D).material_override = DiscoBall.spin_material() if on else _p["dc_own"]
	for mi: MeshInstance3D in parts:   # (the light sits inside the ball: it must not shade its own spots)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	(_p["dc_stars"] as Node3D).visible = on
	var t := _tween("disco")
	if on:
		l.visible = true
		t.tween_property(l, "light_energy", DISCO_SPOTS, 1.2 if not quiet else 0.0)
		_sound("disco_on", -14.0, Vector3(0.0, DiscoBall.PROP_R, 0.0))
	else:
		t.tween_property(l, "light_energy", 0.0, 0.8 if not quiet else 0.0)
		t.tween_callback(l.hide)


func _step_disco(delta: float) -> void:
	var on: bool = _p.get("dc_on", false)
	var want := TAU / DISCO_PERIOD if on else 0.0
	var sp: float = _p["dc_speed"]
	sp = move_toward(sp, want, delta * want * 0.5 if on else delta * TAU / DISCO_PERIOD * 0.6)   # (about 2 s to spin up, 1.7 to stop)
	if quiet:
		sp = want
	_p["dc_speed"] = sp
	if sp > 0.0:
		var pv: Node3D = _p["dc_spin"]
		pv.rotation.y = fposmod(pv.rotation.y + sp * delta, TAU)


# ---------- the snow angel and snow demon (classic_props.gd _snowman; Sara, Dec 13: "have the snow angel have musical
# notes above its head and sing a choir song and maybe the demon can throw snowballs") ----------
# The angel sways gently and sings a short choir phrase (synthesized: four voices on "ah", prop_anim_sounds.gd "carol")
# while golden notes float up from over its halo, drifting and fading. The demon cackles, leans back and lets fly three
# snowballs one after another (looks only: they never hit anything), each bursting into a puff of snow where it lands.
const CAROL_TIME := 4.4
const NOTE_GOLD := Color(1.0, 0.86, 0.42)


func _build_snowman() -> void:
	var parts := []
	for c in holder.get_children():
		if c is MeshInstance3D:
			parts.append(c)
	_p["sm_pivot"] = _pivot_for(parts, Vector3.ZERO)


func _carol() -> void:
	var pv: Node3D = _p.get("sm_pivot")
	if pv == null:
		return
	var tw := _tween("carol")
	tw.tween_method(func(t: float) -> void:
		var k := sin(PI * minf(t / CAROL_TIME, 1.0))
		pv.rotation = Vector3(0.0, 0.0, 0.055 * sin(t * TAU / 2.2) * k), 0.0, CAROL_TIME, CAROL_TIME)
	_sound("carol", -9.0, Vector3(0.0, 1.2, 0.0))
	for i in 7:
		var note := MeshInstance3D.new()
		note.mesh = CPP.note_mesh(i % 3 == 2)
		note.material_override = _note_mat()
		note.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		note.scale = Vector3.ONE * 0.001
		note.visible = false
		add_child(note)
		var side := -1.0 if i % 2 == 0 else 1.0
		var start := Vector3(side * _rng.randf_range(0.04, 0.16), 1.5, _rng.randf_range(-0.05, 0.08))
		var nt := create_tween()
		nt.tween_interval(0.15 + 0.55 * i)
		nt.tween_callback(note.show)
		nt.tween_method(func(f: float) -> void:
			var pop := minf(f / 0.12, 1.0) * (1.0 - smoothstep(0.75, 1.0, f))
			note.position = start + Vector3(side * 0.18 * sin(f * 4.0 + i) * f, 0.75 * f, 0.0)
			note.rotation = Vector3(0.0, 0.0, 0.3 * sin(f * 5.0 + i))
			note.scale = Vector3.ONE * maxf(pop, 0.001) * 1.0, 0.0, 1.0, 2.4)
		nt.tween_callback(note.queue_free)


func _note_mat() -> StandardMaterial3D:
	if not _p.has("note_mat"):
		var m := StandardMaterial3D.new()
		m.albedo_color = NOTE_GOLD
		m.metallic = 0.5
		m.roughness = 0.35
		m.emission_enabled = true
		m.emission = NOTE_GOLD
		m.emission_energy_multiplier = 0.35   # (a soft glow, well under the threshold)
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_p["note_mat"] = m
	return _p["note_mat"]


const PELT_GAP := 0.75   # s between throws


func _pelt() -> void:
	var pv: Node3D = _p.get("sm_pivot")
	if pv == null:
		return
	_sound("cackle", -10.0, Vector3(0.0, 1.2, 0.0))
	var tw := _tween("pelt")
	for i in 3:
		tw.tween_property(pv, "rotation:x", -0.13, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)   # wind up
		tw.tween_property(pv, "rotation:x", 0.16, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)     # and throw
		tw.tween_callback(_throw_snowball.bind(i))
		tw.tween_property(pv, "rotation:x", 0.0, PELT_GAP - 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _throw_snowball(i: int) -> void:
	var ball := MeshInstance3D.new()
	ball.mesh = CPP.little_snowball()
	ball.material_override = CPP._snow_mat()
	add_child(ball)
	var from := Vector3(-0.62, 1.12, 0.12)
	var to := Vector3(_rng.randf_range(-0.9, 0.5), 0.05, _rng.randf_range(3.2, 4.6))
	var flight := 0.6
	_sound("whoosh", -14.0, from)
	var bt := create_tween()
	bt.tween_method(func(f: float) -> void:
		ball.position = from.lerp(to, f) + Vector3(0.0, 1.0 * 4.0 * f * (1.0 - f), 0.0)
		ball.rotation = Vector3(f * 9.0, f * 4.0, 0.0), 0.0, 1.0, flight)
	bt.tween_callback(func() -> void:
		_sound("snow_splat", -11.0, to)
		ball.rotation = Vector3.ZERO
		ball.position = to + Vector3(0.0, -0.04, 0.0))
	bt.tween_property(ball, "scale", Vector3(2.4, 0.35, 2.4), 0.08)   # it bursts flat
	bt.tween_interval(0.9)
	bt.tween_property(ball, "scale", Vector3(0.01, 0.01, 0.01), 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	bt.tween_callback(ball.queue_free)
	for k in 5:   # and a few lumps fly off it
		var lump := MeshInstance3D.new()
		lump.mesh = ball.mesh
		lump.material_override = ball.material_override
		lump.visible = false
		lump.scale = Vector3.ONE * 0.45
		add_child(lump)
		var a := TAU * (k + _rng.randf() * 0.5) / 5.0
		var out := Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(0.25, 0.45)
		var lt := create_tween()
		lt.tween_interval(flight)
		lt.tween_callback(lump.show)
		lt.tween_method(func(f: float) -> void:
			lump.position = to + out * f + Vector3(0.0, 0.25 * 4.0 * f * (1.0 - f), 0.0), 0.0, 1.0, 0.35)
		lt.tween_property(lump, "scale", Vector3.ONE * 0.01, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		lt.tween_callback(lump.queue_free)


# ---------- the fire extinguisher (fire_extinguisher.gd; Ted's wife, Dec 15: "When e is pressed some flame retardant
# foam should shoot out of the nozzle") ----------
# The pin slides out, the horn lifts to aim and the lever squeezes down; foam_spray.gd throws the foam from a marker at
# the horn's mouth, so the stream follows the horn as it sweeps. Every pose comes from the time since the press
# (FireExt.pose_at). A press while it's still spraying carries straight on from the aim (the pin is already out) and
# the older spray stops sending foam. Looks only.
static var FireExt: GDScript:
	get: return Kits.of("fire_extinguisher")
const FoamSpray = preload("res://scripts/foam_spray.gd")


func _build_foam() -> void:
	var grab := func(pre: String) -> Array:
		var out := []
		for c in holder.find_children(pre + "*", "MeshInstance3D", true, false):
			if not is_ancestor_of(c):
				out.append(c)
		return out
	_p["fe_pin"] = _pivot_for(grab.call("Pin"), Vector3.ZERO)
	_p["fe_lever"] = _pivot_for(grab.call("Lever"), FireExt.LEVER_HINGE)
	_p["fe_horn"] = _pivot_for(grab.call("Horn"), FireExt.HORN_PIVOT)
	_p["fe_needle"] = _pivot_for(grab.call("Needle"), FireExt.GAUGE_C)
	var m := Node3D.new()
	m.name = "FoamMouth"
	(_p["fe_horn"] as Node3D).add_child(m)
	m.position = FireExt.mouth_rest() - FireExt.HORN_PIVOT
	_p["fe_mouth"] = m


func _foam() -> void:
	if not _p.has("fe_mouth"):
		return
	var running: bool = _tw.has("foam") and (_tw["foam"] as Tween).is_valid() and float(_p.get("fe_t", 99.0)) < FireExt.SPRAY_TO
	var t0: float = FireExt.SPRAY_FROM if running else 0.0
	var old = _p.get("fe_spray")
	if old != null and is_instance_valid(old):
		old.stop()
	var tw := _tween("foam")
	tw.tween_method(_foam_at, t0, FireExt.ANIM_TIME, FireExt.ANIM_TIME - t0)
	var s := FoamSpray.new()
	s.name = "FoamSpray"
	add_child(s)
	s.setup(_p["fe_mouth"], FireExt.SPRAY_FROM - t0, int(load("res://scripts/effects.gd").quality))
	_p["fe_spray"] = s
	for c in get_children():   # (one hiss at a time: the newer press's carries on)
		if c is AudioStreamPlayer3D and c.has_meta("foam"):
			c.queue_free()
	var before := get_child_count()
	_sound("foam_more" if running else "foam_spray", -9.0, FireExt.mouth_rest())
	if get_child_count() > before:
		get_child(-1).set_meta("foam", true)


func _foam_at(t: float) -> void:
	_p["fe_t"] = t
	var p: Array = FireExt.pose_at(t)
	(_p["fe_pin"] as Node3D).position = Vector3(p[0], 0.0, 0.0)
	(_p["fe_lever"] as Node3D).transform = Transform3D(Basis(Vector3.RIGHT, -p[1]), FireExt.LEVER_HINGE)
	(_p["fe_horn"] as Node3D).transform = Transform3D(Basis(Vector3.UP, p[3]) * Basis(Vector3.RIGHT, -p[2]), FireExt.HORN_PIVOT)
	(_p["fe_needle"] as Node3D).transform = Transform3D(Basis(FireExt.gauge_axis(), p[4]), FireExt.GAUGE_C)
