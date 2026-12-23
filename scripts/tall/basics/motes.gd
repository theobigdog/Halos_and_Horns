# Little particles coming off a head (basics, RL #5: "a few heads with team-fitting particles coming off them"):
#   "light"   soft gold-white motes and a few tiny feathers of light, drifting up off his hair and from beside his
#             shoulders, fading out (the angels')
#   "ember"   embers flying up off his hair, cooling from yellow to a dull red, and thin dark curls of smoke (the demons')
#   "dust"    fine golden dust hanging round long hair, drifting off it sideways and slowly down (a quad carries a pinch of
#             grains), a few brighter ones in it
#   "tips"    small tongues of fire standing on the ends of her hair (points: woman_head.gd's ends()) and embers off them
# ONE MultiMesh of camera-facing quads (under 60) hung on the head bone, every one placed and moved in the shader from
# TIME and its own numbers (INSTANCE_CUSTOM), as set_auras.gd does: no particle systems, nothing a frame, and nothing the
# piece cache can't save. (One small script on it, motes_phase.gd, gives each body its own moment to start from, once.) Each quad's own transform is its root on the hair (so it follows the head),
# from there it rises straight up in the world whatever way the head is tilted. They never cover the face: one that would
# come between the camera and it fades (the vertex shader knows where the face is: COLOR.rgb, from the quad's root). Small
# ones never shrink below ~5 px, they dim instead. (They go with a running body: leaving them behind needs the body's
# past places every frame, which is set_auras.gd's job, for full sets.)
#
#   attach(sk, kind, points, look)   points: where they rise from (model space at rest: the head's own roots(), so they
#                                    leave the hair itself). look: {"n": [how many of each part], "a": colour, "b": colour}
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const Phase = preload("res://scripts/tall/basics/motes_phase.gd")

const FACE := Vector3(0.0, 2.07, 0.15)       # the face's middle (model space)
# kind -> the parts it is made of (the shader's numbers), how many of each, their colours (as seen)
const KINDS := {
	"light": {"parts": [0, 1], "n": [32, 7], "a": "#fff3cf", "b": "#ffc648"},
	"ember": {"parts": [2, 3], "n": [38, 9], "a": "#ffb03a", "b": "#ff4a12"},
	"dust": {"parts": [4, 5], "n": [40, 19], "a": "#fff0b8", "b": "#ffb52e"},
	"tips": {"parts": [6, 2], "n": [30, 26], "a": "#ffc04a", "b": "#ff4a12"},
}

static var _shader: Shader


static func attach(sk: Skeleton3D, kind: String, points: PackedVector3Array, look := {}) -> void:
	var spec: Dictionary = (KINDS[kind] as Dictionary).duplicate()
	for k in look:
		spec[k] = look[k]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7341
	var to_bone := K.space("head")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	mm.mesh = quad
	var n: Array = spec["n"]
	mm.instance_count = int(n[0]) + int(n[1])
	var i := 0
	for part in n.size():
		for j in int(n[part]):
			var p: Vector3 = points[int(float(j) / n[part] * points.size() + 3 * part) % points.size()]
			mm.set_instance_transform(i, Transform3D(to_bone.basis, to_bone * p))
			mm.set_instance_custom_data(i, Color((j * 0.618034 + 0.13 * part) - floorf(j * 0.618034 + 0.13 * part), rng.randf(), rng.randf(), int(spec["parts"][part]) / 8.0))
			var f := FACE - p
			mm.set_instance_color(i, Color(f.x, f.y, f.z, 1.0))
			i += 1
	var mat := ShaderMaterial.new()
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	mat.shader = _shader
	mat.render_priority = 1
	mat.set_shader_parameter("col_a", Color(spec["a"]))
	mat.set_shader_parameter("col_b", Color(spec["b"]))
	var mmi: MultiMeshInstance3D = Phase.new()
	mmi.name = "Motes"
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mmi.custom_aabb = to_bone * AABB(Vector3(-0.6, 1.6, -0.6), Vector3(1.2, 1.4, 1.2))
	var att := BoneAttachment3D.new()
	att.bone_name = "head"
	att.name = "MotesMount"
	sk.add_child(att)
	att.add_child(mmi)


# Points beside and behind his shoulders (model space): where some of the angels' motes and feathers rise from.
static func shoulders(n: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n:
		var s := 1.0 if i % 2 == 0 else -1.0
		var k := fposmod(i * 0.618034, 1.0)
		out.append(Vector3(s * lerpf(0.2, 0.31, k), lerpf(1.86, 1.95, fposmod(i * 0.414, 1.0)), lerpf(-0.13, 0.05, fposmod(i * 0.732, 1.0))))
	return out


const SHADER := """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform vec4 col_a : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform vec4 col_b : source_color = vec4(1.0, 0.75, 0.3, 1.0);
varying vec2 uvv;          // -1..1 across the sprite, y up
varying vec4 md;           // x its age 0..1, y a random number for this life, z its own, w how much shows
varying flat vec3 egg_c;   // (dust only) her head: its middle, up and forward in view space, its size
varying flat vec3 egg_u;
varying flat vec3 egg_f;
varying flat float egg_s;
varying flat int part;     // 0 a mote, 1 a feather, 2 an ember, 3 a curl of smoke, 4 a pinch of dust, 5 a bright grain, 6 a tongue of fire
uniform float phase = 0.0; // (each body's own: motes_phase.gd)

uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float hf(float cy, float s) { return float(ih(uint(int(cy) + 7919) ^ ih(uint(int(s * 65536.0)) + 2654435769u)) & 16777215u) / 16777215.0; }
float h2(vec2 p) { ivec2 c = ivec2(floor(p)); return float(ih(uint(c.x) ^ ih(uint(c.y) + 374761393u)) & 16777215u) / 16777215.0; }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	part = int(c.w * 8.0 + 0.5);
	float sc = length(MODEL_MATRIX[1].xyz);
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 fc = (MODEL_MATRIX * vec4(COLOR.rgb, 1.0)).xyz;
	vec3 fwd = normalize(MODEL_MATRIX[2].xyz);
	vec3 out_ = o - (fc - fwd * 0.15 * sc);
	out_.y = 0.0;
	out_ = length(out_) > 1e-4 ? normalize(out_) : vec3(1.0, 0.0, 0.0);
	vec3 across = cross(vec3(0.0, 1.0, 0.0), out_);
	float P = part == 0 ? mix(3.4, 5.4, c.y) : part == 1 ? mix(5.5, 8.0, c.y) : part == 2 ? mix(1.5, 2.8, c.y) : part == 3 ? mix(3.6, 5.2, c.y)
			: part == 4 ? mix(7.0, 11.0, c.y) : part == 5 ? mix(5.5, 9.0, c.y) : mix(0.75, 1.35, c.y);
	float tm = TIME + phase;
	float t = tm / P + c.x;
	float cy = floor(t);
	float age = fract(t);
	float rnd = hf(cy, c.z);
	float r2 = hf(cy, c.z + 0.31);
	float r3 = hf(cy, c.z + 0.62);
	vec3 w = vec3(0.0);        // from its root, in his own units
	float sz = 0.02;
	vec2 asp = vec2(1.0);
	float rot = 0.0;
	float fade = 1.0;
	if (part == 0) {
		float sw = age * 5.0 + rnd * 6.28;
		w = vec3(0.0, 1.0, 0.0) * (0.01 + (0.13 + 0.2 * r2) * age) + out_ * (0.012 + 0.07 * r3 * age) + (across * sin(sw) + out_ * cos(sw)) * 0.018 * age;
		sz = mix(0.015, 0.031, r3 * r3);
		fade = smoothstep(0.0, 0.18, age) * (1.0 - smoothstep(0.55, 1.0, age)) * (0.8 + 0.2 * sin(tm * 2.4 + rnd * 30.0));
	} else if (part == 1) {
		float sw = age * 9.0 + rnd * 6.28;
		w = vec3(0.0, 1.0, 0.0) * (0.02 + (0.16 + 0.14 * r2) * age + 0.008 * cos(sw * 2.0)) + out_ * (0.03 + 0.07 * age) + across * 0.035 * sin(sw);
		sz = mix(0.014, 0.021, r3);
		rot = (rnd - 0.5) * 2.2 + 0.7 * cos(sw);
		asp = vec2(0.62, 1.0);
		fade = smoothstep(0.0, 0.2, age) * (1.0 - smoothstep(0.6, 1.0, age));
	} else if (part == 2) {
		float sw = age * 7.0 + rnd * 6.28;
		w = vec3(0.0, 1.0, 0.0) * (0.004 + (0.12 + 0.3 * r2) * pow(age, 0.85)) + out_ * (0.004 + 0.05 * r3 * age) + (across * sin(sw) + out_ * cos(sw * 0.7)) * 0.026 * age;
		sz = mix(0.0055, 0.0125, r3 * r3) * (1.0 - 0.45 * age);
		rot = 0.7 * sin(sw);
		asp = vec2(0.75, 1.25);
		fade = smoothstep(0.0, 0.08, age) * (1.0 - smoothstep(0.62, 1.0, age));
	} else if (part == 4 || part == 5) {
		// dust: lifts off the hair, hangs, then sinks slowly outward, turning in the air
		float sw = age * mix(3.0, 6.0, r2) + rnd * 6.28;
		w = vec3(0.0, 1.0, 0.0) * (0.05 * sin(age * 3.1416) * r2 - 0.11 * age * age * (0.4 + r3)) + out_ * (0.006 + (0.02 + 0.09 * r3) * age)
				+ (across * sin(sw) + out_ * cos(sw)) * 0.024 * age;
		fade = smoothstep(0.0, 0.18, age) * (1.0 - smoothstep(0.6, 1.0, age));
		if (part == 4) {
			sz = mix(0.05, 0.085, r2) * (0.7 + 0.6 * age);
			rot = sw * 0.5;
		} else {
			sz = mix(0.006, 0.0115, r2 * r2);
			fade *= 0.62 + 0.38 * sin(tm * mix(1.6, 3.8, r3) + rnd * 40.0);
		}
	} else if (part == 6) {
		// a tongue of fire: stands on the end of a lock, leans a little out, stretches as it burns (its foot on its root: none of it
		// hangs below the hair)
		sz = mix(0.0105, 0.023, r2 * r2) * mix(0.75, 1.15, age);
		w = vec3(0.0, 1.0, 0.0) * (sz * 5.0 * 0.46 + 0.012 * age) + out_ * (0.002 + 0.008 * age);
		rot = 0.16 * sin(tm * 5.0 + rnd * 20.0);
		asp = vec2(0.56, 1.0);
		fade = smoothstep(0.0, 0.2, age) * (1.0 - smoothstep(0.55, 1.0, age));
	} else {
		sz = mix(0.17, 0.26, r2);
		w = vec3(0.0, 1.0, 0.0) * (sz * 0.44 + 0.05 * age) + out_ * 0.02 * age;
		asp = vec2(0.42, 1.0);
		fade = smoothstep(0.0, 0.25, age) * (1.0 - smoothstep(0.55, 1.0, age));
	}
	vec3 pv = (VIEW_MATRIX * vec4(o + w * sc, 1.0)).xyz;
	vec3 fv = (VIEW_MATRIX * vec4(fc, 1.0)).xyz;
	// never over the face: one between the camera and it fades out (only while the face is toward the camera)
	vec2 off = (pv.xy / max(-pv.z, 0.01) - fv.xy / max(-fv.z, 0.01)) * -fv.z / sc;
	float facing = smoothstep(-0.1, 0.25, dot(fwd, normalize(CAMERA_POSITION_WORLD - fc)));
	float infront = smoothstep(-0.3, -0.22, (pv.z - fv.z) / sc);
	float rad = length(off / vec2(1.0, 1.3)) - sz * asp.x * 0.4;
	if (part == 4 || part == 5) {
		// (dust hangs all round her, a quad of it wider than her head: each grain is held off her face in fragment() instead)
		mat3 mv = mat3(VIEW_MATRIX);
		egg_c = fv - mv * (fwd * 0.13 + normalize(MODEL_MATRIX[1].xyz) * 0.005) * sc;
		egg_u = mv * normalize(MODEL_MATRIX[1].xyz);
		egg_f = mv * fwd;
		egg_s = sc;
	} else {
		fade *= mix(1.0, smoothstep(0.112, 0.145, rad), facing * infront);
	}
	// (Every sprite is drawn five times `sz`. That was first an accident: Vulkan's PROJECTION_MATRIX[1][1] is negative, so the
	// test below took every one for under a pixel and grew it as far as it may; the looks were chosen that way, so the size and
	// the dimming it gave are kept here as they were.)
	fade *= part == 2 ? 0.88 : 0.6;
	sz *= 5.0;
	// never under a few px: dimmer instead
	float px = sz * sc * abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * 0.5 / max(-pv.z, 0.01);
	float want = part == 1 ? 8.0 : part == 2 ? 7.5 : part == 4 ? 16.0 : 6.0;
	float grow = max(want / max(px, 0.01), 1.0);
	fade *= mix(1.0, 1.0 / grow, 0.4) * (1.0 - smoothstep(26.0, 36.0, -pv.z));
	sz *= min(grow, 5.0);
	// (fire stands in front of the lock it burns on, not half inside it)
	if (part == 6) { pv += normalize(-pv) * 0.035 * sc; }
	uvv = VERTEX.xy * 2.0;
	vec2 a = VERTEX.xy * asp * sz * sc;
	float cr = cos(rot);
	float sr = sin(rot);
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz * vec3(1.0, 1.0, 0.0) + vec3(0.0, 1e-4, 0.0));
	vec3 rt = vec3(up.y, -up.x, 0.0);
	pv += rt * (a.x * cr - a.y * sr) + up * (a.x * sr + a.y * cr);
	if (fade < 0.004) { pv = vec3(0.0, 0.0, 10.0); }
	VERTEX = pv;
	NORMAL = vec3(0.0, 0.0, 1.0);
	md = vec4(age, rnd, r2, fade);
}

void fragment() {
	vec3 col = vec3(0.0);
	float a = 0.0;
	float r = length(uvv);
	if (part == 0) {
		// a mote: a small bright heart in a soft gold glow, some with a faint four-pointed glint
		float heart = smoothstep(0.3, 0.12, r);
		float halo = pow(max(1.0 - r, 0.0), 2.8);
		float ray = md.y > 0.72 ? pow(max(1.0 - r, 0.0), 1.6) * 0.8 * max(smoothstep(0.09, 0.0, abs(uvv.x)), smoothstep(0.09, 0.0, abs(uvv.y))) : 0.0;
		col = col_a.rgb * 1.7 * heart + col_b.rgb * 0.95 * halo + col_a.rgb * ray * 0.9;
		a = clamp(heart * 0.9 + halo * 0.55 + ray * 0.4, 0.0, 1.0);
	} else if (part == 1) {
		// a feather of light: a curved vane with a fine shaft, notched barbs, softer and downy at its foot
		vec2 p = uvv;
		p.x += 0.22 * p.y * p.y - 0.1;
		float y = (p.y + 0.86) / 1.72;
		float w = 0.62 * pow(clamp(sin(3.14159 * pow(clamp(y, 0.0, 1.0), 0.72)), 0.0, 1.0), 0.75);
		float barb = 0.5 + 0.5 * sin((p.y - abs(p.x) * 1.1) * 26.0);
		float notch = smoothstep(0.7, 0.8, vn(vec2((p.y - abs(p.x) * 0.9) * 3.2 + md.y * 20.0, sign(p.x) * 3.0))) * 0.25;
		float vane = smoothstep(0.0, 0.16, w * (1.0 - notch * smoothstep(0.2, 0.5, abs(p.x) / max(w, 0.05))) - abs(p.x));
		float shaft = smoothstep(0.05, 0.015, abs(p.x)) * smoothstep(-0.98, -0.9, p.y) * smoothstep(0.8, 0.5, p.y);
		float glow = pow(max(1.0 - r, 0.0), 2.0) * 0.4;
		float body = vane * (0.88 + 0.12 * barb);
		col = mix(col_a.rgb, col_b.rgb, 0.3 * (1.0 - y)) * 1.25 * body + col_a.rgb * shaft * 0.5 + col_b.rgb * glow * 0.8;
		a = clamp(body * 0.8 + shaft * 0.2 + glow * 0.35, 0.0, 1.0);
	} else if (part == 2) {
		// an ember: yellow-white as it leaves, orange, then a dull red
		float heart = smoothstep(0.5, 0.05, r);
		float halo = pow(max(1.0 - r, 0.0), 1.9);
		float fl = 0.8 + 0.2 * sin((TIME + phase) * 7.0 + md.y * 50.0);
		vec3 hot = mix(vec3(3.6, 2.5, 1.0), col_a.rgb * 3.2, smoothstep(0.0, 0.35, md.x));
		hot = mix(hot, col_b.rgb * 2.5, smoothstep(0.35, 0.75, md.x));
		hot = mix(hot, col_b.rgb * vec3(0.45, 0.25, 0.2), smoothstep(0.75, 1.0, md.x));
		col = (hot * heart + mix(col_a.rgb, col_b.rgb, 0.7) * halo * 0.9 * (1.0 - md.x)) * fl;
		a = clamp(heart * 0.95 + halo * 0.25, 0.0, 1.0);
	} else if (part == 4) {
		// a pinch of dust: eight fine grains, each glinting in its own time, never under a pixel
		float fw = max(fwidth(uvv.x) + fwidth(uvv.y), 1e-4);
		for (int k = 0; k < 8; k++) {
			float s = md.y + float(k) * 0.137;
			vec2 at = (vec2(hf(float(k) * 3.0, s), hf(float(k) * 5.0 + 1.0, s)) - 0.5) * 1.6;
			float big = mix(0.016, 0.038, hf(float(k) * 7.0 + 2.0, s));
			float gr = max(big, fw * 0.6);
			float on = 0.35 + 0.65 * pow(0.5 + 0.5 * sin((TIME + phase) * mix(1.2, 3.4, fract(s * 7.0)) + s * 90.0), 2.0);
			float d = length(uvv - at) / gr;
			float g = exp(-d * d * 1.3) * on * min(big / gr * 1.5, 1.0);
			col += mix(col_b.rgb, col_a.rgb, exp(-d * d * 3.0)) * 1.8 * g + col_b.rgb * 0.13 * exp(-d * 0.8) * on;
			a += g * 0.75;
		}
		float edge = 1.0 - smoothstep(0.8, 1.0, r);
		col *= edge;
		a = clamp(a * edge, 0.0, 1.0);
	} else if (part == 5) {
		// a bright grain: a pin of light in a small golden glow
		float heart = smoothstep(0.3, 0.08, r);
		float halo = pow(max(1.0 - r, 0.0), 2.6);
		col = col_a.rgb * 2.2 * heart + col_b.rgb * 1.3 * halo;
		a = clamp(heart * 0.85 + halo * 0.35, 0.0, 1.0);
	} else if (part == 6) {
		// a tongue of fire: round at its foot, licking up to a soft point, its edge moving; yellow inside, orange, red at the tip
		float y = (uvv.y + 1.0) * 0.5;
		float tt = (TIME + phase) * 2.6 + md.y * 30.0;
		float x = uvv.x + (vn(vec2(y * 2.4 - tt, md.y * 50.0)) - 0.5) * 0.75 * y + 0.14 * sin(y * 4.0 - tt * 1.7) * y;
		float w = 0.62 * pow(clamp(y / 0.3, 0.0, 1.0), 0.6) * pow(clamp(1.0 - y, 0.0, 1.0), 0.85) * mix(1.0, 1.12, smoothstep(0.1, 0.5, y));
		float d = abs(x) / max(w, 0.02);
		float body = (1.0 - smoothstep(0.35, 1.05, d)) * smoothstep(0.0, 0.16, y) * (1.0 - smoothstep(0.72, 1.0, y));
		float core = (1.0 - smoothstep(0.0, 0.62, d)) * (1.0 - smoothstep(0.3, 0.72, y)) * smoothstep(0.02, 0.2, y);
		vec3 fire = mix(col_b.rgb * 1.25, col_a.rgb * 1.5, clamp(core * 1.3 + 0.25 * (1.0 - y), 0.0, 1.0));
		fire = mix(fire, vec3(2.1, 1.6, 0.75), core * core * 0.75);
		float glow = pow(max(1.0 - length(vec2(uvv.x, uvv.y * 0.8 + 0.25)), 0.0), 2.0) * 0.3;
		col = fire * body + col_b.rgb * glow;
		col *= 0.85;
		a = clamp(body * 0.55 + glow * 0.12, 0.0, 1.0);
	} else {
		// a thin curl of smoke: a line that winds more the higher it gets, spreading and thinning
		float y = (uvv.y + 1.0) * 0.5;
		float tt = (TIME + phase) * 0.5 + md.y * 20.0;
		float bend = (sin(y * 6.5 - tt * 2.6 + md.y * 9.0) * 0.34 + (vn(vec2(y * 3.2 - tt * 1.5, md.y * 40.0)) - 0.5) * 0.7) * smoothstep(0.0, 0.75, y);
		float d = uvv.x - bend;
		float w = mix(0.05, 0.17, y);
		float wisp = exp(-(d / w) * (d / w));
		float d2 = uvv.x - bend * 0.35 - 0.2 * sin(y * 9.0 - tt * 3.0) * y;
		wisp = max(wisp, 0.65 * exp(-(d2 / (w * 0.55)) * (d2 / (w * 0.55))));
		wisp *= 0.55 + 0.75 * vn(vec2(uvv.x * 3.0 + md.y * 9.0, y * 6.0 - tt * 2.4));
		wisp *= smoothstep(0.0, 0.1, y) * (1.0 - smoothstep(0.45, 1.0, y)) * smoothstep(1.0, 0.75, abs(uvv.x));
		a = clamp(wisp * 0.95, 0.0, 0.8);
		col = mix(vec3(0.01, 0.007, 0.009), vec3(0.03, 0.024, 0.027), y) * a;
	}
	float show = md.w;
	if (part == 4 || part == 5) {
		// never a grain between the camera and her face, from anywhere: the sight line through it is followed on, and if it meets the
		// front half of her head (an egg a little bigger than her face) the grain isn't drawn. In the egg's own space: c the camera,
		// p the grain, h where the line first meets the egg or passes closest.
		mat3 to = transpose(mat3(cross(egg_u, egg_f), egg_u, egg_f));
		vec3 egg = vec3(0.112, 0.152, 0.158) * egg_s;
		vec3 c = to * -egg_c / egg;
		vec3 p = to * (VERTEX - egg_c) / egg;
		vec3 ray = normalize(p - c);
		float along = -dot(c, ray);
		float miss = sqrt(max(dot(c, c) - along * along, 0.0));
		vec3 h = c + ray * (along - sqrt(max(1.0 - miss * miss, 0.0)));
		show *= 1.0 - smoothstep(1.2, 1.04, miss) * smoothstep(-0.25, -0.02, h.z) * step(length(p - c), along + 0.6);
	}
	ALBEDO = col * show;
	ALPHA = clamp(a * show, 0.0, 1.0);
}
"""
