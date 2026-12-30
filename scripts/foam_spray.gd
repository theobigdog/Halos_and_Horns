# The fire extinguisher's foam (fire_extinguisher.gd; Ted's wife, Dec 15: "When e is pressed some flame retardant foam
# should shoot out of the nozzle"). One MultiMesh of camera-facing quads, moved and drawn entirely by one shader (no
# particles, no instance uniforms): each quad is a lumpy white foam blob, lit like a little ball.
#
# How it follows the horn: the node sits still in the world (top_level). Every blob has a time it leaves the horn
# (INSTANCE_CUSTOM.r); when that time comes, this script writes the horn mouth's transform at that moment into the
# blob's instance transform (a few a frame), and never touches it again. From there the shader flies it: out along
# the mouth's +z in a cone, slowed by the air, falling, landing on `floor_y` (found once with two rays when the spray
# starts), splatting into a heap and popping away over a few seconds. So the stream bends after a horn that moves
# (the sweep, a demon walking off) and what has landed stays where it landed.
#
# Every blob's random numbers come from one fixed seed, and the press count comes from the host like any E action,
# so every screen sprays the same. Looks only: nothing here touches gameplay (it doesn't put out Hellfire). A wall
# close in front shortens the throw (`reach`), so the foam doesn't fly through it. Nothing bright: white foam lit by
# the scene, nothing flashing.
extends MultiMeshInstance3D

const FE = preload("res://scripts/fire_extinguisher.gd")

const COUNT := [170, 300, 440]                        # blobs per spray by graphics quality (low, medium, high; first guesses)
const SPRAY_TIME := FE.SPRAY_TO - FE.SPRAY_FROM       # s of foam
const LAST := SPRAY_TIME + 6.0                        # s after it starts by which every blob has gone
const SEED := 151216

static var _shader: Shader

var mouth: Node3D
var t := 0.0                # s since the foam started (negative while waiting for it)
var stop_at := SPRAY_TIME   # blobs due after this never leave (a new press took over)
var _next := 0
var _times := PackedFloat32Array()
var _mat: ShaderMaterial
var _started := false


const SHADER := """
shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, depth_draw_opaque;

uniform float now = -10.0;     // s since the spray began
uniform float floor_y = 0.0;   // world height the foam lands on
uniform float k = 1.0;         // the extinguisher's scale
uniform float reach = 1.0;     // how hard it throws (less with a wall close ahead)

const float DRAG = 1.7;
const float G = 6.5;

varying vec2 q;
varying float vfade;
varying float vseed;
varying float vfresh;
varying vec2 vax;

uint ih(uint x) {
	x ^= x >> 16u; x *= 0x7feb352du; x ^= x >> 15u; x *= 0x846ca68bu; x ^= x >> 16u;
	return x;
}
float h1(ivec2 p, uint s) {
	return float(ih(uint(p.x) * 1597u ^ ih(uint(p.y) * 3571u + s)) & 65535u) / 65535.0;
}
float vn2(vec2 p, uint s) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i, s), h1(i + ivec2(1, 0), s), f.x), mix(h1(i + ivec2(0, 1), s), h1(i + ivec2(1, 1), s), f.x), f.y);
}
float eout(float x) { x = clamp(x, 0.0, 1.0); return 1.0 - (1.0 - x) * (1.0 - x); }

// where a blob is t seconds after leaving o at velocity v (air drag, falling)
vec3 fly(vec3 o, vec3 v, float t) {
	float e = (1.0 - exp(-DRAG * t)) / DRAG;
	return o + v * e - vec3(0.0, G / DRAG * (t - e), 0.0);
}

void vertex() {
	q = VERTEX.xy * 2.0;
	float te = INSTANCE_CUSTOM.r;
	float s1 = INSTANCE_CUSTOM.g;
	float s2 = INSTANCE_CUSTOM.b;
	float s3 = INSTANCE_CUSTOM.a;
	float age = now - te;
	vseed = s1 * 53.0 + s3 * 17.0;
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 fwd = normalize(MODEL_MATRIX[2].xyz);
	vec3 sd = normalize(MODEL_MATRIX[0].xyz);
	vec3 upv = normalize(cross(fwd, sd));
	bool fine = s3 < 0.14;   // a few small fast flecks round the edge of the cone
	float ang = s1 * 6.2831853;
	float spread = fine ? 0.16 + 0.14 * s2 : 0.04 + 0.15 * s2 * s2;
	vec3 dir = normalize(fwd + (sd * cos(ang) + upv * sin(ang)) * spread);
	vec3 v = dir * (2.9 + 1.4 * fract(s3 * 5.77 + s1 * 0.3)) * (fine ? 1.15 : 1.0) * reach * sqrt(k);
	float r = k * (fine ? 0.005 + 0.005 * s2 : 0.011 + 0.024 * fract(s3 * 3.13 + s2 * 0.71));
	float grow = 0.45 + 0.75 * smoothstep(0.0, 0.3, age);   // (it swells as it leaves the horn)
	float rest = r * 1.2 * 0.22;   // (a landed heap's middle sits this far up)
	float life = 2.2 + 2.4 * fract(s2 * 7.13 + s3 * 3.1);
	vec3 c = fly(o, v, max(age, 0.0));
	float fade = 0.0;
	float toward = 0.5;
	vfresh = 1.0 - smoothstep(0.0, 0.5, age);
	if (c.y < floor_y + rest && age > 0.0) {
		// landed: find when (the drop is one-way past its top), stay there, splat out, then pop away
		float lo = 0.0;
		float hi = age;
		for (int i = 0; i < 12; i++) {
			float mid = 0.5 * (lo + hi);
			if (fly(o, v, mid).y > floor_y + rest) { lo = mid; } else { hi = mid; }
		}
		float tl = 0.5 * (lo + hi);
		float lt = age - tl;
		c = fly(o, v, tl);
		vec3 hv = vec3(v.x, 0.0, v.z) * exp(-DRAG * tl);
		c += hv * 0.06 * eout(lt / 0.35);   // (a short skid)
		c.y = floor_y + rest;
		grow = (0.45 + 0.75 * smoothstep(0.0, 0.3, tl)) * (1.0 + 0.55 * eout(lt / 0.3)) * (1.0 - 0.35 * smoothstep(life - 1.4, life, lt));
		fade = smoothstep(life - 1.5, life, lt);
		toward = 0.25;   // (sunk into the floor a little: a heap, not a ball resting on it)
	} else if (age > 2.6) {
		fade = 1.0;   // (never came down where we thought: gone)
	}
	vfade = fade;
	float size = r * grow;
	vec3 mv = (VIEW_MATRIX * vec4(c, 1.0)).xyz;
	mv.z += size * toward;
	// in flight a blob is drawn out along its motion (as the eye smears it), so the jet reads as one rope of
	// foam; a landed heap is drawn a little wider than tall
	vec2 ax = vec2(1.0, 0.0);
	float along = size;
	float across = size;
	if (toward > 0.4) {
		float ea = exp(-DRAG * max(age, 0.0));
		vec3 vel = v * ea - vec3(0.0, G / DRAG * (1.0 - ea), 0.0);
		vec2 sv = (VIEW_MATRIX * vec4(vel, 0.0)).xy;
		float sl = length(sv);
		if (sl > 0.001) {
			ax = sv / sl;
			along = size + min(sl * 0.012, size * 1.1);
		}
	} else {
		along = size * 1.25;
		across = size * 0.8;
		ax = vec2(1.0, 0.0);
	}
	vax = ax;
	vec2 ay = vec2(-ax.y, ax.x);
	vec2 off = toward > 0.4 ? ax * q.x * along + ay * q.y * across : vec2(q.x * along, q.y * across);
	VERTEX = mv + vec3(off, 0.0);
	if (age < 0.0 || fade >= 0.999) {
		VERTEX = vec3(0.0, 0.0, 1000.0);   // not out yet, or gone: behind the camera, nothing to draw
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float r = length(q);
	float n1 = vn2(q * 2.2 + vec2(vseed, vseed * 0.37), 3u);
	float n2 = vn2(q * 5.3 + vec2(vseed * 1.7, 4.0), 9u);
	float rad = 0.84 + 0.18 * (n1 - 0.5) + 0.07 * (n2 - 0.5);
	if (r > rad) {
		discard;
	}
	// popping away as it goes: holes open up from the noise, the rim first
	float pops = vn2(q * 3.7 + vec2(vseed * 2.3, 1.0), 5u) * 0.7 + n2 * 0.3;
	if (pops < vfade * (1.1 + 0.35 * r / rad)) {
		discard;
	}
	vec2 bp = q / rad;
	float nz = sqrt(max(0.0, 1.0 - dot(bp, bp)));
	vec2 sp = vax * bp.x + vec2(-vax.y, vax.x) * bp.y;   // (the quad turned along the motion: back to the screen)
	vec3 nrm = normalize(vec3(sp * 0.85, nz + 0.25));
	float n3 = vn2(q * 7.1 + vec2(2.0, vseed), 11u);
	nrm = normalize(nrm + vec3(n2 - 0.5, n3 - 0.5, 0.0) * 0.4);   // (bubbles: a fine lumpy surface)
	NORMAL = nrm;
	// colours as seen: white, a little cool in the hollows and greyer between the bubbles; fresh foam a touch wetter
	vec3 col = mix(vec3(0.8, 0.84, 0.88), vec3(0.95, 0.96, 0.96), smoothstep(0.0, 0.75, nz));
	col *= 1.0 - 0.07 * smoothstep(0.55, 0.9, n3);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.62, 0.42, vfresh);
	SPECULAR = 0.35;
}
"""


static func shader() -> Shader:
	if _shader == null:
		_shader = load("res://scripts/shader_ahead.gd").of(SHADER)
	return _shader


static func material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader()
	return m


# Start a spray: foam leaves `from` (a node at the horn's mouth, +z out of it) `delay` seconds from now.
func setup(from: Node3D, delay: float, quality := 1) -> void:
	mouth = from
	t = -maxf(delay, 0.0)
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var n: int = COUNT[clampi(quality, 0, 2)]
	var rng := RandomNumberGenerator.new()   # (its own, fixed: every screen's foam is the same)
	rng.seed = SEED
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = n
	_times.resize(n)
	for i in n:
		var te := SPRAY_TIME * (i + 0.6 * rng.randf()) / n
		_times[i] = te
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(te, rng.randf(), rng.randf(), rng.randf()))
	multimesh = mm
	_mat = material()
	material_override = _mat
	_mat.set_shader_parameter("now", -10.0)


# A newer press takes over: no more foam from this one (what's out finishes its flight and fades).
func stop() -> void:
	stop_at = minf(stop_at, maxf(t, 0.0))


func _process(delta: float) -> void:
	t += delta
	if t > LAST:
		queue_free()
		return
	if mouth == null or not is_instance_valid(mouth) or not mouth.is_inside_tree():
		stop()
	if t < 0.0:
		return
	if not _started:
		if mouth == null or not is_instance_valid(mouth) or not mouth.is_inside_tree():
			queue_free()
			return
		_start()
	_mat.set_shader_parameter("now", t)
	var xf := Transform3D.IDENTITY
	var have := mouth != null and is_instance_valid(mouth) and mouth.is_inside_tree()
	if have:
		xf = global_transform.affine_inverse() * mouth.global_transform
	while _next < _times.size() and _times[_next] <= t:
		if have and _times[_next] <= stop_at:
			multimesh.set_instance_transform(_next, xf)
		else:
			multimesh.set_instance_custom_data(_next, Color(1.0e6, 0.5, 0.5, 0.5))   # (never leaves)
		_next += 1


# Where the foam will come down: the floor about where the throw lands (or under the horn), and how far it can
# throw before a wall. Found once, as it starts.
func _start() -> void:
	_started = true
	var mx := mouth.global_transform
	var o := mx.origin
	var k := maxf(mx.basis.z.length(), 0.1)
	global_transform = Transform3D(Basis(), o)
	custom_aabb = AABB(Vector3(-3.5, -3.0, -3.5) * k, Vector3(7.0, 5.0, 7.0) * k)
	var flat := Vector3(mx.basis.z.x, 0.0, mx.basis.z.z)
	flat = flat.normalized() if flat.length() > 0.05 else Vector3.ZERO
	var space := get_world_3d().direct_space_state
	var ex := _exclude()
	var reach := 1.0
	if flat != Vector3.ZERO:
		var wall := _ray(space, o, o + flat * 2.2 * k, ex)
		if not wall.is_empty():
			reach = clampf((o.distance_to(wall["position"]) - 0.15 * k) / (2.0 * k), 0.3, 1.0)
	var floor_at := o.y - 0.25 * k
	var land := o + flat * 1.3 * k * reach
	var down := _ray(space, land, land + Vector3.DOWN * 4.0, ex)
	if down.is_empty():
		down = _ray(space, o, o + Vector3.DOWN * 4.0, ex)
	if not down.is_empty():
		floor_at = float(down["position"].y)
	floor_at = minf(floor_at, o.y - 0.02 * k)
	_mat.set_shader_parameter("floor_y", floor_at)
	_mat.set_shader_parameter("k", k)
	_mat.set_shader_parameter("reach", reach)


# The disguise's own body (and anything else it's part of) is no floor for its own foam.
func _exclude() -> Array[RID]:
	var out: Array[RID] = []
	var n: Node = get_parent()
	while n != null:
		if n is CollisionObject3D:
			out.append((n as CollisionObject3D).get_rid())
		n = n.get_parent()
	return out


static func _ray(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3, ex: Array[RID]) -> Dictionary:
	var qp := PhysicsRayQueryParameters3D.create(a, b, 1, ex)
	var hit := space.intersect_ray(qp)
	for i in 3:   # (players standing in the way aren't the floor: look past them)
		if hit.is_empty() or not hit["collider"] is CharacterBody3D:
			break
		ex.append((hit["collider"] as CollisionObject3D).get_rid())
		qp.exclude = ex
		hit = space.intersect_ray(qp)
	if not hit.is_empty() and hit["collider"] is CharacterBody3D:
		return {}
	return hit


# For fx_warmup.gd: the foam's shader on a MultiMesh, as in a game, nothing out yet (compiled and drawn, nothing shows).
static func warm_node() -> Node3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.002
	mm.mesh = quad
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	mm.set_instance_custom_data(0, Color(1.0e6, 0.5, 0.5, 0.5))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = material()
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 4.0
	return mmi
