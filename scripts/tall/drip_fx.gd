# Water dripping off a character (Ted, Dec 10, T12: "Can we add a little bit of water-dripping particle effects to the
# Water Elemental?"). Now and then a drop swells at one of the character's drip points (fingertips, chin, the free ends
# of fins and ribbons), hangs there a moment growing, lets go with the speed the point had, falls, and makes a small
# ring on the ground that spreads and fades. A few at a time, never a stream.
#   - ONE MultiMesh (MAX instances, one draw), top-level so a fallen drop stays where it fell while he runs on; each
#     instance's custom data says what it is (x: 0 a drop, 1 a ring; y: its age 0..1; z: a drop's stretch; w: its size in
#     metres) and DRIP_SHADER draws it: a drop is a camera-facing teardrop standing upright (stretched while it falls),
#     glassy, with a glint; a ring lies flat. No particle systems, no instance uniforms; the script moves the few drops.
#   - its own RandomNumberGenerator with a fixed seed (cosmetic and local: nothing is sent, nothing need match).
#   - nothing runs while the character is hidden (is_visible_in_tree: a hidden player, first person, a Wardrobe piece
#     card for another slot), and anything in the air is dropped at once; the first drop waits START s, so the Wardrobe
#     bake (a handful of frames, each step capped at 0.1 s) never catches one mid-fall.
#   - the ground: a ray down (the world's layer 1, the walker's own body left out) where there's a physics world, or
#     the character's own feet level (model y 0) where there's none (the Wardrobe's stage, the preview tools).
# Use: DripFx.attach(sk, "WaterDrips_upper", points), points = [[model-space rest position, {bone: weight}], ...]
# (skinned as the mesh there is: each point follows its bones).
extends Node3D

const MAX := 10            # instances in the pool (a drop becomes its own ring)
const START := 1.6         # s before the first drop
const GAP := Vector2(1.0, 2.6)      # s between one drop starting to swell and the next, a node (a first guess)
const SWELL := Vector2(0.7, 1.4)    # s a drop hangs, growing
const RING := 0.55         # s a ring takes to spread and fade
const SIZE := 0.02         # m, a full drop's width (stylized: several times a real one, or it is a pixel at play distance)
const GRAVITY := 9.8
const NO_GROUND := 1.4     # s a drop may fall with nothing found under it before it's gone

var points := []           # [[bone index, local point], ...] per drip point (local = the bone's rest inverse * point)
var weights := []          # per drip point: its weights, matching points
var _mmi: MultiMeshInstance3D
var _mm: MultiMesh
var _drops := []           # live: {src, state (0 swell, 1 fall, 2 ring), t, life, pos, vel, floor, size}
var _wait := START
var gap := GAP
var _rng := RandomNumberGenerator.new()
var _sk: Skeleton3D
var started := 0            # drops started (the preview tools count them)


static var _mat: ShaderMaterial = null


static func material() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new()
		sh.code = DRIP_SHADER
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_mat.set_shader_parameter("water_col", _v(Color("#2aaab0")))
		_mat.set_shader_parameter("deep_col", _v(Color("#11586a")))
		_mat.set_shader_parameter("glint_col", _v(Color("#eaffff")))
	return _mat


# (a colour as seen, sent as a plain vector: Godot leaves a Vector3 alone, the shader turns it linear once)
static func _v(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


static func _quad() -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	return q


# A drip node on the skeleton. `pts`: [[Vector3 model-space rest point, {bone name: weight}], ...] (or, for a point on a
# rigid piece that moves on its own, a jaw, [point in that node's mesh space, the MeshInstance3D]); `seed_k` its own RNG
# seed, `every` the gap between one node's drops (s, min..max).
static func attach(sk: Skeleton3D, node_name: String, pts: Array, seed_k := 1, every := GAP) -> Node3D:
	var old := sk.get_node_or_null(node_name)
	if old != null:
		return old
	var d = load("res://scripts/tall/drip_fx.gd").new()
	d.name = node_name
	d._rng.seed = 7919 + seed_k
	d.gap = every
	d._wait = START + d._rng.randf_range(0.0, 0.8)
	for p in pts:
		var bl := []
		var wl := []
		if p[1] is Node3D:
			d.points.append([[p[1], p[0]]])
			d.weights.append([1.0])
			continue
		for bn in (p[1] as Dictionary):
			var bi := sk.find_bone(str(bn))
			if bi < 0:
				continue
			bl.append([bi, sk.get_bone_global_rest(bi).affine_inverse() * (p[0] as Vector3)])
			wl.append(float(p[1][bn]))
		if not bl.is_empty():
			d.points.append(bl)
			d.weights.append(wl)
	sk.add_child(d)
	return d


# A tiny MultiMesh drawing the shader once, both kinds (fx_warmup.gd puts it in front of a new camera).
static func warm_node() -> Node3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _quad()
	mm.instance_count = 2
	for i in 2:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.002), Vector3.ZERO))
		mm.set_instance_custom_data(i, Color(float(i), 0.5, 1.0, 0.002))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = material()
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 4.0
	return mmi


func _ready() -> void:
	_sk = get_parent() as Skeleton3D
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = _quad()
	_mm.instance_count = MAX
	_mm.visible_instance_count = 0
	_mmi = MultiMeshInstance3D.new()
	_mmi.name = "Drops"
	_mmi.multimesh = _mm
	_mmi.material_override = material()
	_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mmi.extra_cull_margin = 0.3
	_mmi.top_level = true
	add_child(_mmi)
	_mmi.global_transform = Transform3D.IDENTITY


# Where drip point i is now (world).
func point_at(i: int) -> Vector3:
	var p := Vector3.ZERO
	var tw := 0.0
	var bl: Array = points[i]
	var wl: Array = weights[i]
	if bl[0][0] is Node3D:
		var nd: Node3D = bl[0][0]
		return nd.global_transform * (bl[0][1] as Vector3) if is_instance_valid(nd) else _sk.global_transform.origin
	for k in bl.size():
		p += (_sk.get_bone_global_pose(bl[k][0]) * (bl[k][1] as Vector3)) * float(wl[k])
		tw += float(wl[k])
	return _sk.global_transform * (p / maxf(tw, 1e-5))


func _process(delta: float) -> void:
	step(delta)


# One step (the preview tools call it themselves at their own rate).
func step(delta: float) -> void:
	if _sk == null or points.is_empty():
		return
	if not is_visible_in_tree():
		if not _drops.is_empty():
			_drops.clear()
			_mm.visible_instance_count = 0
		return
	var dt := minf(delta, 0.1)
	_mmi.global_transform = Transform3D.IDENTITY
	var scale_w := _sk.global_transform.basis.get_scale().x
	_wait -= dt
	if _wait <= 0.0:
		_wait = _rng.randf_range(gap.x, gap.y)
		if _drops.size() < MAX:
			var src := _rng.randi_range(0, points.size() - 1)
			var busy := false
			for d in _drops:
				if d["src"] == src and d["state"] == 0:
					busy = true
			if not busy:
				var at := point_at(src)
				started += 1
				_drops.append({"src": src, "state": 0, "t": 0.0, "life": _rng.randf_range(SWELL.x, SWELL.y), "pos": at,
						"vel": Vector3.ZERO, "floor": NAN, "size": SIZE * _rng.randf_range(0.8, 1.15) * clampf(scale_w / 0.45, 0.6, 2.5)})
	var keep := []
	for d in _drops:
		d["t"] += dt
		match int(d["state"]):
			0:
				var at := point_at(d["src"])
				d["vel"] = (at - (d["pos"] as Vector3)) / maxf(dt, 1e-4)
				d["pos"] = at
				if d["t"] >= d["life"]:
					d["state"] = 1
					d["t"] = 0.0
					var v: Vector3 = d["vel"]
					d["vel"] = v.limit_length(4.0) * 0.8
					d["floor"] = _ground_under(at)
			1:
				d["vel"] += Vector3.DOWN * GRAVITY * dt
				d["pos"] += (d["vel"] as Vector3) * dt
				var fy: float = d["floor"]
				if not is_nan(fy) and (d["pos"] as Vector3).y <= fy:
					d["state"] = 2
					d["t"] = 0.0
					var p: Vector3 = d["pos"]
					d["pos"] = Vector3(p.x, fy + 0.004, p.z)
				elif d["t"] > NO_GROUND:
					continue
			2:
				if d["t"] >= RING:
					continue
		keep.append(d)
	_drops = keep
	_mm.visible_instance_count = _drops.size()
	for i in _drops.size():
		var d: Dictionary = _drops[i]
		var s: float = d["size"]
		var st: int = d["state"]
		if st == 0:
			var g := clampf(d["t"] / d["life"], 0.0, 1.0)
			var w := s * lerpf(0.35, 1.0, g)
			# (hanging: its top at the point, the bulb below; the quad's middle is half a drop under the point)
			_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, (d["pos"] as Vector3) + Vector3.DOWN * w * 0.55))
			_mm.set_instance_custom_data(i, Color(0.0, g, 1.0 + 0.25 * g, w))
		elif st == 1:
			var stretch := clampf(1.0 + absf((d["vel"] as Vector3).y) * 0.35, 1.0, 2.6)
			_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, d["pos"]))
			_mm.set_instance_custom_data(i, Color(0.0, 1.0, stretch, s))
		else:
			var a: float = d["t"] / RING
			var r := s * lerpf(1.2, 4.5, sqrt(a))
			_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(r, 1.0, r)), d["pos"]))
			_mm.set_instance_custom_data(i, Color(1.0, a, 1.0, r))


# The ground's height under a point (NAN if nothing within reach).
func _ground_under(at: Vector3) -> float:
	var walker := _walker()
	var world := get_world_3d()
	if walker != null and world != null:
		var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.05, at + Vector3.DOWN * 4.0, 1)
		if walker is CollisionObject3D:
			q.exclude = [(walker as CollisionObject3D).get_rid()]
		var hit := world.direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			return (hit["position"] as Vector3).y
		return NAN
	return _sk.global_transform.origin.y


# The player (or remote player, or minion) this body belongs to: the nearest "snow_walker" up the tree; null in the
# Wardrobe, the shrine's picture and the tools.
func _walker() -> Node3D:
	var n := get_parent()
	while n != null:
		if n.is_in_group("snow_walker"):
			return n as Node3D
		n = n.get_parent()
	return null


# Colours as seen, turned linear once here. A drop: water darker at its middle, more opaque toward its rim, a sharp
# glint up and to one side, a little of his glow in it. A ring: a pale crest on a fading wet spot.
const DRIP_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
uniform vec3 water_col;
uniform vec3 deep_col;
uniform vec3 glint_col;
varying vec4 cd;
varying vec2 q;
varying vec3 rt_v;
varying vec3 up_v;
void vertex() {
	cd = INSTANCE_CUSTOM;
	q = UV * vec2(2.0, -2.0) + vec2(-1.0, 1.0);   // -1..1, y up
	if (cd.x < 0.5) {
		// a drop: stands upright (world up), turned to the camera about it; stretched downward while it falls
		vec3 c = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		vec3 rt = cross(up, vec3(0.0, 0.0, 1.0));
		rt = length(rt) > 0.05 ? normalize(rt) : vec3(1.0, 0.0, 0.0);
		up = normalize(cross(vec3(0.0, 0.0, 1.0), rt));
		float w = cd.w * 0.5;
		float h = cd.w * 0.5 * 1.35 * cd.z;
		VERTEX = c + rt * q.x * w + up * (q.y * h + (cd.z - 1.0) * cd.w * 0.3);
		NORMAL = vec3(0.0, 0.0, 1.0);
		rt_v = rt;
		up_v = up;
	} else {
		// a ring: flat on the ground (the instance's basis scales it)
		VERTEX = (MODELVIEW_MATRIX * vec4(q.x * 0.5 * 2.0, 0.0, q.y * 0.5 * 2.0, 1.0)).xyz;
		NORMAL = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		rt_v = vec3(1.0, 0.0, 0.0);
		up_v = vec3(0.0, 1.0, 0.0);
	}
}
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
void fragment() {
	if (cd.x < 0.5) {
		// the teardrop: a round bulb low down, drawn up to a point at the top
		vec2 p = q;
		float by = -0.28;
		float br = 0.62;
		float y = p.y;
		float wid = y < by ? sqrt(max(br * br - (y - by) * (y - by), 0.0)) : br * pow(clamp(1.0 - (y - by) / (1.0 - by), 0.0, 1.0), 1.4);
		float d = abs(p.x) - wid;
		float aa = fwidth(d) + 1e-4;
		float cover = 1.0 - smoothstep(-aa, aa, d);
		if (y < by - br) { cover = 0.0; }
		if (cover < 0.01) { discard; }
		float nx = clamp(p.x / max(wid, 0.05), -1.0, 1.0);
		float ny = clamp((y - by) / br, -1.0, 1.0) * (y < by ? 1.0 : 0.4);
		float nz = sqrt(max(1.0 - nx * nx - ny * ny, 0.0));
		NORMAL = normalize(rt_v * nx * 0.9 + up_v * ny * 0.9 + vec3(0.0, 0.0, 1.0) * (nz + 0.15));
		float rim = 1.0 - nz;
		vec3 c = mix(lin(water_col), lin(glint_col), 0.25 + 0.5 * rim);
		// a glint up and to the left of the bulb, a fainter one low on the right (the light through it)
		float g1 = exp(-dot(p - vec2(-0.22, by + 0.22), p - vec2(-0.22, by + 0.22)) / 0.012);
		float g2 = exp(-dot(p - vec2(0.2, by - 0.34), p - vec2(0.2, by - 0.34)) / 0.02);
		ALBEDO = c;
		ROUGHNESS = 0.04;
		SPECULAR = 0.8;
		EMISSION = lin(glint_col) * (g1 * 1.6 + g2 * 0.4) + lin(water_col) * (0.35 + 0.45 * rim);
		ALPHA = cover * clamp(0.62 + 0.38 * rim + g1, 0.0, 1.0);
	} else {
		// a ring: a thin pale crest spreading out, a wet spot in the middle that fades sooner
		float a = cd.y;
		float r = length(q);
		float ring = exp(-pow(abs((r - 0.82) / 0.07), 2.0));
		float spot = (1.0 - smoothstep(0.1, 0.55, r)) * (1.0 - smoothstep(0.0, 0.5, a));
		float fade = (1.0 - a) * (1.0 - a);
		float al = (ring * 0.75 + spot * 0.4) * fade;
		if (al < 0.01) { discard; }
		ALBEDO = mix(lin(deep_col), lin(glint_col) * 0.8, ring);
		ROUGHNESS = 0.05;
		SPECULAR = 0.7;
		EMISSION = lin(water_col) * ring * 0.15 * fade;
		ALPHA = al;
	}
}
"""
