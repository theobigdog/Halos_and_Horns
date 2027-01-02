# Wings that move like wings (Ted, Dec 6: "The new angels wings do not 'flap' at all like wings. Can we give them a more
# natural, bird-like motion instead? This includes all wings everywhere"). character_rig.gd makes one of these per
# body that has wings and calls update() every frame; it is all local and cosmetic, read from the body's motion like
# the rest of the rig (nothing is sent, so everyone's copy of everyone does it).
#
# THE JOINTS. A wing built as one rigid mesh can only turn about its root. A builder that tags its wing mesh (tag(),
# with the wing's shoulder, elbow, wrist and hand points: feathered() / membrane()) gets it skinned, once and cached,
# onto a tiny skeleton of its own (six bones, `BONES`) under the wing node, so it folds at the elbow and wrist:
#   arm (shoulder -> elbow), fore (elbow -> wrist), hand (wrist -> tip): the chain. A feather goes with the bone its
#     root is on (feathers are found as the mesh's separate islands; a membrane goes by the nearest bone line);
#   arm_t, fore_t, hand_t: the same joints again, for the far ends: a feather's tip, a membrane's middle, the outer
#     half of the hand. They turn a little further and a little later, so tips lag the root and feathers / skin
#     follow through.
# The skinned copy keeps every attribute of the original (shaders that pattern by VERTEX should read the rest position:
# it is added in CUSTOM0 when that is free, and tall_kit meshes already carry it there). The skeleton is made on the
# first frame the body is driven (_make_joints), not at build. Wings built in span sections ("Arm" > "Forearm" > "Hand")
# have those nodes turned directly; an insect's "Upper" / "Lower" pair (Sara's tall fairy wings, which also flutter in
# their shader) beats a little out of step; anything else still gets the shoulder's motion.
#
# THE MOTION, per frame, as a pose (P_*): the shoulder's sweep (back / forward), lift (up / down) and pitch (the
# trailing edge turned back, so the wing faces the air), and the elbow and wrist folds, the twist toward the tip and the
# feathers' trail. Blended from:
#   standing about    folded, breathing; now and then a settle (a small lift, a rustle of the feathers) or a stretch
#                     (demons: SHUT down the back, standing and crouched: wing_fold.gd's shape, raised by _fold; open in
#                     the Wardrobe, rig.wings_open)
#   on the move       folded in tight and tucked (crouching: tighter and lower), the feathers stirring with the speed
#   in the air        spread and gliding, a slow soar; a fast drop sweeps them up and back
#   flying (demons)   steady beats: a downstroke spread wide with the leading edge pitched down, an upstroke folded at
#                     elbow and wrist with the tips trailing
#   a burst           one to three strong beats on a jump, a dash, a Holy Leap (told from the motion, as before)
# Feathered wings (angels) beat like a bird: the primaries fanned on the downstroke. Membranes (demons) like a bat: a
# deeper fold on the upstroke, the fingers closing, the skin billowing.
extends RefCounted

static var WingFold: GDScript:
	get:
		if WingFold == null:
			WingFold = load("res://scripts/wing_fold.gd")
		return WingFold
const FastFlight = preload("res://scripts/fast_flight.gd")
const HoverFlap = preload("res://scripts/hover_flap.gd")
const META := "wing_rig"

# Bursts (Ted, Dec 6: "make the wings of angels flap a bit, when they jump, or especially when a dash or holy leap are
# performed"): a launch upward or a burst of speed. Everyone's wings now (demons beat theirs too).
const LAUNCH_SPEED := 2.5          # m/s up, off the ground: a jump
const LAUNCH_RISE := 0.55          # someone else's body must also have risen this far (a step up is up to 0.5 m)
const DASH_SPEED := 15.0           # m/s: walking is 6, sprinting 9.6, a dash 22
const DIVE_SPEED := 15.0           # m/s down
const BURST_SETTLE := 0.4          # seconds the wings take to settle after the last beat

const BONES := ["arm", "arm_t", "fore", "fore_t", "hand", "hand_t"]
const PARENT := [-1, 0, 0, 2, 2, 4]
enum { B_ARM, B_ARM_T, B_FORE, B_FORE_T, B_HAND, B_HAND_T }
enum { P_SWEEP, P_LIFT, P_PITCH, P_ELBOW, P_WRIST, P_TWIST, P_TRAIL }
const NP := 7
# A demon standing or crouched: its wings are shut (Ted, Dec 19). The joints only go about where the run has them; the
# folding itself is wing_fold.gd's shape, raised by _fold (sweep, lift, pitch, elbow, wrist).
const SHUT := [0.82, -0.06, 0.05, 0.5, 0.7]
# Fins built in sections (Deep Lure's lionfish fans: no shape, the joints alone shut them, each fan sliding over the next)
const SHUT_FINS := [1.13, -0.2, 0.05, 1.68, 2.12]
# ...and standing in the Wardrobe: spread wide to be seen
const OPEN := [0.42, 0.16, 0.04, 0.05, 0.05]

static var _skinned_cache := {}

var rig                            # character_rig.gd (its motion: _vel, _speed, _air, flying, crouching...)
var _wings: Array = []             # per wing: {node, side, basis0, sk, axes}
var _style := "feather"            # "feather" | "membrane" | "rigid": the first tagged wing's kind
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _pose := PackedFloat32Array()  # the smoothed pose (right wing; the left is its mirror)
var _side_pose := [PackedFloat32Array(), PackedFloat32Array()]   # per-side extras (a one-sided stretch): [left, right]
var _phase := 0.0                  # the beat's phase (0..1), flying or bursting
var _hist := PackedFloat32Array()  # the shoulder's lift and sweep over the last moments (tips lag them)
var _hist_t := PackedFloat32Array()
var _hist_at := 0
# standing about
var _event := ""                   # "" | "settle" | "stretch"
var _event_t := 0.0
var _event_len := 0.0
var _event_side := 0               # 0 both, -1 left, 1 right
var _event_in := 4.0
# bursts (detected from the motion)
var _floor_y := 0.0
var _armed := true
var _dash_armed := true
var _vy_peak := 0.0
var _burst_t := -1.0
var _burst_p := 0.0
var _fly_w := 0.0
var _air_w := 0.0
var _hard := 0.0                   # flying at a run (fast_flight.gd): bigger, quicker beats
var _move_w := 0.0
var _tuck_w := 0.0
# the chest's rocking, ridden out (see _calm_basis)
var _steady := 0.0
var _chest := -1
var _chest_rest := Quaternion.IDENTITY
var _chest_mean := Quaternion.IDENTITY
var _to_model := Basis.IDENTITY
var _model_known := false
var _started := false
var _fold := 0.0                   # how shut a demon's wings are (0 open .. 1 wing_fold.gd's shape)
var _fold_set := -1.0              # ...as last given to the meshes
var _shown_open := false
var _fins := false                 # no wing here can take that shape: SHUT_FINS
var _rustle := 0.0                 # a shut wing easing open a crack (the settle)
var _jointed := false


# ================================================================ building

# A wing mesh's joints, right wing (x out from the back, y up, z toward the front), in the mesh's own space:
# shoulder, elbow, wrist, and the hand's end (where the leading edge stops; the outermost primary's root).
static func feathered(s: Vector3, e: Vector3, w: Vector3, h: Vector3) -> Dictionary:
	return {"kind": "feather", "joints": [s, e, w, h]}


# A bat / dragon wing: shoulder, elbow, wrist and each finger's [middle, tip] (relative to the wrist, as
# demon_wings.gd lays them out).
static func membrane(s: Vector3, e: Vector3, w: Vector3, fingers: Array) -> Dictionary:
	var f := []
	var far := w
	for p in fingers:
		f.append([w + (p[0] as Vector3), w + (p[1] as Vector3)])
		if (w + (p[1] as Vector3)).distance_to(s) > far.distance_to(s):
			far = w + (p[1] as Vector3)
	return {"kind": "membrane", "joints": [s, e, w, far], "fingers": f}


# Mark a wing mesh with its joints (the mesh is the cached one every body shares; the meta rides on it).
static func tag(mesh: Mesh, desc: Dictionary) -> Mesh:
	if mesh != null:
		mesh.set_meta(META, desc)
	return mesh


# ================================================================ the glow guard

# Ted, Dec 13: "sometimes, angel wings briefly flash when they flap, only sometimes". Two causes, both measured on hidden
# renders of every angel with the round's glow (threshold 0.95):
#  1. The body's own little lights: the halo's OmniLight (characters.gd _crown, 1.4 m reach) and the lanterns, crowns
#     and glows many skins carry. A wing beating up past one passes within a hand's width of it, and a light that close
#     lit the feathers to 6-15x the threshold for a few frames (the default angel 6.7x, the bare-headed Mage 14.7x).
#  2. Gloss and glow in the feathers' own shaders (gilded edges at roughness 0.3, ice at 0.08, sparkles, glowing tips):
#     the sun's highlight swept past the camera as the wing turned (the Glass Saint 82x, Winter 85x).
# glow_guard() runs on every angel's wings as the body is put together (characters.gd), whatever skin built them:
# the wings go on their own render layer, which every light in that body leaves out (the sun and the map's lamps still
# light them), and each feather material gets a copy of its shader with a few lines added at the end of fragment() that
# keep the gloss soft enough, the metal low enough and any glow modest enough that no angle can flare. Colours and
# patterns are untouched. (The owner-only set's wings are left exactly as they are.)
const WING_LAYER := 1 << 13        # (render layer 14: only wings use it; cameras see every layer)
const GUARD_ROUGH := 0.62          # the glossiest a feather may be (a highlight this broad never flares)
const GUARD_METAL := 0.2
const GUARD_SPEC := 0.35
const GUARD_EMIT := 0.5            # the brightest glow (luminance) a feather may give off by itself
const GUARD_CODE := """
	// (wing_motion.gd glow_guard: no highlight or glow on a wing may flare past the bloom threshold, Dec 13)
	ROUGHNESS = max(ROUGHNESS, %.3f);
	METALLIC = min(METALLIC, %.3f);
	SPECULAR = min(SPECULAR, %.3f);
	EMISSION *= min(1.0, %.3f / max(dot(EMISSION, vec3(0.2126, 0.7152, 0.0722)), 0.0001));
""" % [GUARD_ROUGH, GUARD_METAL, GUARD_SPEC, GUARD_EMIT]
static var guard_on := true        # (scratch tools turn it off to compare)
static var _guard_shaders := {}    # original shader code -> its guarded Shader
# original material's instance id -> its guarded twin. (Not a meta on the material: metas are saved with it, and the
# piece cache's scene files would then carry a twin whose colours the saver wiped.)
static var _twins := {}


static func glow_guard(wings: Node, body: Node = null) -> void:
	if wings == null or not guard_on:
		return
	for g: Node in wings.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		gi.layers = WING_LAYER
		if gi.material_override:
			gi.material_override = _guarded(gi.material_override)
		if gi.material_overlay:
			gi.material_overlay = _guarded(gi.material_overlay)
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh != null:
			var mi := gi as MeshInstance3D
			for s in mi.mesh.get_surface_count():
				var m: Material = mi.get_surface_override_material(s)
				if m == null:
					m = mi.mesh.surface_get_material(s)
				if m != null:
					mi.set_surface_override_material(s, _guarded(m))
		elif gi is MultiMeshInstance3D and gi.material_override == null:
			var mm := (gi as MultiMeshInstance3D).multimesh
			if mm != null and mm.mesh != null and mm.mesh.get_surface_count() == 1 and mm.mesh.surface_get_material(0) != null:
				gi.material_override = _guarded(mm.mesh.surface_get_material(0))
	for root: Node in [wings, body]:
		if root != null:
			for l: Node in root.find_children("*", "Light3D", true, false):
				if not (l is DirectionalLight3D):
					(l as Light3D).light_cull_mask &= ~WING_LAYER


# The guarded twin of a material (each made once: _twins).
static func _guarded(m: Material) -> Material:
	if m == null or m.has_meta("glow_guard"):
		return m
	var id := m.get_instance_id()
	if _twins.has(id):
		return _twins[id]
	var out: Material = m
	if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
		var sm := m as ShaderMaterial
		var code := sm.shader.code
		if not _guard_shaders.has(code):
			var gs: Shader = null
			var gc := _guard_code(code)
			if gc != "":
				gs = Shader.new()
				gs.code = gc
			_guard_shaders[code] = gs
		var gsh: Shader = _guard_shaders[code]
		if gsh != null:
			var nm := ShaderMaterial.new()
			nm.shader = gsh
			for u: Dictionary in sm.shader.get_shader_uniform_list():
				var v = sm.get_shader_parameter(u["name"])
				if v != null:
					nm.set_shader_parameter(u["name"], v)
			nm.render_priority = sm.render_priority
			nm.next_pass = _guarded(sm.next_pass) if sm.next_pass else null
			out = nm
	elif m is BaseMaterial3D:
		var bm := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
		bm.roughness = maxf(bm.roughness, GUARD_ROUGH)
		bm.metallic = minf(bm.metallic, GUARD_METAL)
		bm.metallic_specular = minf(bm.metallic_specular, GUARD_SPEC)
		if bm.emission_enabled:
			var e := bm.emission * bm.emission_energy_multiplier
			var lum := e.get_luminance()
			if lum > GUARD_EMIT:
				bm.emission_energy_multiplier *= GUARD_EMIT / lum
		out = bm
	if out != m:
		out.set_meta("glow_guard", true)
	_twins[id] = out
	return out


# The shader with GUARD_CODE at the end of its fragment() ("" if it has none, or isn't a lit spatial shader).
static func _guard_code(code: String) -> String:
	if not code.contains("shader_type spatial") or code.contains("unshaded"):
		return ""
	var at := code.find("void fragment()")
	if at < 0:
		return ""
	var open := code.find("{", at)
	if open < 0:
		return ""
	var depth := 0
	for i in range(open, code.length()):
		var c := code[i]
		if c == "{":
			depth += 1
		elif c == "}":
			depth -= 1
			if depth == 0:
				return code.substr(0, i) + GUARD_CODE + code.substr(i)
	return ""


func _init(rig_node: Node, wings_node: Node3D) -> void:
	rig = rig_node
	_rng.seed = rig_node.get_instance_id() if rig_node else 1
	_event_in = _rng.randf_range(3.0, 8.0)
	_pose.resize(NP)
	for s in 2:
		_side_pose[s] = _zero()
	_hist.resize(64)
	_hist_t.resize(32)
	_hist_t.fill(-1000.0)
	if wings_node == null:
		return
	var styled := false
	for w in wings_node.get_children():
		if not w is Node3D:
			continue
		var node := w as Node3D
		var side := -1.0 if node.name == "L" else 1.0
		var entry := {"node": node, "side": side, "basis0": node.basis, "sk": null}
		var kind := _tagged_kind(node)
		if kind != "":
			entry["tagged"] = true
			if not styled:
				styled = true
				_style = kind
		else:
			var ch := _sections(node, side)
			if not ch.is_empty():
				entry["chain"] = ch
				if not styled:
					styled = true
					_style = ch["kind"]
			# (the classic Sara angel's pairs are turned by her own sara_flutter.gd on the "Wings" node: left to it)
			var pair := _pair(node) if wings_node.get_script() == null else {}
			if not pair.is_empty():
				entry["pair"] = pair
		_wings.append(entry)
	if not styled:
		_style = "rigid"
	_fins = not _wings.any(func(e): return e.has("tagged") or (e.has("chain") and e["chain"]["kind"] == "feather"))
	var skel: Skeleton3D = rig_node.get("_sk") if rig_node else null
	if skel:
		_chest = skel.find_bone("chest")
		if _chest >= 0:
			_chest_rest = skel.get_bone_global_rest(_chest).basis.get_rotation_quaternion()


# The kind of the first tagged mesh right under a wing node ("" if none is tagged).
static func _tagged_kind(wing: Node3D) -> String:
	for c in wing.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null and (c as MeshInstance3D).mesh.has_meta(META):
			return ((c as MeshInstance3D).mesh.get_meta(META) as Dictionary).get("kind", "feather")
	return ""


# An insect's pair (Sara's tall fairy wings: "Upper" and "Lower" nodes under the wing node, both pivoting at its root):
# they beat a little out of step, the lower pair trailing the upper, as a dragonfly's do. {} if not built that way.
static func _pair(wing: Node3D) -> Dictionary:
	var up := wing.get_node_or_null("Upper") as Node3D
	var low := wing.get_node_or_null("Lower") as Node3D
	if up == null or low == null:
		return {}
	return {"nodes": [up, low], "basis0": [up.basis, low.basis]}


# The tagged wings get their joints on the first frame the body is driven, not when it is built: a body only built
# (a test, a picture made and thrown away) keeps just its own rig, and the skinning is only paid for wings that move.
func _make_joints() -> void:
	_jointed = true
	for e in _wings:
		if e.has("tagged"):
			var sk := articulate(e["node"], e["side"])
			if sk != null and _demon():
				e["shut"] = _add_fold(e["node"], sk, e["side"])
			if sk != null:
				e["sk"] = sk
				e["axes"] = sk.get_meta("axes")
		elif e.has("chain") and _demon() and e["chain"]["kind"] == "feather":
			e["shut"] = _add_feather_fold(e)


# The shut wing's shape (wing_fold.gd) on a jointed wing's meshes, worked out in the SHUT pose. [the meshes that got it]
func _add_fold(wing: Node3D, sk: Skeleton3D, side: float) -> Array:
	var fit: Dictionary = WingFold.fit_of(wing.get_parent())
	var p := _pose_of(SHUT[0], SHUT[1], SHUT[2], SHUT[3], SHUT[4])
	var b := _shoulder(p)
	_set_joints(sk, side, _joint_quats(sk.get_meta("axes"), p, b, NO_LAG, _style == "membrane"))
	for i in 4:
		var ft := sk.find_bone("finger%d_t" % i)
		if ft >= 0:   # (wing_fold.gd close_fingers: each finger's far half turns as the hand's)
			sk.set_bone_pose_rotation(ft, sk.get_bone_pose_rotation(B_HAND_T))
	var poses := []
	for i in sk.get_bone_count():
		poses.append(sk.get_bone_global_pose(i) * sk.get_bone_global_rest(i).affine_inverse())
	var out := []
	for mi in sk.get_children():
		if mi is MeshInstance3D and (mi as MeshInstance3D).mesh is ArrayMesh and mi.has_meta("wing_desc"):
			var d: Array = mi.get_meta("wing_desc")
			var overrides := []
			for s in mi.get_surface_override_material_count():
				overrides.append(mi.get_surface_override_material(s))
			if not sk.has_meta("fold_bones"):
				sk.set_meta("fold_bones", [WingFold.bones_of(d[0], d[1], fit), _mirror_basis(b, side)])
			mi.mesh = WingFold.shaped(mi.mesh, d[0], d[1], side, fit, poses, _mirror_basis(b, side))
			for s in mini(overrides.size(), mi.get_surface_override_material_count()):
				mi.set_surface_override_material(s, overrides[s])
			out.append(mi)
	return out


# The same for a wing of feathers in sections: each section's own mesh gets the shape.
func _add_feather_fold(e: Dictionary) -> Array:
	var ch: Dictionary = e["chain"]
	var side: float = e["side"]
	var wing: Node3D = e["node"]
	var p := _pose_of(SHUT[0], SHUT[1], SHUT[2], SHUT[3], SHUT[4])
	var b := _shoulder(p)
	_turn_sections(ch, side, _joint_quats(ch["axes"], p, b, NO_LAG, false))
	var m := Vector3(side, 1.0, 1.0)
	var at := Transform3D(_mirror_basis(b, side) * (e["basis0"] as Basis), Vector3.ZERO)
	var joints := [Vector3.ZERO, (ch["nodes"][1] as Node3D).position * m, ((ch["nodes"][1] as Node3D).position + (ch["nodes"][2] as Node3D).position) * m]
	var far: Vector3 = wing.get_meta("hand_end", joints[2] + (joints[2] - joints[1]) * 0.6)
	var fit: Dictionary = WingFold.fit_of(wing.get_parent())
	var out := []
	for k in 3:
		var n: Node3D = ch["nodes"][k]
		at = at * n.transform
		for mi in n.get_children():
			if mi is MeshInstance3D and (mi as MeshInstance3D).mesh is ArrayMesh:
				mi.mesh = WingFold.feathers(mi.mesh, k, joints, far, side, fit, at * (mi as MeshInstance3D).transform)
				out.append(mi)
	return out


const NO_LAG := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.0]


static func _turn_sections(ch: Dictionary, side: float, q: Array) -> void:
	# (no feather twins here: the arm takes a little of the trailing flutter, the hand half the tip's lag)
	var arm_q: Quaternion = Quaternion.IDENTITY.slerp(q[0], 0.5)
	var hand_q: Quaternion = (q[3] as Quaternion) * Quaternion.IDENTITY.slerp(q[4], 0.6)
	var turns := [arm_q, q[1], hand_q]
	for i in 3:
		(ch["nodes"][i] as Node3D).basis = Basis(_mirror_q(turns[i], side)) * (ch["basis0"][i] as Basis)


static func _set_joints(sk: Skeleton3D, side: float, q: Array) -> void:
	sk.set_bone_pose_rotation(B_ARM, Quaternion.IDENTITY)
	for i in 5:
		sk.set_bone_pose_rotation([B_ARM_T, B_FORE, B_FORE_T, B_HAND, B_HAND_T][i], _mirror_q(q[i], side))


# A wing built in span sections instead (lightkeeper.gd, deeplure.gd): "Arm" under the wing node, its child "Forearm"
# (at the elbow), its child "Hand" (at the wrist), each carrying its own part of the wing. Those nodes are turned
# directly, as the bones would be. Membrane if any part is named "Membrane". {} if the wing isn't built that way.
static func _sections(wing: Node3D, side: float) -> Dictionary:
	var arm := wing.get_node_or_null("Arm") as Node3D
	var fore := arm.get_node_or_null("Forearm") as Node3D if arm else null
	var hand := fore.get_node_or_null("Hand") as Node3D if fore else null
	if hand == null:
		return {}
	var m := Vector3(side, 1.0, 1.0)
	var arm_ax := (fore.position * m).normalized()
	var fore_ax := (hand.position * m).normalized()
	var kind := "membrane" if not wing.find_children("Membrane*", "", true, false).is_empty() else "feather"
	return {"nodes": [arm, fore, hand], "basis0": [arm.basis, fore.basis, hand.basis], "axes": [arm_ax, fore_ax, fore_ax],
			"kind": kind}


# Skins the wing node's tagged meshes onto a skeleton of its own (made here, under the wing node); null if none is tagged.
static func articulate(wing: Node3D, side: float) -> Skeleton3D:
	var mis := []
	for c in wing.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null and (c as MeshInstance3D).mesh.has_meta(META):
			mis.append(c)
	if mis.is_empty():
		return null
	var desc: Dictionary = (mis[0] as MeshInstance3D).mesh.get_meta(META)
	var xf0: Transform3D = (mis[0] as MeshInstance3D).transform
	var j: Array = desc["joints"]
	var m := Vector3(side, 1.0, 1.0)
	var pts := [j[0], j[0], j[1], j[1], j[2], (j[2] as Vector3).lerp(j[3], 0.45)]
	var glob := []
	for p in pts:
		glob.append(xf0 * ((p as Vector3) * m))
	var sk := Skeleton3D.new()
	sk.name = "WingBones"
	for i in BONES.size():
		sk.add_bone(BONES[i])
	for i in BONES.size():
		if PARENT[i] >= 0:
			sk.set_bone_parent(i, PARENT[i])
		var at: Vector3 = glob[i] - (glob[PARENT[i]] if PARENT[i] >= 0 else Vector3.ZERO)
		sk.set_bone_rest(i, Transform3D(Basis(), at))
	sk.reset_bone_poses()
	var skin := Skin.new()
	for i in BONES.size():
		skin.add_bind(i, Transform3D(Basis(), -(glob[i] as Vector3)))
	# the joints' own axes (right wing, for the pose maths): along the arm, the forearm, the hand
	var sc := xf0.basis.get_scale()
	var jr := []
	for p in j:
		jr.append((p as Vector3) * sc)
	sk.set_meta("axes", [((jr[1] as Vector3) - jr[0]).normalized(), ((jr[2] as Vector3) - jr[1]).normalized(),
			((jr[3] as Vector3) - jr[2]).normalized()])
	sk.set_meta("kind", desc["kind"])
	wing.add_child(sk)
	for mi: MeshInstance3D in mis:
		var overrides := []
		for s in mi.get_surface_override_material_count():
			overrides.append(mi.get_surface_override_material(s))
		var mesh := _skinned(mi.mesh, mi.mesh.get_meta(META), side, mi.transform)
		wing.remove_child(mi)
		sk.add_child(mi)
		mi.transform = Transform3D.IDENTITY
		mi.mesh = mesh
		for s in mini(overrides.size(), mi.get_surface_override_material_count()):
			mi.set_surface_override_material(s, overrides[s])
		mi.skin = skin
		mi.skeleton = NodePath("..")
		if desc["kind"] == "membrane":
			mi.set_meta("wing_desc", [desc, sc.x])
	if wing.has_meta("close_fingers"):
		WingFold.close_fingers(sk, side, desc, sc.x)
	return sk


# The mesh with bone weights (and the transform it hung by baked in). Cached: every body shares it.
static func _skinned(src: Mesh, desc: Dictionary, side: float, xf: Transform3D) -> ArrayMesh:
	var key := "%d|%d|%s" % [src.get_instance_id(), int(side), str(xf)]
	if _skinned_cache.has(key):
		return _skinned_cache[key]
	var out := ArrayMesh.new()
	var j: Array = desc["joints"]
	var span := maxf((j[2] as Vector3).distance_to(j[0]), 0.05)
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		var am := src as ArrayMesh
		var fmt: int = am.surface_get_format(s) if am else 0
		var prim: int = am.surface_get_primitive_type(s) if am else Mesh.PRIMITIVE_TRIANGLES
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n := verts.size()
		var right := PackedVector3Array()
		right.resize(n)
		for i in n:
			right[i] = Vector3(verts[i].x * side, verts[i].y, verts[i].z)
		if desc["kind"] == "membrane" and arr[Mesh.ARRAY_TEX_UV] != null and WingFold._is_skin(arr[Mesh.ARRAY_TEX_UV]):
			_before_bones(right, arr, desc, span)
			for i in n:
				verts[i] = Vector3(right[i].x * side, right[i].y, right[i].z)
			arr[Mesh.ARRAY_VERTEX] = verts
		var wts: Array
		if desc["kind"] == "feather":
			wts = _feather_weights(right, arr[Mesh.ARRAY_INDEX], j, span)
		else:
			# (each place once: the triangles share few points)
			var seen := {}
			var once := PackedVector3Array()
			var at := PackedInt32Array()
			at.resize(n)
			for i in n:
				var k = seen.get(right[i])
				if k == null:
					k = once.size()
					seen[right[i]] = k
					once.append(right[i])
				at[i] = k
			var w1 := _membrane_weights(once, j, desc.get("fingers", []), span)
			wts = []
			wts.resize(n)
			for i in n:
				wts[i] = w1[at[i]]
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		bones.resize(n * 4)
		weights.resize(n * 4)
		for i in n:
			var w: Dictionary = wts[i]
			var ks := w.keys()
			ks.sort_custom(func(a, b): return w[a] > w[b])
			var tot := 0.0
			for k in mini(4, ks.size()):
				tot += float(w[ks[k]])
			for k in 4:
				if k < ks.size() and tot > 0.0:
					bones[i * 4 + k] = int(ks[k])
					weights[i * 4 + k] = float(w[ks[k]]) / tot
				else:
					bones[i * 4 + k] = 0
					weights[i * 4 + k] = 0.0
		# the rest position, for shaders that pattern by it (VERTEX is skinned by the time they see it)
		var flags := 0
		for c in 4:
			if arr[Mesh.ARRAY_CUSTOM0 + c] != null:
				var shift: int = Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS
				flags |= ((fmt >> shift) & Mesh.ARRAY_FORMAT_CUSTOM_MASK) << shift
		if arr[Mesh.ARRAY_CUSTOM0] == null:
			var rest := PackedFloat32Array()
			rest.resize(n * 4)
			for i in n:
				rest[i * 4] = verts[i].x
				rest[i * 4 + 1] = verts[i].y
				rest[i * 4 + 2] = verts[i].z
			arr[Mesh.ARRAY_CUSTOM0] = rest
			flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		# baked: the transform the mesh hung by (a scaled-down copy on a smaller body)
		if xf != Transform3D.IDENTITY:
			var nb := xf.basis.inverse().transposed()
			var vv := PackedVector3Array()
			vv.resize(n)
			for i in n:
				vv[i] = xf * verts[i]
			arr[Mesh.ARRAY_VERTEX] = vv
			if arr[Mesh.ARRAY_NORMAL] != null:
				var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
				for i in nn.size():
					nn[i] = (nb * nn[i]).normalized()
				arr[Mesh.ARRAY_NORMAL] = nn
		arr[Mesh.ARRAY_BONES] = bones
		arr[Mesh.ARRAY_WEIGHTS] = weights
		out.add_surface_from_arrays(prim, arr, [], {}, flags)
		out.surface_set_material(s, src.surface_get_material(s))
	_skinned_cache[key] = out
	return out


# The skin of a demon's wing lies in front of its bones, on the body's side (Ted, Dec 31: "The boney-spine parts of the Trickster's wings
# are clipping into the fleshy part... please fix all demon wings with this same issue"). Every skin's script lets it billow back from
# bone to bone, as a bat's does; half shut, as they run or come to a stop, the slack by the body then lay over the arm. So what is behind
# the bone nearest to it goes as far in front of it, and a little further quickly, clear of the bone's own thickness.
const SKIN_CLEAR := 0.05          # of the arm's length

static func _before_bones(right: PackedVector3Array, arr: Array, desc: Dictionary, span: float) -> void:
	var bones = WingFold.bones_of(desc, 1.0, WingFold.FIT)
	var nr = arr[Mesh.ARRAY_NORMAL]
	var done := {}
	for i in right.size():
		var p := right[i]
		var z = done.get(p)
		if z == null:
			var near: Array = bones.nearest(p)
			var bz: float = WingFold.Bones.at(bones.open[near[0]], near[1]).z
			z = [maxf(p.z - bz, minf(sqrt(near[2]) * 0.6, SKIN_CLEAR * span)) + bz, p.z < bz]
			done[p] = z
		right[i].z = z[0]
		if z[1] and nr is PackedVector3Array:
			nr[i] = Vector3(-nr[i].x, -nr[i].y, nr[i].z)
	arr[Mesh.ARRAY_NORMAL] = nr


# Feathers: each one is an island of the mesh. It goes with the bone its root (the end nearest the wing's leading
# edge) is on, and toward its tip onto that bone's far twin, so its tip trails.
static func _feather_weights(p: PackedVector3Array, idx, j: Array, span: float) -> Array:
	var n := p.size()
	var up := []   # (an Array: the lambda below must change the very same one)
	up.resize(n)
	for i in n:
		up[i] = i
	var find := func(x: int) -> int:
		while up[x] != x:
			up[x] = up[up[x]]
			x = up[x]
		return x
	var seen := {}
	for i in n:
		var k := Vector3i((p[i] * 4000.0).round())
		if seen.has(k):
			var a: int = find.call(i)
			var b: int = find.call(seen[k])
			if a != b:
				up[a] = b
		else:
			seen[k] = i
	var tri_n: int = (idx as PackedInt32Array).size() if idx != null else n
	for t in range(0, tri_n, 3):
		var ia: int = idx[t] if idx != null else t
		for d in [1, 2]:
			var ib: int = idx[t + d] if idx != null else t + d
			var a: int = find.call(ia)
			var b: int = find.call(ib)
			if a != b:
				up[a] = b
	# each island's root: its point nearest the leading edge (shoulder, elbow, wrist, hand)
	var best := {}   # island -> [distance, vertex]
	for i in n:
		var r: int = find.call(i)
		var d := _polyline(p[i], j)[1] as float
		if not best.has(r) or d < best[r][0]:
			best[r] = [d, i]
	var reach := span * 0.9
	var out := []
	out.resize(n)
	var memo := {}
	for i in n:
		var r: int = find.call(i)
		if not memo.has(r):
			var root: Vector3 = p[best[r][1]]
			memo[r] = [root, _chain(float(_polyline(root, j)[0]))]
		var root_p: Vector3 = memo[r][0]
		var chain: Dictionary = memo[r][1]
		var t := pow(clampf(p[i].distance_to(root_p) / reach, 0.0, 1.0), 1.3)
		var w := {}
		for b in chain:
			var twin := int(b) + 1
			w[b] = w.get(b, 0.0) + float(chain[b]) * (1.0 - t)
			w[twin] = w.get(twin, 0.0) + float(chain[b]) * t
		out[i] = w
	return out


# A membrane: by the nearest bone lines (the arm, the forearm, each finger), blended between the two nearest; skin far
# from any bone takes part of the far twin's weight, so it billows.
static func _membrane_weights(p: PackedVector3Array, j: Array, fingers: Array, span: float) -> Array:
	var S: Vector3 = j[0]
	var E: Vector3 = j[1]
	var W: Vector3 = j[2]
	# [a, b, bone at a, bone at b, share of b by t: blend start]
	var segs := [[S, E, B_ARM, B_FORE, 0.75], [E, W, B_FORE, B_HAND, 0.85]]
	for f in fingers:
		segs.append([W, f[0], B_HAND, B_HAND_T, 0.0])
		segs.append([f[0], f[1], B_HAND_T, B_HAND_T, 0.0])
	var out := []
	out.resize(p.size())
	for i in p.size():
		var d1 := INF
		var d2 := INF
		var w1 := {}
		var w2 := {}
		for s in segs:
			var a: Vector3 = s[0]
			var b: Vector3 = s[1]
			var ab := b - a
			var t := clampf((p[i] - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
			var d := p[i].distance_to(a + ab * t)
			var k := 0.0
			if s[2] == s[3]:
				k = 0.0
			elif float(s[4]) > 0.0:
				k = smoothstep(float(s[4]), 1.0, t) * 0.5
			else:
				k = t * 0.5
			var w := {s[2]: 1.0 - k}
			w[s[3]] = w.get(s[3], 0.0) + k
			if d < d1:
				d2 = d1
				w2 = w1
				d1 = d
				w1 = w
			elif d < d2:
				d2 = d
				w2 = w
		var e := 0.0025 * span
		var a1 := 1.0 / (d1 * d1 + e * e)
		var a2 := 1.0 / (d2 * d2 + e * e) if d2 < INF else 0.0
		var billow := clampf(d1 / (0.3 * span), 0.0, 1.0) * 0.7
		var w := {}
		for pair in [[w1, a1], [w2, a2]]:
			for b in (pair[0] as Dictionary):
				var share: float = float(pair[0][b]) * float(pair[1]) / (a1 + a2)
				if int(b) in [B_ARM, B_FORE]:
					w[b] = w.get(b, 0.0) + share * (1.0 - billow)
					w[int(b) + 1] = w.get(int(b) + 1, 0.0) + share * billow
				else:
					w[b] = w.get(b, 0.0) + share
		out[i] = w
	return out


# [where along the leading edge the point is nearest (0 shoulder, 1 elbow, 2 wrist, 3 hand's end), how far from it]
static func _polyline(q: Vector3, j: Array) -> Array:
	var best_d := INF
	var best_s := 0.0
	for k in 3:
		var a: Vector3 = j[k]
		var b: Vector3 = j[k + 1]
		var ab := b - a
		var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0) if ab.length_squared() > 1e-8 else 0.0
		var d := q.distance_to(a + ab * t)
		if d < best_d:
			best_d = d
			best_s = k + t
	return [best_s, best_d]


# The chain bones a feather rooted at `s` along the leading edge goes with (blended across the joints).
static func _chain(s: float) -> Dictionary:
	var arm := 1.0 - smoothstep(0.8, 1.15, s)
	var hand := smoothstep(1.7, 2.05, s)
	var fore := maxf(0.0, 1.0 - arm - hand)
	var w := {}
	if arm > 0.001:
		w[B_ARM] = arm
	if fore > 0.001:
		w[B_FORE] = fore
	if hand > 0.001:
		w[B_HAND] = hand
	return w


# ================================================================ moving

# A wing burst (0..1: about 0.45 a plain jump, 1 a dash or Holy Leap). A weaker one doesn't cut a stronger one short.
func burst(power: float) -> void:
	if _wings.is_empty() or rig.flying or rig.hovering:
		return
	if _burst_t >= 0.0 and _burst_t < 0.12:
		_burst_p = maxf(_burst_p, power)   # (still taking off: the launch may yet turn out bigger)
		return
	if _burst_t >= 0.0 and power <= _burst_p and _burst_t < _burst_length():
		return
	_burst_t = 0.0
	_burst_p = clampf(power, 0.0, 1.0)
	_phase = 0.0


func _beats() -> int:
	return 1 if _burst_p < 0.6 else (2 if _burst_p < 0.85 else 3)


func _beat_time() -> float:
	return lerpf(0.36, 0.28, _burst_p)


func _burst_length() -> float:
	return _beats() * _beat_time() + BURST_SETTLE


# Every frame, from character_rig.gd's _process (after it has worked out the motion).
func update(delta: float, grounded: bool, own: bool, pos: Vector3) -> void:
	if _wings.is_empty() or delta <= 0.0:
		return
	if not _jointed:
		_make_joints()
	_t += delta
	_detect_bursts(grounded, own, pos)
	var vel: Vector3 = rig._vel
	var air: float = rig._air
	var speed: float = rig._speed
	var flying: bool = rig.flying or rig.hovering
	var in_air := air > 0.2
	var bat := _style == "membrane"
	# the state's weights, eased
	var ease := minf(1.0, delta * 6.0)
	_fly_w = lerpf(_fly_w, 1.0 if flying else 0.0, minf(1.0, delta * 5.0))
	_air_w = lerpf(_air_w, 1.0 if in_air and not flying else 0.0, ease)
	_move_w = lerpf(_move_w, smoothstep(0.4, 3.0, speed) if not in_air else 0.0, ease)
	_tuck_w = lerpf(_tuck_w, 1.0 if rig.crouching and not in_air and not flying else 0.0, ease)
	var target := _ground_pose(delta, speed)
	# in the air: spread and gliding; a fast drop sweeps them up and back
	if _air_w > 0.001:
		target = _mix(target, _glide_pose(vel), _air_w)
	# beats: flying, or a burst
	var beat_w := 0.0
	var amp := 0.0
	if _burst_t >= 0.0:
		_burst_t += delta
		var beats_end := _beats() * _beat_time()
		if _burst_t >= beats_end + BURST_SETTLE:
			_burst_t = -1.0
		else:
			beat_w = smoothstep(0.0, 0.05, _burst_t) * (1.0 - smoothstep(beats_end, beats_end + BURST_SETTLE, _burst_t))
			_phase = fposmod(minf(_burst_t, beats_end) / _beat_time(), 1.0) if _burst_t < beats_end else 0.0
			amp = lerpf(0.8, 1.15, _burst_p)
	if _fly_w > 0.001 and _burst_t < 0.0:
		# (a beat quickens when climbing hard, slows when coasting down)
		var hz := (2.6 if bat else 2.2) * (1.0 + 0.12 * clampf(vel.y / 6.0, -1.0, 1.0))
		_hard = move_toward(_hard, 1.0 if rig.fast_flight else 0.0, delta * 4.0)
		_phase = fposmod(_phase + delta * hz * (HoverFlap.WINGS if rig.hovering else lerpf(1.0, FastFlight.WINGS, _hard)), 1.0)
		beat_w = maxf(beat_w, _fly_w)
		amp = maxf(amp, lerpf(0.85, 1.12, _hard))
	if beat_w > 0.001:
		target = _mix(target, _beat_pose(_phase, amp, bat), beat_w)
	# smoothing (quick while beating: the beat itself is the motion)
	var follow := minf(1.0, delta * (30.0 if beat_w > 0.05 else 12.0))
	if _show_open() != _shown_open:
		_shown_open = not _shown_open
		_started = false   # (at once: a picture is taken a few frames later)
	if not _started:
		_started = true
		follow = 1.0
	for i in NP:
		_pose[i] = lerpf(_pose[i], target[i], follow)
	if _demon():
		# (shut standing about and crouched, open on the move, in the air, beating: the same weights as the pose's)
		var shut := 0.0 if _show_open() else lerpf(1.0 - _move_w, 1.0, _tuck_w) * (1.0 - _air_w) * (1.0 - beat_w)
		_fold = lerpf(_fold, shut * (1.0 - _rustle), follow)
		_shut_wings()
	_remember(delta)
	# the shoulders, and the joints
	var calm := _calm_basis(delta, grounded and not flying)
	var lag := _lags()
	for e in _wings:
		var side: float = e["side"]
		var p := _pose.duplicate()
		var extra: PackedFloat32Array = _side_pose[0 if side < 0.0 else 1]
		for i in NP:
			p[i] += extra[i]
		var b := _shoulder(p)
		var node: Node3D = e["node"]
		node.basis = calm * _mirror_basis(b, side) * (e["basis0"] as Basis)
		if e["sk"] != null:
			var q := _joint_quats(e["axes"], p, b, lag, bat)
			_set_joints(e["sk"], side, q)
		elif e.has("chain"):
			var ch: Dictionary = e["chain"]
			var q := _joint_quats(ch["axes"], p, b, lag, bat)
			_turn_sections(ch, side, q)
		if e.has("pair"):
			# the upper pair a touch ahead of the shoulder, the lower one trailing it (the stroke and sweep as the wing
			# sees them, as for the joints' lag)
			var pr: Dictionary = e["pair"]
			var inv := b.inverse()
			var stroke_ax := (inv * Vector3.BACK).normalized()
			var sweep_ax := (inv * Vector3.UP).normalized()
			var behind: Vector2 = (lag[0] as Vector2) + (lag[1] as Vector2)
			for i in 2:
				var k := -0.35 if i == 0 else 1.1
				var q := Quaternion(stroke_ax, clampf(behind.x * k, -0.45, 0.45)) * Quaternion(sweep_ax, clampf(-behind.y * k, -0.3, 0.3))
				(pr["nodes"][i] as Node3D).basis = Basis(_mirror_q(q, side)) * (pr["basis0"][i] as Basis)


# The shape on the wings, as shut as they are now (only when it changes).
func _shut_wings() -> void:
	if absf(_fold - _fold_set) < 0.001:
		return
	_fold_set = _fold if _fold > 0.001 else 0.0
	for e in _wings:
		for mi: MeshInstance3D in e.get("shut", []):
			mi.set_blend_shape_value(0, _fold_set)
		if e["sk"] != null:
			(e["sk"] as Skeleton3D).set_meta("shut", _fold_set)


static func _mix(a: PackedFloat32Array, b: PackedFloat32Array, k: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(NP)
	for i in NP:
		out[i] = lerpf(a[i], b[i], k)
	return out


static func _zero() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(NP)
	return out


func _pose_of(sweep: float, lift: float, pitch: float, elbow: float, wrist: float, twist := 0.0, trail := 0.0) -> PackedFloat32Array:
	return PackedFloat32Array([sweep, lift, pitch, elbow, wrist, twist, trail])


# Demons' wings shut when they stand still or crouch (Ted, Dec 19); angels' never do.
func _demon() -> bool:
	return rig != null and str(rig.get("role")) == "demon"


# The Wardrobe shows them open (Ted, Dec 20: "so you can see what they're supposed to look like").
func _show_open() -> bool:
	return rig != null and rig.get("wings_open") == true


func _closed() -> bool:
	return _demon() and not _show_open()


# Standing about (folded, breathing, a settle or a stretch now and then), on the move (folded in tight), crouching
# (tucked low). Also fills the one-sided extras.
func _ground_pose(delta: float, speed: float) -> PackedFloat32Array:
	var bat := _style == "membrane"
	var breath := sin(_t * TAU / 4.2)
	var idle := _pose_of(0.55, 0.02 + 0.035 * breath, 0.0, 0.08 + 0.04 * breath, 0.12 + 0.03 * breath, 0.0, 0.03 * breath)
	if _closed():
		# (Ted, Dec 19: "all of them should stay closed wings when stationary": a demon standing about keeps its wings
		# folded and tucked, breathing; they open when it moves, jumps or flies, as before)
		idle = _pose_of(SHUT[0], SHUT[1] + 0.016 * breath, SHUT[2] + 0.012 * breath, SHUT[3], SHUT[4])
		if _fins:
			idle = _pose_of(SHUT_FINS[0], SHUT_FINS[1] + 0.02 * breath, SHUT_FINS[2], SHUT_FINS[3] + 0.03 * breath, SHUT_FINS[4] + 0.03 * breath, 0.0, 0.02 * breath)
	elif _demon():
		idle = _pose_of(OPEN[0], OPEN[1] + 0.03 * breath, OPEN[2], OPEN[3] + 0.03 * breath, OPEN[4] + 0.03 * breath, 0.0, 0.02 * breath)
	var run := _pose_of(0.82, -0.06, 0.05, 0.42 if not bat else 0.5, 0.55 if not bat else 0.7, 0.0,
			0.06 + 0.05 * sin(_t * TAU * 5.5) * smoothstep(2.0, 9.0, speed))
	var tuck := _pose_of(0.9, -0.22, 0.02, 0.55 if not bat else 0.62, 0.7 if not bat else 0.85, 0.0, 0.02)
	if _closed():
		tuck = _pose_of(SHUT[0], SHUT[1], SHUT[2], SHUT[3], SHUT[4])
		if _fins:
			tuck = _pose_of(SHUT_FINS[0], SHUT_FINS[1] - 0.06, SHUT_FINS[2], SHUT_FINS[3], SHUT_FINS[4], 0.0, 0.02)
	idle = _mix(idle, run, _move_w)
	idle = _mix(idle, tuck, _tuck_w)
	# a settle or a stretch, standing still
	_side_pose = [_zero(), _zero()]
	_rustle = 0.0
	var still := 1.0 - _move_w
	_event_in -= delta
	if _event == "" and _event_in <= 0.0:
		if still > 0.8 and _air_w < 0.05 and _fly_w < 0.05 and _tuck_w < 0.05 and _burst_t < 0.0:
			var stretch := _rng.randf() < 0.35 and not _closed()   # (a demon's stay shut: only the small settle)
			_event = "stretch" if stretch else "settle"
			_event_t = 0.0
			_event_len = _rng.randf_range(2.4, 3.2) if stretch else _rng.randf_range(1.1, 1.6)
			_event_side = 0 if (not stretch or _rng.randf() < 0.5) else (-1 if _rng.randf() < 0.5 else 1)
		_event_in = _rng.randf_range(5.0, 12.0)
	if _event != "":
		_event_t += delta
		var f := _event_t / _event_len
		if f >= 1.0 or still < 0.5:
			_event = ""
		else:
			var add := _zero()
			if _event == "settle":
				# a small lift and half-open, a rustle of the feathers, settling back
				var up := sin(PI * minf(f / 0.55, 1.0))
				var env := smoothstep(0.0, 0.25, f) * (1.0 - smoothstep(0.6, 1.0, f))
				var shake := sin(_event_t * TAU * 9.0) * smoothstep(0.3, 0.45, f) * (1.0 - smoothstep(0.75, 1.0, f))
				add = _pose_of(-0.08 * env, 0.14 * up, 0.04 * env, -0.12 * env, -0.18 * env, 0.0, 0.1 * shake)
				if _closed() and not _fins:
					# (shut: a small shrug, the fingers easing open a crack and closing again)
					add = _pose_of(0.0, 0.05 * up, 0.03 * up, 0.0, 0.0)
					_rustle = maxf(0.0, 0.09 * up + 0.012 * shake) * still
			else:
				# the stretch: out and a little up, held, one slow beat, folded back with a shake (Dec 30: it went up to 0.75, where the wings
				# stood upright beside the head and came through any hair to the shoulders: scraps of it hung in the air by the ear)
				var open := smoothstep(0.0, 0.3, f) * (1.0 - smoothstep(0.72, 0.95, f))
				var beat := sin(clampf((f - 0.42) / 0.25, 0.0, 1.0) * TAU) * open
				add = _pose_of(-0.55 * open + 0.15 * beat, 0.12 * open - 0.14 * beat, 0.25 * open, -0.25 * open, -0.7 * open, 0.1 * open,
						0.08 * beat + 0.1 * sin(_event_t * TAU * 10.0) * smoothstep(0.82, 0.88, f) * (1.0 - smoothstep(0.9, 1.0, f)))
			for s in 2:
				var sd := -1 if s == 0 else 1
				if _event_side == 0 or _event_side == sd:
					_side_pose[s] = _mix(_zero(), add, still)
	return idle


# In the air, not flying: spread and gliding, a slow soar, the feathers fluttering in the wind; diving: up and back.
func _glide_pose(vel: Vector3) -> PackedFloat32Array:
	var soar := sin(_t * TAU * 0.6)
	var wind := smoothstep(2.0, 14.0, vel.length())
	var g := _pose_of(0.1, -0.08 + 0.05 * soar, 0.3, -0.1, -0.5, 0.06, 0.12 + 0.06 * wind * sin(_t * TAU * 7.0))
	if vel.y > 1.0:
		# rising (a jump's way up): half spread, still opening
		g = _mix(g, _pose_of(0.35, 0.3, 0.25, 0.15, 0.0, 0.0, 0.2), 0.45 * smoothstep(1.0, 6.0, vel.y))
	var dive := smoothstep(DIVE_SPEED * 0.6, DIVE_SPEED, -vel.y)
	if dive > 0.0:
		g = _mix(g, _pose_of(0.85, 0.55, 0.15, 0.35, 0.45, 0.0, 0.3 + 0.1 * sin(_t * TAU * 6.0)), dive)
	return g


# One beat, at phase f (0..1). The downstroke (the first part, quicker) from high and back to low and forward, spread
# wide, the leading edge pitched down, the primaries fanned (a bat's fingers spread); the upstroke folded at the elbow
# and wrist, the wing turned edge-on, the tips left trailing.
func _beat_pose(f: float, amp: float, bat: bool) -> PackedFloat32Array:
	var down := 0.5 if bat else 0.44
	var w := f / down * 0.5 if f < down else 0.5 + (f - down) / (1.0 - down) * 0.5
	var c := cos(TAU * w)      # 1 at the top, -1 at the bottom
	var s := sin(TAU * w)      # > 0 on the way down
	# folded most early in the upstroke, opening again before the top (the flick that starts the next downstroke)
	var fold := sin(PI * pow((w - 0.5) / 0.5, 0.7)) if w > 0.5 else 0.0
	var spread := maxf(s, 0.0)
	var lift := 0.28 + amp * 0.72 * c
	return _pose_of(
		# (a demon's a little further back: the skin is in front of the bones, _before_bones, and the elbows are out behind in flight)
		(0.48 if bat else 0.16) + amp * 0.22 * c,
		lift,
		# the higher it goes, the more the trailing edge turns back (raised with its chord still upright, the feathers
		# pointed in over the head like a hood); pitched down into the downstroke, turned edge-on for the upstroke
		0.32 + 0.55 * maxf(lift, 0.0) + amp * 0.26 * s,
		-0.12 * spread * amp + fold * amp * (0.75 if bat else 0.55),
		-0.5 * spread * amp + fold * amp * (1.0 if bat else 0.7),
		0.22 * amp * s,
		0.0)


# The shoulder's turn (right wing): sweep about the body's up axis, lift about its front, pitch about the wing's span.
func _shoulder(p: PackedFloat32Array) -> Basis:
	return Basis(Vector3.UP, p[P_SWEEP]) * Basis(Vector3.BACK, p[P_LIFT]) * Basis(Vector3.RIGHT, p[P_PITCH])


static func _mirror_basis(b: Basis, side: float) -> Basis:
	if side > 0.0:
		return b
	var q := b.get_rotation_quaternion()
	return Basis(Quaternion(q.x, -q.y, -q.z, q.w))


static func _mirror_q(q: Quaternion, side: float) -> Quaternion:
	return q if side > 0.0 else Quaternion(q.x, -q.y, -q.z, q.w)


# The shoulder's lift and sweep, kept for a moment, so the joints can follow them late.
func _remember(_delta: float) -> void:
	_hist_at = (_hist_at + 1) % _hist_t.size()
	_hist_t[_hist_at] = _t
	_hist[_hist_at * 2] = _pose[P_LIFT]
	_hist[_hist_at * 2 + 1] = _pose[P_SWEEP]


# The lift and sweep `ago` seconds back.
func _past(ago: float) -> Vector2:
	var want := _t - ago
	var n := _hist_t.size()
	var newer := Vector2(_hist[_hist_at * 2], _hist[_hist_at * 2 + 1])
	var newer_t := _hist_t[_hist_at]
	for k in range(1, n):
		var i := (_hist_at - k + n) % n
		var ti := _hist_t[i]
		var v := Vector2(_hist[i * 2], _hist[i * 2 + 1])
		if ti <= want:
			var span := newer_t - ti
			return v.lerp(newer, clampf((want - ti) / span, 0.0, 1.0) if span > 0.0 else 0.0)
		newer = v
		newer_t = ti
	return newer


# How far each joint lags the shoulder: [elbow, wrist, tip] x (lift, sweep), and the feathers' follow-through.
func _lags() -> Array:
	var now := _past(0.0)
	var a := _past(0.035)
	var b := _past(0.075)
	var c := _past(0.12)
	return [(a - now) * 0.35, (b - a) * 0.9, (c - b) * 1.1, clampf((b.x - now.x) * 0.9, -0.6, 0.6)]


# The joints' turns for the right wing (mirror for the left): [arm twin, forearm, forearm twin, hand, hand twin].
func _joint_quats(axes: Array, p: PackedFloat32Array, shoulder: Basis, lag: Array, bat: bool) -> Array:
	# the body's front and up axes as the wing sees them (right wing): the stroke and sweep turn about them
	var inv := shoulder.inverse()
	var stroke_ax := (inv * Vector3.BACK).normalized()
	var sweep_ax := (inv * Vector3.UP).normalized()
	var normal := Vector3.BACK      # (the wing lies in its own XY plane: folding turns about its normal)
	var arm_ax: Vector3 = axes[0]
	var fore_ax: Vector3 = axes[1]
	var hand_ax: Vector3 = axes[2]
	var le: Vector2 = lag[0]
	var lw: Vector2 = lag[1]
	var lt: Vector2 = lag[2]
	var trail: float = p[P_TRAIL] + lag[3]
	var lagq := func(l: Vector2) -> Quaternion:
		return Quaternion(stroke_ax, clampf(l.x, -0.5, 0.5)) * Quaternion(sweep_ax, clampf(-l.y, -0.4, 0.4))
	var q_fore: Quaternion = Quaternion(normal, p[P_ELBOW]) * lagq.call(le)
	var q_hand: Quaternion = Quaternion(normal, -p[P_WRIST]) * lagq.call(lw) * Quaternion(hand_ax, p[P_TWIST])
	var tip_fold := p[P_WRIST] * (0.45 if bat else 0.15)
	var q_tip: Quaternion = lagq.call(lt) * Quaternion(normal, -tip_fold) * Quaternion(hand_ax, p[P_TWIST] * 0.6 + trail * (0.5 if bat else 0.3))
	var q_arm_t := Quaternion(arm_ax, trail * 0.6)
	var q_fore_t := Quaternion(fore_ax, trail)
	return [q_arm_t, q_fore, q_fore_t, q_hand, q_tip]


# ================================================================ bursts, told from the motion

func _detect_bursts(grounded: bool, own: bool, pos: Vector3) -> void:
	var vel: Vector3 = rig._vel
	if rig.flying:
		_armed = grounded
		_dash_armed = true
		return
	if grounded:
		_floor_y = pos.y
		_armed = true
		_vy_peak = 0.0
	else:
		_vy_peak = maxf(_vy_peak, vel.y)
	# a launch: up off the ground (someone else's must have risen past a step's height too)
	if _armed and not grounded and vel.y > LAUNCH_SPEED and (own or pos.y - _floor_y > LAUNCH_RISE):
		_armed = false
		burst(_launch_power(_vy_peak))
	elif _burst_t >= 0.0 and _burst_t < 0.12 and not grounded:
		_burst_p = maxf(_burst_p, _launch_power(_vy_peak))
	# a burst of speed: a dash (any way but down), a shove, a bouncy pad's fling
	var dash := Vector3(vel.x, maxf(vel.y, 0.0), vel.z).length()
	if _dash_armed and dash > DASH_SPEED:
		_dash_armed = false
		burst(1.0)
	elif dash < DASH_SPEED * 0.7:
		_dash_armed = true


# A plain jump (5.6 m/s) is about 0.45, Holy Leap's (12) a full 1.
static func _launch_power(vy: float) -> float:
	return clampf((vy - 2.0) / 8.0, 0.35, 1.0)


# The wings ride the chest, which rocks with every step of the run (KayKit's chest twists about 14 degrees either
# way): on long wings that swung the tips about. This turns the wings back by most of the chest's rocking about its
# own average (so they still lean, crouch and turn with the body, only steadier). Model space, for the wing nodes.
func _calm_basis(delta: float, on_ground: bool) -> Basis:
	var skel: Skeleton3D = rig._sk
	if skel == null or _chest < 0:
		return Basis.IDENTITY
	var acting: bool = Time.get_ticks_msec() / 1000.0 < float(rig._action_until)
	_steady = move_toward(_steady, 0.0 if acting or rig.flying else (0.8 if on_ground else 0.5), delta * 4.0)
	# the chest's turn away from its rest (skeleton space); its average follows it slowly
	var q := skel.get_bone_global_pose(_chest).basis.get_rotation_quaternion() * _chest_rest.inverse()
	_chest_mean = _chest_mean.slerp(q, minf(1.0, delta * 2.5)).normalized()
	if _steady <= 0.001:
		return Basis.IDENTITY
	var k := Quaternion.IDENTITY.slerp(_chest_mean * q.inverse(), _steady)
	# (the wings sit in the chest's frame: undo it, apply the correction, put it back; then into model space)
	var in_chest := q.inverse() * k * q
	if not _model_known:
		_model_known = true
		var base := skel.get_parent()
		while base != null and base.get_parent() != rig:
			base = base.get_parent()
		if base is Node3D:
			var t := (base as Node3D).global_transform.affine_inverse() * skel.global_transform
			_to_model = Basis(t.basis.orthonormalized().get_rotation_quaternion())
	return _to_model * Basis(in_chest) * _to_model.inverse()
