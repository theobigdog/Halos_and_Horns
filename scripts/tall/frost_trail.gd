# The Frost Demon's trail (Ted, Dec 10, T15: "Can he possibly leave a quickly-fading trail of ice/water behind him when
# he moves?"). Each footfall while he moves along the ground leaves a patch of frost under that foot, feathery ice
# crystals on a wet sheen of meltwater; the frost melts back from its edges into the water and the water dries, the
# whole patch gone in LIFE s. Nothing while he stands still, nothing in the air.
#   - ONE MultiMesh of MAX flat quads (one draw), top-level so the patches stay where they were laid; reused
#     oldest-first. Each instance's custom data: x its age 0..1, y its own seed. FROST_SHADER draws it all (integer
#     hashes, colours as seen turned linear once). No particle systems, no instance uniforms.
#   - **Never a giveaway.** Patches are laid only while the body belongs to a player (a "snow_walker" up the tree:
#     the player, everyone else's copy of them, a minion) who is NOT disguised (`possessed_type` / `form` empty: a
#     disguise frees this body anyway, and its patches go with it), NOT invisible (`_vanished`, `vanish_time`) and
#     shown (is_visible_in_tree). Any of those and every patch is cleared at once (a hidden body's patches are hidden
#     with it already: the MultiMesh is its child). In the Wardrobe, its pictures, the shrine and the tools there is no
#     walker, so nothing is ever laid.
#   - each screen lays its own from what its copy of him does (cosmetic and local, like snow_tracks.gd: nothing sent).
#   - a footfall: a foot coming down to its standing height (model space, the rig's own) while he moves at
#     MIN_SPEED or more; the patch goes on what a ray down from that foot hits (the world's layer 1, his own body left
#     out), only if that is within ON_GROUND of his feet (and, for the player's own body, is_on_floor()).
# Use: FrostTrail.attach(sk) from the lower body's add().
extends Node3D

const MAX := 20             # patches in the pool (running he lays ~14 a second, each lasting 1.3 s)
const LIFE := 1.3           # s from laid to gone (Ted: "quickly-fading"; the brief: 1-1.5 s)
const MIN_SPEED := 0.7      # m/s along the ground before he leaves any
const PLANT := 0.045        # model units: a foot within this of its rest height is down
const STRIDE := 0.22        # m: a foot that stays down lays its next patch only this far on
const ON_GROUND := 0.16     # m: the ground must be this near his feet
const SIZE := 0.9           # model units across (his big furry foot and a hand round it: ~0.4 m in a game)

var _mmi: MultiMeshInstance3D
var _mm: MultiMesh
var _sk: Skeleton3D
var _born := PackedFloat32Array()   # clock at laying, -1 free
var _seed := PackedFloat32Array()
var _next := 0
var _clock := 0.0
var _live := 0
var _feet := []             # [foot bone, toes bone, rest height, was down, last patch (Vector3 or null)]
var _last_pos := Vector3.INF
var _rng := RandomNumberGenerator.new()


static var _mat: ShaderMaterial = null


static func material() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new()
		sh.code = FROST_SHADER
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_mat.render_priority = 1
	return _mat


static func _quad() -> PlaneMesh:
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	return q


static func attach(sk: Skeleton3D) -> Node3D:
	var old := sk.get_node_or_null("FrostTrail")
	if old != null:
		return old
	var t = load("res://scripts/tall/frost_trail.gd").new()
	t.name = "FrostTrail"
	sk.add_child(t)
	return t


# A tiny MultiMesh drawing the shader once (fx_warmup.gd puts it in front of a new camera).
static func warm_node() -> Node3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _quad()
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3.ONE * 0.002), Vector3.ZERO))
	mm.set_instance_custom_data(0, Color(0.3, 0.5, 0.0, 0.0))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = material()
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 4.0
	return mmi


func _ready() -> void:
	_sk = get_parent() as Skeleton3D
	_rng.seed = 41207
	_born.resize(MAX)
	_born.fill(-1.0)
	_seed.resize(MAX)
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = _quad()
	_mm.instance_count = MAX
	_hide_all()
	_mmi = MultiMeshInstance3D.new()
	_mmi.name = "Patches"
	_mmi.multimesh = _mm
	_mmi.material_override = material()
	_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mmi.top_level = true
	add_child(_mmi)
	_mmi.global_transform = Transform3D.IDENTITY
	if _sk != null:
		for s in ["l", "r"]:
			var f := _sk.find_bone("foot." + s)
			var t := _sk.find_bone("toes." + s)
			if f >= 0:
				_feet.append([f, t, _sk.get_bone_global_rest(f).origin.y, true, null])


func _process(delta: float) -> void:
	step(delta)


# One step (the preview tools call it themselves at their own rate).
func step(delta: float) -> void:
	if _sk == null:
		return
	var dt := minf(delta, 0.1)
	_clock += dt
	var walker := _walker()
	if walker == null or not is_visible_in_tree() or _hidden(walker):
		_clear()
		return
	_mmi.global_transform = Transform3D.IDENTITY
	# how fast he's going along the ground (his body, as this screen shows it)
	var here := _sk.global_transform.origin
	var speed := 0.0
	var jumped := false
	if _last_pos != Vector3.INF:
		var d := Vector2(here.x - _last_pos.x, here.z - _last_pos.z).length()
		jumped = d > 2.0 or absf(here.y - _last_pos.y) > 1.0   # (a portal, a respawn: start afresh)
		speed = d / maxf(dt, 1e-4)
	_last_pos = here
	var sk_scale := _sk.global_transform.basis.get_scale().x
	for f in _feet:
		var y: float = _sk.get_bone_global_pose(f[0]).origin.y
		var down: bool = y < float(f[2]) + PLANT
		if jumped:
			f[4] = null
		if down and speed >= MIN_SPEED and not jumped:
			var at := _foot_at(f)
			var far: bool = f[4] == null or Vector2(at.x - (f[4] as Vector3).x, at.z - (f[4] as Vector3).z).length() > STRIDE
			if (not f[3] or far):
				if _lay(at, walker, sk_scale):
					f[4] = at
		f[3] = down
	_age()


# Where a foot's patch goes: between the ankle and the toes (world).
func _foot_at(f: Array) -> Vector3:
	var a := _sk.get_bone_global_pose(f[0]).origin
	var b := a
	if int(f[1]) >= 0:
		b = _sk.get_bone_global_pose(f[1]).origin
	return _sk.global_transform * a.lerp(b, 0.55)


func _lay(at: Vector3, walker: Node3D, sk_scale: float) -> bool:
	if walker is CharacterBody3D and not (walker as CharacterBody3D).is_on_floor():
		return false
	var world := get_world_3d()
	if world == null:
		return false
	var feet := walker.global_position.y
	var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, feet + 0.4, at.z), Vector3(at.x, feet - 0.6, at.z), 1)
	if walker is CollisionObject3D:
		q.exclude = [(walker as CollisionObject3D).get_rid()]
	var hit := world.direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return false
	var up: Vector3 = hit["normal"]
	var gp: Vector3 = hit["position"]
	if up.y < 0.6 or absf(feet - gp.y) > ON_GROUND:
		return false   # (a wall, or he's in the air)
	var fwd := -_sk.global_transform.basis.z
	fwd = (fwd - up * fwd.dot(up)).normalized()
	if fwd.length_squared() < 0.5:
		fwd = Vector3.FORWARD
	var side := up.cross(fwd).normalized()
	var s := SIZE * sk_scale * _rng.randf_range(0.85, 1.15)
	var turn := Basis(up, _rng.randf_range(-0.5, 0.5))
	var bs := turn * Basis(side * s, up, -fwd * s * 1.15)
	var i := _next
	_next = (_next + 1) % MAX
	_born[i] = _clock
	_seed[i] = _rng.randf()
	_mm.set_instance_transform(i, Transform3D(bs, gp + up * 0.012))
	_mm.set_instance_custom_data(i, Color(0.0, _seed[i], 0.0, 0.0))
	return true


func _age() -> void:
	var top := 0
	_live = 0
	for i in MAX:
		if _born[i] < 0.0:
			continue
		var a := (_clock - _born[i]) / LIFE
		if a >= 1.0:
			_born[i] = -1.0
			_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
			continue
		_mm.set_instance_custom_data(i, Color(a, _seed[i], 0.0, 0.0))
		_live += 1
		top = i + 1
	_mm.visible_instance_count = top


func _clear() -> void:
	_last_pos = Vector3.INF
	for f in _feet:
		f[4] = null
		f[3] = true
	if _live == 0 and _mm.visible_instance_count == 0:
		return
	_born.fill(-1.0)
	_live = 0
	_next = 0
	_hide_all()


func _hide_all() -> void:
	for i in MAX:
		_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
	_mm.visible_instance_count = 0


# Hidden from view, or looking like a prop: then he leaves nothing (it would give him away).
static func _hidden(w: Node) -> bool:
	for field in ["possessed_type", "form"]:
		var v = w.get(field)
		if v != null and str(v) != "":
			return true
	if w.get("_vanished") == true:
		return true
	var vt = w.get("vanish_time")
	return vt != null and float(vt) > 0.0


# The player (or remote player, or minion) this body belongs to: the nearest "snow_walker" up the tree.
func _walker() -> Node3D:
	var n := get_parent()
	while n != null:
		if n.is_in_group("snow_walker"):
			return n as Node3D
		n = n.get_parent()
	return null


# A patch of frost on meltwater, in the quad's own space (x across, z along his way; -0.5..0.5). The frost: feathery
# crystals growing out from a few seeds, each a spine with barbs (a fern of ice), white with a cold blue in it and a
# glitter; under and round it a dark glossy sheen of water. Age a: the frost melts back from its edges (patchily,
# along a noise) into the water, then the water dries from its edges; gone at 1.
const FROST_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
varying vec2 lp;
varying vec2 cd;
uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h2(vec2 p) { ivec2 c = ivec2(floor(p)); return float(ih(uint(c.x) ^ ih(uint(c.y) + 2654435769u)) & 16777215u) / 16777215.0; }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
void vertex() {
	lp = VERTEX.xz * 2.0;   // -1..1
	cd = INSTANCE_CUSTOM.xy;
}
// a fern of ice from o along direction d: the spine, and barbs off it at 50 degrees, shorter toward its tip
float fern(vec2 p, vec2 o, vec2 d, float len, float sd) {
	vec2 q = p - o;
	float along = dot(q, d);
	float across = dot(q, vec2(-d.y, d.x));
	float t = along / len;
	if (t < -0.05 || t > 1.0) { return 0.0; }
	float spine = 1.0 - smoothstep(0.006, 0.02, abs(across));
	float pitch = 0.055;
	float s = abs(across);
	float k = (along - s * 0.84) / pitch;   // barbs leaning out toward the tip
	float barb = 1.0 - smoothstep(0.05, 0.22, abs(fract(k) - 0.5));
	float reach = (1.0 - t) * len * 0.42 * (0.7 + 0.6 * h2(vec2(floor(k) + 7.0, sd * 91.0 + sign(across))));
	barb *= 1.0 - smoothstep(reach * 0.8, reach, s);
	return max(spine, barb * 0.85) * (1.0 - smoothstep(0.85, 1.0, t));
}
void fragment() {
	float a = cd.x;
	float sd = cd.y * 97.0;
	vec2 p = lp;
	float r = length(p * vec2(1.0, 0.92));
	// the patch's ragged outline, and the melt front moving in from it
	float edge = n2(p * 3.0 + sd) * 0.35 + n2(p * 7.0 + sd * 1.7) * 0.15;
	float body = r + edge - 0.3;               // < 0.6 inside the patch
	float melt = mix(0.62, -0.1, smoothstep(0.0, 0.8, a));   // the frost's edge, moving in
	float dry = mix(0.72, 0.15, smoothstep(0.45, 1.0, a));   // the water's edge, moving in later
	// frost: a few ferns of ice from seeds near the middle, a fine rime between them
	float ice = 0.0;
	for (int i = 0; i < 5; i++) {
		float fi = float(i);
		float an = 6.2832 * (fi / 5.0 + 0.13 * h2(vec2(fi, sd)));
		vec2 o = (vec2(h2(vec2(fi, sd + 3.0)), h2(vec2(fi, sd + 5.0))) - 0.5) * 0.35;
		vec2 d = vec2(cos(an), sin(an));
		ice = max(ice, fern(p, o, d, 0.55 + 0.25 * h2(vec2(fi, sd + 9.0)), sd + fi));
	}
	float rime = smoothstep(0.45, 0.75, n2(p * 22.0 + sd)) * 0.7;
	// (and a thin frosted film under it all, so the patch reads from a distance)
	float film = 0.5 + 0.2 * n2(p * 9.0 + sd * 2.0);
	float frost = max(max(ice, rime), film) * (1.0 - smoothstep(melt - 0.08, melt, body));
	float glitter = step(0.985, h2(p * 60.0 + vec2(sd, floor(TIME * 3.0)))) * frost;
	float wet = (1.0 - smoothstep(dry - 0.1, dry, body)) * (1.0 - smoothstep(0.75, 1.0, a));
	float alpha = max(frost * 0.92, wet * 0.42);
	if (alpha < 0.01) { discard; }
	vec3 frost_c = mix(vec3(0.72, 0.86, 0.98), vec3(0.97, 0.99, 1.0), max(ice, rime * 0.6));
	vec3 water_c = vec3(0.10, 0.16, 0.2);
	float fw = frost * 0.92 / max(alpha, 1e-3);
	ALBEDO = lin(mix(water_c, frost_c, fw));
	ROUGHNESS = mix(0.04, 0.55, fw);
	SPECULAR = mix(0.9, 0.4, fw);
	EMISSION = lin(vec3(0.55, 0.8, 1.0)) * (0.1 * frost + 0.12 * ice + 1.2 * glitter);
	ALPHA = alpha;
}
"""
