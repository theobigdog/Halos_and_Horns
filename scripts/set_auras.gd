# Full-set auras (Ted, Dec 16: "particle effects only. I think the set should have to include all pieces (with the
# exception of skin color) to be valid for this effect... Every nice set that includes specific pieces for all slots,
# sans Skin (color) should have a unique aura effect"; then "remember to factor flame into the demon's auras"). Looks
# only: no gameplay, no sound, no light.
#   - **Who qualifies** (`full_set`): head, upper and lower all one character's, its own crown (Characters.set_crown:
#     its CROWN, SET_CROWNS, "none" for BARE_CROWN), and its own blessing or flame (Characters.OWN_TRAILS; OLD_TRAILS: the one before it). The skin
#     colour is ignored. A character with no crown or no blessing/flame of its own has no full set.
#   - **Which ones glow** (`AURAS`): one entry per character, so an angel's aura later is one line. `look` picks the
#     shader's branch (0 is a plain one coloured by `colors`, `shape` 0 soft dot / 1 four-pointed glint: an entry
#     with look 0 needs no shader work); `parts` how many sprites of each of the look's parts.
#   - **Nothing sent:** the body is dressed from the outfit every game already has (s_looks), in Characters._build
#     (`dress`), so everyone who sees the body sees its aura.
#   - **Never a giveaway:** it shows only while the body belongs to a player (a "snow_walker" up the tree: the player,
#     everyone else's copy of them, a minion) who is not disguised (`possessed_type` / `form`), not invisible
#     (`_vanished`, `vanish_time`) and shown; or in the Wardrobe's preview (a Wardrobe.Preview up the tree, or a node
#     with meta "set_aura_stage"). Not on the title, the Wardrobe's baked pictures or the tools (`preview` forces it).
#     **Minions show it too** (ON_MINIONS): a minion is a decoy dressed as its owner, and everyone else's game can't
#     tell it from the demon (net_game lists it like any demon and gives it its owner's power-up aura for the same
#     reason), so an aura missing from it would only unmask it on its owner's screen and nowhere else.
#   - **Cheap:** ONE MultiMesh of camera-facing quads a body (54-58 at most here; Low graphics about half), every one
#     placed and moved in the shader from TIME and its own random numbers (INSTANCE_CUSTOM), no instance uniforms, no
#     particle systems. The script only keeps where the body has been and switches it off and on.
#   - **Left behind** (Ted, Dec 17: "as they ran, the particles wouldn't really stick with them, but be left behind to
#     dissipate"): every sprite with a life (age 0..1 over P seconds) stays where the body was when it was born: the
#     script keeps the body's world position and yaw every HIST_DT seconds for HIST_N samples (a uniform array in the
#     body's own copy of the aura's material: the shader is shared, the copy only carries that array), and the shader
#     moves each sprite by where the body was `ago` (= age * P) seconds back. Standing still, nothing moves at all, so a
#     standing aura looks exactly as it was built. A part can stay with the body (`trail = 0.0`: orbits, rings) or set
#     its own `ago`; `aura_speed(ago)` is how fast the body went then (for "only while running" / "only standing").
#     `aura_went(ago)` is which way as well, up and down too, along the body's own axes (what is left behind in the air).
#   - **Trails, nothing pinned** (Ted, Dec 17, v0.15.1: "They should have a standard look for when the player is
#     stationary, and then leave trails of their stuff wherever they go, and none of their particle effects should stay
#     fixed right around them"): a part with no life of its own (an orbit, a ring, the cards round the Swindler) says
#     `trail = 0.0` and is SHED while the body moves: each sprite lives short lives of `shed` seconds (1.2 by default)
#     and, moving, is drawn where the body was when its life began, fading out as the body goes on, so a ring leaves
#     copies of itself along the path. Standing, it is exactly as built (the shed lives don't show: no fading). A part
#     placed by hand says `trail = -1.0` and nothing moves it: only the Doom Herald's ring of blades stays round a
#     running body (Ted: "already good as-is"), and the Storm Seraph's arcs, which find their clouds themselves.
#   - **Ground marks** (Ted, same note: the oil slicks "stay floating in the air when the demon is in the air. They
#     should only show up when he takes steps on the ground"): the script also keeps, for each remembered place,
#     whether the body stood on the ground there (the rig's own `_air`, which picks the jump pose; `hist_g`). A part
#     that lies on the ground or comes up out of it says `ground = 1.0` and shows only where the body stood on the
#     ground when it was born (shed: when that life began); one born in the air never shows. `patch = R` lays a patch of
#     radius R flat on the ground where it was left (drawn as the ellipse it makes from the camera, pulled toward the
#     camera so the ground never cuts it: the Prismatic Fiend's slicks, the Water Elemental's puddle).
#   - **Gentle:** no flashes: every sprite fades in and out over a good part of its life, twinkles are under 1 Hz and
#     shallow, sprites never shrink below ~2 px (they dim instead) and fade out past ~35 m. Premultiplied alpha,
#     fog_disabled (map_fx.gd's lesson: fog over a premul quad draws its square).
#   - **Out of a moving part** (Dec 30, the Road Captain's sparks out of his tailpipes): an aura file may name the parts of
#     the body its sprites come from (FOLLOW: [a node's name, a way on from it, a point in its space, where that is in rig
#     metres on a standing body, for a body without it, and how many seconds it lags, so that what is in the air already
#     isn't whipped about]) and the uniform they go to (FOLLOW_AS: a vec3 array its HELPERS declare): where each is now,
#     in the aura's own space, every frame.
#   - The demons' auras echo their own flames (effects.gd FLY_FIRE_SHADER: the same ramps and shapes). Since Dec 17
#     every aura but the Magma Golem's (LOOK 2, still inline) has a file of its own in scripts/auras/.
# Use: Characters._build calls SetAuras.dress(rig, outfit, role). Tools: SetAuras.preview = true.
extends Node3D

const Effects = preload("res://scripts/effects.gd")

# character (Characters.body_piece of the head) -> its aura. Sizes and counts are first guesses, by eye.
const AURAS := {
	# demons (Ted to look these four over before the rest are built)
	"InfernalDragon": {"file": "res://scripts/auras/infernal_dragon.gd"},
	"MagmaGolem": {"look": 2, "parts": [14, 20, 9], "label": "Lava sputter"},             # gobs hopping, embers, drips (thinned Dec 17)
	"PrismaticFiend": {"file": "res://scripts/auras/prismatic_fiend.gd"},
	"FrostDemon": {"file": "res://scripts/auras/frost_demon.gd"},
	# Ted, Dec 16 (after the first four): "every set that has a complete set will receive this aura". The rest each have
	# a file of their own in scripts/auras/ (PARTS, LABEL, the shader's HELPERS / VERTEX / FRAGMENT for its LOOK 100
	# branch; every file's header says what its code can use).
	# angels
	"StormSeraph": {"file": "res://scripts/auras/storm_seraph.gd"},
	"GlassSaint": {"file": "res://scripts/auras/glass_saint.gd"},
	"PrismaticSeraph": {"file": "res://scripts/auras/prismatic_seraph.gd"},
	"RisingPhoenix": {"file": "res://scripts/auras/rising_phoenix.gd"},
	"PegasusKnight": {"file": "res://scripts/auras/pegasus_knight.gd"},
	"DoomHerald": {"file": "res://scripts/auras/doom_herald.gd"},
	"LanternGuide": {"file": "res://scripts/auras/lantern_guide.gd"},
	"Alchemist": {"file": "res://scripts/auras/alchemist.gd"},
	"VeiledWarden": {"file": "res://scripts/auras/veiled_warden.gd"},
	"SquirrelAngel": {"file": "res://scripts/auras/squirrel_angel.gd"},
	# (Ted, Dec 17: the Rainbow Keeper and the Sugarwing Seraph got blessings of their own, so full sets and auras)
	"RainbowKeeper": {"file": "res://scripts/auras/rainbow_keeper.gd"},
	"SugarwingSeraph": {"file": "res://scripts/auras/sugarwing_seraph.gd"},
	# (Dec 22: the six new angels)
	"Harpist": {"file": "res://scripts/auras/harpist.gd"},
	"MoonPriestess": {"file": "res://scripts/auras/moon_priestess.gd"},
	"NightGuardian": {"file": "res://scripts/auras/night_guardian.gd"},
	"RoadCaptain": {"file": "res://scripts/auras/road_captain.gd"},
	"DiscoAngel": {"file": "res://scripts/auras/disco_angel.gd"},
	"SnowAngel": {"file": "res://scripts/auras/snow_angel.gd"},
	"TheoAngel": {"file": "res://scripts/auras/theo_angel.gd"},   # (Dec 23)
	"CadetAngel": {"file": "res://scripts/auras/cadet_angel.gd"},   # (Dec 26)
	"DjinnAngel": {"file": "res://scripts/auras/djinn_angel.gd"},   # (Dec 31)
	"Valkyrie": {"file": "res://scripts/auras/valkyrie.gd"},
	# demons
	"SkunkDemon": {"file": "res://scripts/auras/skunk_demon.gd"},
	"FoxfireSwindler": {"file": "res://scripts/auras/foxfire_swindler.gd"},
	"DeepLure": {"file": "res://scripts/auras/deep_lure.gd"},
	"ElementalWater": {"file": "res://scripts/auras/elemental_water.gd"},
	"VenomDemon": {"file": "res://scripts/auras/venom_demon.gd"},
	"LanternGhost": {"file": "res://scripts/auras/lantern_ghost.gd"},
	"BogBrute": {"file": "res://scripts/auras/bog_brute.gd"},
	"TheoDemon": {"file": "res://scripts/auras/theo_demon.gd"},
	"CadetDemon": {"file": "res://scripts/auras/cadet_demon.gd"},   # (Dec 26)
	"DjinnDemon": {"file": "res://scripts/auras/djinn_demon.gd"},   # (Dec 31)
	"Siren": {"file": "res://scripts/auras/siren.gd"},
	# (Dec 23: the owner-only pair; which game lists them is that set's own business, every game draws them)
	"SaraAngel": {"file": "res://scripts/auras/fairy_ring.gd"},
	"SaraDemon": {"file": "res://scripts/auras/smoldering.gd"},
}
const ON_MINIONS := true        # (see the header: false would unmask a minion on its owner's screen only)
const HIST_DT := 0.1            # s between the remembered places
const HIST_N := 64              # how many (6.4 s: the longest life of any sprite here; older ones keep the oldest place)
const JUMP := 6.0               # m in one frame: a teleport (respawn, ride, tool), not running: forget the trail
const LOW_SHARE := 0.55         # sprites kept on Low graphics
const BOX := AABB(Vector3(-1.4, -0.4, -1.4), Vector3(2.8, 3.0, 2.8))   # (rig metres: everything the shader can place)

static var preview := false     # tools: show it with no player or Wardrobe round it
static var _shaders := {}       # look -> Shader
static var _mats := {}          # aura -> ShaderMaterial
static var _lock := Mutex.new()   # for these two: the body builder's thread asks as well. Never held while the engine is asked for something
static var _quad_mesh: QuadMesh

var aura := ""
var _mmi: MultiMeshInstance3D
var _walker: Node = null
var _stage := false
var _found := false
var _mat: ShaderMaterial          # this body's copy (its own trail)
var _of: ShaderMaterial           # the aura's own (dress)
var _hist := PackedVector4Array()  # [0] now, [i] (i - 1) * HIST_DT + _frac seconds ago: world position, yaw
var _frac := 0.0
var _speed := 0.0
var _rng := RandomNumberGenerator.new()
static var fake_run := Vector3.ZERO   # tools: the body's (rig-space) velocity to pretend it ran at, for a running preview
static var fake_air := 0.0            # tools: with fake_run, it left the ground this many seconds ago, rising fake_lift m
static var fake_lift := 0.0
var _gnd := PackedFloat32Array()      # (as _hist: 1 where the body stood on the ground, 0 in the air)
var _gpack := PackedVector4Array()    # (_gnd four to a vec4, as the shader takes it)
var _gdirty := true                   # (_gnd changed since it was last handed over)
var _aloft := false                   # flying, or not seen to land since (on_ground)
var _down := 0.0                      # ...s its rig has said "on the ground" again
var _follow := []                     # what its sprites come from (the aura file's FOLLOW): [node or null, its point, where it stands, its lag, where it was told to be last]
var _follow_as := ""                  # the shader's name for them


# ---------------- who qualifies ----------------

static func _chars() -> GDScript:
	return load("res://scripts/characters.gd")   # (loaded, not preloaded: characters.gd loads this one)


# The character whose full set this outfit is ("" if it isn't one): head, upper and lower that character's, its own
# crown and its own blessing / flame. The skin is never looked at.
static func full_set(o: Dictionary, role: String) -> String:
	var C := _chars()
	var head := str(o.get("head", ""))
	var h: String = C.body_piece(head)
	if h == "" or not C.is_tall(h):
		return ""
	if C.body_piece(str(o.get("upper", ""))) != h or C.body_piece(str(o.get("lower", ""))) != h:
		return ""
	var trail: String = C.own_trail(h, role)
	var worn := str(o.get("trail", ""))
	if trail == "" or worn == "" or (worn != trail and worn != str(C.OLD_TRAILS.get(h, ""))):
		return ""
	# (its crown: the head's own set crown, or its first's for a variant head: Vesper wears the Angler's lure)
	var crowns := [str(C.set_crown(head)), str(C.set_crown(h))].filter(func(c): return c != "")
	if crowns.is_empty() or not str(o.get("crown", "")) in crowns:
		return ""
	return h


# The aura this outfit shows ("" none): a full set whose character has one in AURAS.
static func aura_of(o: Dictionary, role: String) -> String:
	var h := full_set(o, role)
	return h if AURAS.has(h) else ""


# The Wardrobe's matching sets of a team that are full sets ([character, its label]): who could have an aura.
static func qualifying(role: String) -> Array:
	var out := []
	var seen := {}
	for e in _chars().matching_sets(role):
		var h := full_set(e[1], role)
		if h != "" and not seen.has(h):
			seen[h] = true
			out.append([h, e[0]])
	return out


# Dresses a body built for this outfit with its aura, if it has one (Characters._build; any thread: the sprites are
# made when it enters the tree). Returns the body.
static func dress(rig: Node3D, o: Dictionary, role: String) -> Node3D:
	if rig == null:
		return rig
	var a := aura_of(o, role)
	if a == "":
		return rig
	var n: Node3D = load("res://scripts/set_auras.gd").new()
	n.name = "SetAura"
	n.aura = a
	n._of = material(a)   # (here, on the builder's thread: the engine reads its shader's text through, up to 0.2 s of the frame the body came in, Dec 26)
	rig.add_child(n)
	if a == "RainbowKeeper":
		# (Ted, Dec 17: her ribbon of rainbow "only comes out with the full outfit": it's part of her aura now)
		var sks := rig.find_children("*", "Skeleton3D", true, false)
		if not sks.is_empty():
			load("res://scripts/tall/rainbow_trail.gd").attach(sks[0])
	return rig


# Hidden from view, or looking like a prop: then no aura (it would give a demon away). As frost_trail.gd.
static func hidden_for(w: Node) -> bool:
	if w == null:
		return true
	for field in ["possessed_type", "form"]:
		var v = w.get(field)
		if v != null and str(v) != "":
			return true
	if w.get("_vanished") == true:
		return true
	var vt = w.get("vanish_time")
	return vt != null and float(vt) > 0.0


static func _is_minion(w: Node) -> bool:
	var s = w.get_script()
	return s is Script and (s as Script).resource_path.ends_with("/minion.gd")


# ---------------- drawing ----------------

# An aura's entry, with what its own file says (PARTS, LABEL) folded in.
static func spec_of(a: String) -> Dictionary:
	var spec: Dictionary = (AURAS.get(a, {"look": 0}) as Dictionary).duplicate()
	if spec.has("file"):
		var cm: Dictionary = (load(str(spec["file"])) as GDScript).get_script_constant_map()
		spec["parts"] = cm.get("PARTS", [24])
		spec["label"] = cm.get("LABEL", "")
		spec["follow"] = cm.get("FOLLOW", [])
		spec["follow_as"] = cm.get("FOLLOW_AS", "")
	return spec


static func material(a: String) -> ShaderMaterial:
	var m: ShaderMaterial = _kept(_mats, a)
	if m != null:
		return m
	var spec: Dictionary = spec_of(a)
	var look = int(spec.get("look", 0))
	if spec.has("file"):
		look = str(spec["file"])   # (an aura of its own: its branch is LOOK 100, its code in its own file)
	var sh: Shader = _kept(_shaders, look)
	if sh == null:
		sh = Shader.new()
		if look is String:
			var cm: Dictionary = (load(look) as GDScript).get_script_constant_map()
			sh.code = SHADER.replace("const int LOOK = 0;", "const int LOOK = 100;") \
					.replace("// @HELPERS", str(cm.get("HELPERS", ""))) \
					.replace("// @VERTEX", str(cm.get("VERTEX", ""))).replace("// @FRAGMENT", str(cm.get("FRAGMENT", "")))
		else:
			sh.code = SHADER.replace("const int LOOK = 0;", "const int LOOK = %d;" % look)
		sh = _kept(_shaders, look, sh)
	m = ShaderMaterial.new()
	m.shader = sh
	m.render_priority = 1
	var cols: Array = spec.get("colors", [])
	if cols.size() > 0:
		m.set_shader_parameter("col_a", Color(cols[0]))
		m.set_shader_parameter("col_b", Color(cols[mini(1, cols.size() - 1)]))
	m.set_shader_parameter("shape", float(spec.get("shape", 0)))
	return _kept(_mats, a, m)


# What `d` holds under `k`; if nothing, `new` from now on (two threads may have made it at once: the first one's stays).
static func _kept(d: Dictionary, k: Variant, new: Resource = null) -> Resource:
	_lock.lock()
	var have: Resource = d.get(k)
	if have == null and new != null:
		d[k] = new
		have = new
	_lock.unlock()
	return have


static func _quad() -> QuadMesh:
	if _quad_mesh == null:
		_quad_mesh = QuadMesh.new()
		_quad_mesh.size = Vector2.ONE
	return _quad_mesh


# Every aura's material drawn once, tiny (fx_warmup.gd puts it in front of a new camera).
static func warm_node() -> Node3D:
	var root := Node3D.new()
	root.scale = Vector3.ONE * 0.002
	for a in AURAS:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _quad()
		mm.instance_count = (spec_of(a)["parts"] as Array).size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D.IDENTITY)
			mm.set_instance_custom_data(i, Color(0.5, 0.5, 0.5, i / 8.0))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = material(a)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.extra_cull_margin = 4.0
		root.add_child(mmi)
	return root


func _ready() -> void:
	var spec: Dictionary = spec_of(aura) if AURAS.has(aura) else {}
	if spec.is_empty():
		queue_free()
		return
	_rng.seed = hash(aura) ^ get_instance_id()   # (two of the same side by side aren't in step)
	var counts := []
	var total := 0
	for c in spec["parts"]:
		var k: int = maxi(1, int(round(float(c) * (LOW_SHARE if clampi(Effects.quality, 0, 2) == 0 else 1.0))))
		counts.append(k)
		total += k
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _quad()
	mm.instance_count = total
	var i := 0
	for p in counts.size():
		for j in counts[p]:
			# (x: its phase, spread evenly through the part; y, z its own random numbers; w which part)
			mm.set_instance_transform(i, Transform3D.IDENTITY)
			mm.set_instance_custom_data(i, Color((j + _rng.randf()) / counts[p], _rng.randf(), _rng.randf(), p / 8.0))
			i += 1
	_mmi = MultiMeshInstance3D.new()
	_mmi.name = "Sprites"
	_mmi.multimesh = mm
	_mat = (_of if _of != null else material(aura)).duplicate()
	_mmi.material_override = _mat
	_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_mmi.custom_aabb = BOX
	_mmi.visible = false
	add_child(_mmi)
	_follow_as = str(spec.get("follow_as", ""))
	for e: Array in spec.get("follow", []):
		var n := get_parent().find_child(e[0], true, false)
		_follow.append([n.get_node_or_null(e[1]) if n != null else null, e[2], e[3], e[4], Vector3.INF])


func _notification(what: int) -> void:
	if what == NOTIFICATION_PARENTED or what == NOTIFICATION_ENTER_TREE:
		_found = false   # (a capsule adopting the built body moves this to it: look again)


func _process(delta: float) -> void:
	step(delta)


# One frame (tests call it themselves).
func step(delta: float) -> void:
	if _mmi == null:
		return
	var on := wanted()
	if _mmi.visible != on:
		_mmi.visible = on
	if not on:
		_hist.clear()
		_gnd.clear()
		return
	_remember(delta)
	if _follow_as != "":
		_mat.set_shader_parameter(_follow_as, followed(delta))


# Where what its sprites come from is now, in the aura's own space (see the header).
func followed(delta: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var inv := global_transform.affine_inverse()
	for e: Array in _follow:
		var at: Vector3 = inv * ((e[0] as Node3D).global_transform * (e[1] as Vector3)) if is_instance_valid(e[0]) else e[2]
		if float(e[3]) > 0.0 and e[4] != Vector3.INF:
			at = (e[4] as Vector3).lerp(at, 1.0 - exp(-delta / float(e[3])))
		e[4] = at
		out.append(at)
	return out


# Should it show now?
func wanted() -> bool:
	var p := get_parent() as Node3D
	if p == null or not p.is_visible_in_tree():
		return false
	if preview:
		return true
	if not _found:
		_find()
	if is_instance_valid(_walker):
		if hidden_for(_walker):
			return false
		return ON_MINIONS or not _is_minion(_walker)
	return _stage


func _find() -> void:
	_found = true
	_walker = null
	_stage = false
	var n := get_parent()
	while n != null:
		if n.is_in_group("snow_walker"):
			_walker = n
			return
		if n.has_meta("set_aura_stage") or (n is SubViewportContainer and n.has_method("show_outfit")):
			_stage = true   # (the Wardrobe's preview, and the shrine's, which is the same)
			return
		n = n.get_parent()


# Where the body is now and where it was (see the header: sprites with a life stay where they were born).
func _remember(delta: float) -> void:
	var p := get_parent() as Node3D
	var gp := p.global_position
	var yaw := p.global_basis.get_euler().y
	if not _hist.is_empty():
		yaw = _hist[0].w + wrapf(yaw - _hist[0].w, -PI, PI)   # (kept unbroken, so the shader can blend between two)
	if fake_run != Vector3.ZERO and preview:
		# (tools: a body standing still in the picture, its trail laid as if it had run up to here at fake_run)
		var v: Vector3 = p.global_basis * fake_run
		if _hist.is_empty():
			_hist.resize(HIST_N)
			_gnd.resize(HIST_N)
			for i in HIST_N:
				var a := 0.0 if i == 0 else (i - 1) * HIST_DT
				# (fake_air: up off the ground that long ago, rising fake_lift to where it is now)
				var up := fake_lift * (1.0 - clampf(a / fake_air, 0.0, 1.0)) if fake_air > 0.0 else fake_lift
				_hist[i] = Vector4(gp.x - v.x * a, gp.y - fake_lift + up, gp.z - v.z * a, yaw)
				_gnd[i] = 1.0 if fake_air <= 0.0 or a >= fake_air else 0.0
			_gdirty = true
			_speed = Vector2(v.x, v.z).length()
			_push(gp)
		return
	_mind_flight(delta)
	var g := 1.0 if on_ground() else 0.0
	if _hist.is_empty() or Vector3(_hist[0].x, _hist[0].y, _hist[0].z).distance_to(gp) > JUMP:
		_hist.resize(HIST_N)
		_hist.fill(Vector4(gp.x, gp.y, gp.z, yaw))
		_gnd.resize(HIST_N)
		_gnd.fill(g)
		_gdirty = true
		_frac = 0.0
		_speed = 0.0
	else:
		_frac += delta
		if _frac >= HIST_DT:
			# (a new remembered place: everything moves one step back; at most once a frame, so a long frame just
			# stretches the newest step). The place is where the body was AT the tick (between last frame's place and
			# this one's), and the time past the tick carries over, so the places are HIST_DT apart as the shader
			# reads them (v0.15.1: taken at the first frame past each tick they were ~0.117 s apart at 60 fps, and
			# everything left behind slid slowly back along the trail)
			var last := Vector3(_hist[1].x, _hist[1].y, _hist[1].z)
			var over := _frac - HIST_DT
			var at := _hist[0].lerp(Vector4(gp.x, gp.y, gp.z, yaw), clampf(1.0 - over / maxf(delta, 1e-4), 0.0, 1.0))
			for i in range(HIST_N - 1, 1, -1):
				_hist[i] = _hist[i - 1]
				_gnd[i] = _gnd[i - 1]
			_hist[1] = at
			_gnd[1] = g
			_gdirty = true
			var sp := Vector2(at.x - last.x, at.z - last.z).length() / HIST_DT
			_speed = lerpf(_speed, sp, 0.5)
			_frac = minf(over, HIST_DT * 0.5)
		_hist[0] = Vector4(gp.x, gp.y, gp.z, yaw)
		if _gnd[0] != g:
			_gnd[0] = g
			_gdirty = true
			if g == 0.0:
				# (it left the ground a moment before that is known (on_ground): what was born since then was born in
				# the air, up to 0.7 m of it, and a mark meant for the ground hung there)
				var up = get_parent().get("_air")
				for i in range(1, HIST_N):
					if up == null or (i - 1) * HIST_DT + _frac >= float(up):
						break
					_gnd[i] = 0.0
	_push(gp)


# Is the body on the ground now? Its rig knows (character_rig.gd `_air`: seconds off the ground, what picks the jump
# pose: on everyone's copy of everyone). No rig (the Wardrobe, tools, tests' stand-ins): on the ground.
func on_ground() -> bool:
	var a = get_parent().get("_air")
	return not _aloft and (a == null or float(a) < 0.15)


# Somebody else flying level goes neither up nor down, and their rig takes that for the ground (as it takes the moment
# before they start to fall when they stop): from the first beat of the wings they are in the air until the rig has said
# "on the ground" for a little while without them.
func _mind_flight(delta: float) -> void:
	if get_parent().get("flying") == true:
		_aloft = true
		_down = 0.0
	elif _aloft:
		var a = get_parent().get("_air")
		_down = _down + delta if a == null or float(a) <= 0.0 else 0.0
		_aloft = _down < 0.15


func _push(gp: Vector3) -> void:
	_mat.set_shader_parameter("hist", _hist)
	if _gdirty:
		_gdirty = false
		_gpack.resize(HIST_N / 4)
		for i in HIST_N / 4:
			_gpack[i] = Vector4(_gnd[i * 4], _gnd[i * 4 + 1], _gnd[i * 4 + 2], _gnd[i * 4 + 3])
		_mat.set_shader_parameter("hist_g", _gpack)
	_mat.set_shader_parameter("hist_frac", maxf(_frac, 1e-4))
	_mat.set_shader_parameter("cur_speed", _speed)
	# (drawn wherever the trail reaches: its box grows with how far back the oldest place is)
	var far := 0.0
	for i in range(1, HIST_N, 8):
		far = maxf(far, Vector3(_hist[i].x, _hist[i].y, _hist[i].z).distance_to(gp))
	far = maxf(far, Vector3(_hist[HIST_N - 1].x, _hist[HIST_N - 1].y, _hist[HIST_N - 1].z).distance_to(gp))
	var k := (get_parent() as Node3D).global_basis.get_scale().x
	var e := far / maxf(k, 0.05)
	var box := BOX.grow(e) if e > 0.05 else BOX
	if _mmi.custom_aabb != box:
		_mmi.custom_aabb = box


# The sprites. Each quad's INSTANCE_CUSTOM: x its phase, y and z its own random numbers, w its part / 8. Everything is
# placed in the aura's own space (rig metres: feet at 0, about 1.84 m tall, facing -z), then turned to face the camera
# standing up along the aura's up (it leans when running). A sprite lives `P` seconds and is born again somewhere new
# (per-life random numbers from a whole-number hash of its life's count: no sin hash). Colours are written as seen
# where they are hexes, and as linear HDR in the ramps (copied from effects.gd's FLY_FIRE_SHADER, so they match the
# flames). Premultiplied: ALBEDO = colour * coverage, ALPHA = coverage * (1 - glow).
const SHADER := """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 col_a : source_color = vec4(1.0, 0.92, 0.6, 1.0);
uniform vec4 col_b : source_color = vec4(1.0, 0.7, 0.3, 1.0);
uniform float shape = 0.0;
uniform vec4 hist[64];     // where the body was (world xyz, yaw w): [0] now, [i] (i - 1) * 0.1 + hist_frac s ago
uniform float hist_frac = 0.0001;
uniform float cur_speed = 0.0;   // how fast it runs now (m/s, along the ground)
uniform vec4 hist_g[16];   // 1 where the body stood on the ground at hist[i] (four to a vec4)
const int LOOK = 0;
varying vec2 uvv;          // -1..1 across the sprite, y up
varying vec4 md;           // x its age 0..1, y a random number for this life, z look's own (spin, hue), w how much shows
varying float vsz;         // its size (m), for the soft depth fade
varying flat int part;

uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
// a number 0..1 for life `cy` of the sprite whose seed is s
float hf(float cy, float s) { return float(ih(uint(int(cy) + 7919) ^ ih(uint(int(s * 65536.0)) + 2654435769u)) & 16777215u) / 16777215.0; }
float h3(vec3 p) { ivec3 c = ivec3(floor(p)); return float(ih(uint(c.x) ^ ih(uint(c.y) ^ ih(uint(c.z) + 374761393u))) & 16777215u) / 16777215.0; }
float vnoise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 0.0)), h3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
			mix(mix(h3(i + vec3(0.0, 0.0, 1.0)), h3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 1.0)), h3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
// the Prismatic pair's rainbow, as seen: 0 red .. 1 violet
vec3 spectrum(float t) {
	float h = clamp(t, 0.0, 1.0) * 0.8;
	return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}
vec3 prism_ramp(float k, float hu) {
	vec3 s = pow(spectrum(hu), vec3(2.2));
	s *= 0.75 / (0.35 + dot(s, vec3(0.3, 0.59, 0.11)));
	vec3 c = mix(s * 0.12 + vec3(0.02, 0.0, 0.04), s * 0.75 + vec3(0.02), smoothstep(0.0, 0.3, k));
	c = mix(c, s * 1.5 + vec3(0.03), smoothstep(0.28, 0.62, k));
	return mix(c, mix(s, vec3(1.0, 0.95, 0.88), 0.45) * 2.2, smoothstep(0.84, 1.15, k));
}
vec3 dragon_ramp(float k) {
	vec3 c = mix(vec3(0.018, 0.004, 0.006), vec3(0.3, 0.014, 0.016), smoothstep(0.0, 0.3, k));
	c = mix(c, vec3(1.0, 0.05, 0.03), smoothstep(0.25, 0.62, k));
	c = mix(c, vec3(1.9, 0.38, 0.04), smoothstep(0.74, 0.98, k));
	return mix(c, vec3(2.3, 1.45, 0.35), smoothstep(1.02, 1.25, k));
}
vec3 magma_ramp(float k) {
	vec3 c = mix(vec3(0.12, 0.012, 0.004), vec3(0.75, 0.07, 0.005), smoothstep(0.0, 0.3, k));
	c = mix(c, vec3(1.9, 0.42, 0.03), smoothstep(0.28, 0.6, k));
	c = mix(c, vec3(2.6, 1.45, 0.3), smoothstep(0.6, 0.9, k));
	return mix(c, vec3(3.0, 2.5, 1.2), smoothstep(0.92, 1.15, k));
}
vec3 frost_ramp(float k) {
	vec3 c = mix(vec3(0.04, 0.08, 0.32), vec3(0.15, 0.5, 1.2), smoothstep(0.0, 0.35, k));
	c = mix(c, vec3(0.65, 1.35, 1.9), smoothstep(0.35, 0.7, k));
	return mix(c, vec3(2.1, 2.4, 2.6), smoothstep(0.75, 1.05, k));
}
// crust plates (magma): x how far from the nearest crack, y the plate's own number
vec2 cells(vec2 q) {
	vec2 i = floor(q); vec2 f = fract(q);
	float d1 = 9.0; float d2 = 9.0; float id = 0.0;
	for (int yy = -1; yy <= 1; yy++) {
		for (int xx = -1; xx <= 1; xx++) {
			vec2 g = vec2(float(xx), float(yy));
			vec2 o = vec2(h3(vec3(i + g, 1.7)), h3(vec3(i + g, 4.1))) * 0.8 + 0.1;
			float d = length(g + o - f);
			if (d < d1) { d2 = d1; d1 = d; id = h3(vec3(i + g, 9.3)); } else if (d < d2) { d2 = d; }
		}
	}
	return vec2(d2 - d1, id);
}
// a flame tongue in the sprite (p -1..1, y up): x its value (> 0 inside), y heat; fork 0..1 notches its tip
vec2 tongue(vec2 p, float rnd, float tt, float age, float fork) {
	float y = (p.y + 0.92) / 1.84;
	float n1 = vnoise(vec3(p.x * 1.6 + rnd * 13.0, p.y * 1.4 - tt * 2.6, rnd * 5.0));
	float n2 = vnoise(vec3(p.x * 3.6 - rnd * 7.0, p.y * 3.0 - tt * 4.2, 2.0 + rnd * 3.0));
	float x = p.x * 1.4 + (n1 - 0.5) * 0.8 * y;
	float w = 0.8 * pow(max(sin(3.14159 * pow(clamp(y, 0.0, 1.0), 0.6)), 0.0), 0.8);
	float v = 1.0 - abs(x) / max(w, 0.02) - (n2 - 0.35) * 1.1 * y - age * 0.25;
	v -= fork * smoothstep(0.5, 0.95, y) * (1.0 - smoothstep(0.0, 0.2, abs(x))) * 0.8;
	return vec2(v, v * 0.75 + (1.0 - y) * 0.42 - age * 0.55 + (n2 - 0.5) * 0.15);
}

// where the body was `ago` seconds back (xyz world, w yaw)
vec4 aura_was(float ago) {
	if (ago <= hist_frac) {
		return mix(hist[0], hist[1], clamp(ago / hist_frac, 0.0, 1.0));
	}
	float f = 1.0 + (ago - hist_frac) / 0.1;
	if (f >= 63.0) {
		return hist[63];
	}
	int i = int(f);
	return mix(hist[i], hist[i + 1], f - float(i));
}
// how fast the body went `ago` seconds back (m/s along the ground)
float aura_speed(float ago) {
	if (ago <= hist_frac + 0.1) {
		return cur_speed;
	}
	float f = clamp(1.0 + (ago - hist_frac) / 0.1, 1.0, 62.0);
	int i = int(f);
	return length(hist[i].xz - hist[i + 1].xz) / 0.1;
}
// how the body went `ago` seconds back, up and down too: m/s, along the axes it had then (-z the way it faced)
vec3 aura_went(float ago) {
	int i = ago <= hist_frac ? 0 : int(clamp(1.0 + (ago - hist_frac) / 0.1, 1.0, 62.0));
	vec3 v = (hist[i].xyz - hist[i + 1].xyz) / 0.1;
	if (i == 0) {
		v = mix((hist[1].xyz - hist[2].xyz) / 0.1, (hist[0].xyz - hist[1].xyz) / max(hist_frac, 1e-3), clamp(hist_frac / 0.1, 0.0, 1.0));
	}
	float w = aura_was(ago).w;
	return vec3(v.x * cos(w) - v.z * sin(w), v.y, v.x * sin(w) + v.z * cos(w));
}
float aura_g(int i) {
	return dot(hist_g[i / 4], vec4(equal(ivec4(i % 4), ivec4(0, 1, 2, 3))));
}
// whether the body stood on the ground `ago` seconds back (1 yes, 0 in the air; in between across a take-off)
float aura_ground(float ago) {
	float f = ago <= hist_frac ? max(ago, 0.0) / hist_frac : 1.0 + (ago - hist_frac) / 0.1;
	f = min(f, 62.999);
	int i = int(f);
	return mix(aura_g(i), aura_g(i + 1), f - float(i));
}

// @HELPERS

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	part = int(c.w * 8.0 + 0.5);
	float s1 = c.x;
	float s2 = c.y;
	float s3 = c.z;
	float tm = TIME;
	vec3 pc = vec3(0.0, 1.0, 0.0);   // its middle
	float sz = 0.05;                 // its size (m)
	vec2 asp = vec2(1.0);            // its width and height, times sz
	float age = 0.0;
	float rnd = 0.0;
	float ex = 0.0;
	float fade = 1.0;
	float P = 3.0;
	float t = 0.0;
	float cy = 0.0;
	float trail = 1.0;               // 1: left where it was born; 0: no life of its own (shed while moving); -1: by hand
	float ago = -1.0;                // seconds since it was born (default age * P)
	float shed = 1.2;                // (trail 0) seconds a shed life lasts while moving
	float ground = 0.0;              // 1: lies on the ground or comes out of it (only where the body stood on the ground)
	float patch = 0.0;               // > 0: a patch of that radius lying flat on the ground at pc
	if (LOOK == 2) {
		if (part == 0) {
			// gobs of lava sputtering up out of the ground round him and falling back, crusting over as they fly
			ground = 1.0;
			P = mix(1.6, 2.4, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s1 * 6.2832 + rnd * 0.8 + age * 0.5;
			float r = 0.4 + 0.12 * hf(cy, s3 + 0.2) + 0.1 * age;
			float up = 0.3 + 0.35 * hf(cy, s3 + 0.4);
			pc = vec3(cos(an) * r, 0.04 + up * 4.0 * age * (1.0 - age), sin(an) * r);
			sz = 0.075 + 0.04 * hf(cy, s3 + 0.7);
			asp = vec2(0.9, 1.15);
			ex = age;
			fade = smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.72, 1.0, age));
		} else if (part == 1) {
			// embers floating up off him, wandering, cooling from yellow to a dull red
			P = mix(2.6, 4.0, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 2.0;
			float r = 0.3 + 0.28 * hf(cy, s3 + 0.3);
			pc = vec3(cos(an) * r + sin(age * 5.0 + rnd * 9.0) * 0.06, 0.08 + age * 1.6 + 0.4 * hf(cy, s3 + 0.6), sin(an) * r + cos(age * 4.0 + rnd * 7.0) * 0.06);
			sz = 0.032 + 0.018 * hf(cy, s3 + 0.8);
			fade = smoothstep(0.0, 0.15, age) * (1.0 - smoothstep(0.6, 1.0, age));
		} else {
			// beads of lava welling up on him, swelling, then dropping to the ground
			P = mix(2.2, 3.2, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
			float an = s3 * 6.2832 + rnd * 3.0;
			float r = 0.28 + 0.1 * hf(cy, s3 + 0.3);
			float y0 = 0.75 + 0.7 * hf(cy, s3 + 0.5);
			float tf = max(age - 0.3, 0.0) * P;
			float y = max(y0 - 2.6 * tf * tf, 0.02);
			pc = vec3(cos(an) * r, y, sin(an) * r);
			sz = 0.05 * (0.6 + 0.4 * smoothstep(0.0, 0.3, age));
			asp = vec2(1.0, 1.0 + min(5.2 * tf, 1.4));   // drawn out as it falls
			fade = smoothstep(0.0, 0.2, age) * (1.0 - smoothstep(0.0, 0.18, 0.02 - y + 0.18)) * (1.0 - smoothstep(0.85, 1.0, age));
		}
	} else if (LOOK == 100) {
// @VERTEX
	} else {
		// the plain aura (an AURAS entry with look 0): motes in its colours spiralling up round the body
		P = mix(2.6, 4.0, s2); t = tm / P + s1; cy = floor(t); age = fract(t); rnd = hf(cy, s3);
		float an = s3 * 6.2832 + rnd * 1.5 + age * 1.2;
		float r = 0.34 + 0.18 * hf(cy, s3 + 0.3);
		pc = vec3(cos(an) * r, 0.1 + age * 1.8, sin(an) * r);
		sz = (shape > 0.5 ? 0.08 : 0.045) + 0.02 * hf(cy, s3 + 0.6);
		fade = smoothstep(0.0, 0.2, age) * (1.0 - smoothstep(0.6, 1.0, age));
	}
	// left behind: where the body was when this sprite was born (turned as the body was turned then)
	vec3 aura_off = vec3(0.0);
	float aura_dy = 0.0;
	if (ago < 0.0) {
		ago = age * P;
	}
	float gago = ago;   // (when it was born, for the ground)
	if (trail > 0.0) {
		if (ago > 0.0) {
			vec4 was = aura_was(ago);
			aura_off = (was.xyz - hist[0].xyz) * trail;
			aura_dy = (was.w - hist[0].w) * trail;
		}
	} else if (trail == 0.0) {
		// no life of its own: shed while moving. Each sprite lives lives of `shed` seconds (its own phase); a life begun
		// while the body moved is drawn where the body was then and fades out as the body goes on; one begun standing
		// is just the sprite as built (and fades in if the life before it had gone off along the path)
		float sh = fract(tm / shed + fract(s1 * 5.0 + s2 * 13.0 + s3 * 3.0));
		float sago = sh * shed;
		float mv = smoothstep(0.5, 1.5, aura_speed(sago));
		float mvp = smoothstep(0.5, 1.5, aura_speed(sago + shed));
		vec4 was = aura_was(sago);
		aura_off = (was.xyz - hist[0].xyz) * mv;
		aura_dy = (was.w - hist[0].w) * mv;
		fade *= mix(1.0, smoothstep(0.0, 0.1, sh), max(mv, mvp)) * mix(1.0, 1.0 - smoothstep(0.3, 1.0, sh), mv);
		gago = sago;
	}
	if (ground > 0.0) {
		fade *= mix(1.0, aura_ground(max(gago, 0.0)), ground);
	}
	if (aura_dy != 0.0) {
		float cd = cos(aura_dy);
		float sd = sin(aura_dy);
		pc = vec3(pc.x * cd + pc.z * sd, pc.y, -pc.x * sd + pc.z * cd);
	}
	if (patch > 0.0) {
		// a patch lying flat on the ground where it was left: the ellipse it makes from the camera, pulled toward the
		// camera along the ray (the same place on screen) so the ground never cuts it
		vec3 gp = pc + (inverse(MODEL_MATRIX) * vec4(aura_off, 0.0)).xyz;
		vec3 cam = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		vec3 to = cam - gp;
		float d = max(length(to), 0.1);
		float pull = min(patch * 2.0 + 0.1, d * 0.6);
		pc = gp + to / d * pull;
		sz = 2.2 * patch * (d - pull) / d;
		asp = vec2(1.0, clamp(abs(to.y) / d, 0.07, 1.0));
		aura_off = vec3(0.0);
	}
	// to the camera: its middle in view space, the quad standing up along the aura's own up
	vec3 vc = (MODELVIEW_MATRIX * vec4(pc, 1.0)).xyz + (VIEW_MATRIX * vec4(aura_off, 0.0)).xyz;
	float s = sz * length(MODEL_MATRIX[1].xyz);
	float dist = max(-vc.z, 0.05);
	float px = 2.0 * dist / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);   // a pixel, in metres, there
	float lo = min(asp.x, asp.y);
	float k = max(1.0, px * 2.0 / max(s * lo, 1e-5));   // (never under ~2 px: it dims instead of twinkling)
	fade *= 1.0 / (k * k) * (1.0 - smoothstep(25.0, 38.0, dist));
	vec3 upv = (MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	vec2 u2 = length(upv.xy) > 1e-4 ? normalize(upv.xy) : vec2(0.0, 1.0);
	vec2 r2 = vec2(u2.y, -u2.x);
	vec2 o = VERTEX.xy;
	uvv = o * 2.0;
	VERTEX = vc + vec3((r2 * o.x * asp.x + u2 * o.y * asp.y) * s * k, 0.0);
	vsz = s * k * max(asp.x, asp.y);
	md = vec4(age, rnd, ex, fade);
}

void fragment() {
	vec2 p = uvv;
	float age = md.x;
	float rnd = md.y;
	float tm = TIME;
	float a = 0.0;       // coverage
	vec3 col = vec3(0.0);
	float glow = 0.6;    // the share that adds light rather than covering
	float r2 = dot(p, p);
	if (LOOK == 2) {
		if (part == 0) {
			// a gob of lava, its skin cooling into dark plates of crust one by one, the cracks between them glowing
			vec2 q = vec2(p.x * 1.1, p.y * (p.y > 0.0 ? 0.85 : 1.1));
			float wob = (vnoise(vec3(p * 2.2 + rnd * 9.0, tm * 1.2)) - 0.5) * 0.3;
			float v = 1.0 - length(q) / 0.78 + wob;
			vec2 cc = cells(p * 2.4 + rnd * 17.0);
			float crust = smoothstep(0.25, 0.8, md.z * 1.2 + (cc.y - 0.5) * 0.6) * smoothstep(0.05, 0.16, cc.x) * smoothstep(0.0, 0.25, v);
			float h = v * 0.62 + 0.32 - md.z * 0.25;
			a = smoothstep(0.0, 0.18, v);
			col = mix(magma_ramp(h), mix(vec3(0.022, 0.016, 0.014), vec3(0.09, 0.07, 0.062), cc.y), crust);
			glow = (0.5 + 0.4 * smoothstep(0.3, 1.0, h)) * (1.0 - crust);
		} else if (part == 1) {
			a = exp(-r2 * 6.0) * 0.4 + exp(-r2 * 26.0);
			col = magma_ramp(1.05 - age * 0.6);
			glow = 0.9;
		} else {
			// a drop of lava, drawn out above
			float r3 = p.x * p.x + p.y * p.y * (p.y > 0.0 ? 0.35 : 1.0);
			a = exp(-r3 * 7.0) * 0.4 + exp(-r3 * 28.0);
			col = magma_ramp(0.95 - age * 0.3);
			glow = 0.8;
		}
	} else if (LOOK == 100) {
// @FRAGMENT
	} else {
		// the plain aura: a soft dot, or a four-pointed glint
		a = exp(-r2 * 6.0) * 0.45 + exp(-r2 * 26.0);
		if (shape > 0.5) {
			a = exp(-r2 * 9.0) * 0.35 + exp(-r2 * 40.0) + (exp(-abs(p.x) * 16.0 - abs(p.y) * 2.6) + exp(-abs(p.y) * 16.0 - abs(p.x) * 2.6)) * 0.6;
		}
		col = mix(col_a.rgb, col_b.rgb, rnd) * (1.0 + 0.6 * exp(-r2 * 30.0));
		glow = 0.85;
	}
	// everything gone well inside its square (r < 1 here); melting softly into whatever it touches
	a *= 1.0 - smoothstep(0.9, 1.0, max(abs(p.x), abs(p.y)));
	vec4 sv = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	a *= clamp((VERTEX.z - sv.z / sv.w) / max(0.4 * vsz, 0.02), 0.0, 1.0);
	a = clamp(a * md.w, 0.0, 1.0);
	if (a < 0.002) {
		discard;
	}
	ALBEDO = col * a;
	ALPHA = a * (1.0 - glow);
}
"""
