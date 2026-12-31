# The one shrine on each map: the only place to swap skills mid-round.
# A carved two-step stone dais with a gold rim and a slowly turning ring of runes (holy gold on one
# half, demonic red on the other), two angel pillars with gold orbs and two horned demon pillars,
# gold sparkles and red embers drifting up, and a floating orb (gold on top, red underneath)
# inside two turning rings. Ted, Nov 19: "much more ornate". Only the look: its size and use are the same.
# When anyone uses it, a pillar of light shoots up and it chimes, so everyone
# on the map knows someone is standing there (and where to go pester them).
extends Node3D

const PropLib = preload("res://scripts/prop_library.gd")
const Sfx = preload("res://scripts/sfx.gd")

const RADIUS := 2.5           # how close you have to stand to use it
const SWAP_TIME := 3.0        # a swap takes this long in total
const STEP_TOP := 0.375       # m: the top of its upper step, rug and all

var _crystal: Node3D
var _pillar: MeshInstance3D
var _pillar_mat: StandardMaterial3D
var _voice: AudioStreamPlayer3D
var _glow := 0.0
var _runes: Node3D
var _rings := []               # the orb's two turning rings
var _rune_mats := []
var _motes := []               # [multimesh, index, base, speed, phase, drift]



func _ready() -> void:
	build()
	_sign.text = "SHRINE\n%s: swap skills" % preload("res://scripts/keybinds.gd").key_name("shrine")   # (this player's key: not a part of the piece, finished_pieces.gd)


var _sign: Label3D

# Everything in it. May be called before it is in the tree, on a worker (main._piece_node).
var _made := false

func build() -> void:
	if _made:
		return
	_made = true
	var dais := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.6
	cyl.height = 0.25
	shape.shape = cyl
	shape.position.y = 0.125
	dais.add_child(shape)
	# (and the smaller step on top of it, with its rug: only drawn till Dec 26, so all that stood or lay there was 12 cm down in it)
	var step := CollisionShape3D.new()
	var top := CylinderShape3D.new()
	top.radius = 1.2
	top.height = STEP_TOP
	step.shape = top
	step.position.y = STEP_TOP * 0.5
	dais.add_child(step)
	_solid_pillars(dais)
	var dmesh := CylinderMesh.new()
	dmesh.top_radius = 1.6
	dmesh.bottom_radius = 1.75
	dmesh.height = 0.25
	add_child(dais)
	# (Dec 9 night, frame cost: the shrine was 134 separate things to draw, 106 draw calls and 205 more in the
	# shadows. Its fixed parts are now one mesh with a surface per material (`_merge`), the turning rune ring one
	# mesh, the two bobbing halos one, the d20's numbers one, the motes two MultiMeshes. The same look.)
	_put(_static, dmesh, PropLib.mat(Color(0.75, 0.72, 0.68), "stone"), Vector3(0, 0.125, 0))
	_build_ornaments()

	_crystal = Node3D.new()
	_crystal.position.y = 1.6
	add_child(_crystal)
	# A big sparkly d20 (Wife's notes, Nov 21: the floating ball was dull): gold faces on top, ruby
	# underneath, glinting as it turns, numbered like a real one (opposite faces add up to 21).
	_crystal.add_child(_d20(0.34))

	_pillar = MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.9
	pm.bottom_radius = 0.9
	pm.height = 20.0
	_pillar.mesh = pm
	_pillar_mat = StandardMaterial3D.new()
	_pillar_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pillar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pillar_mat.albedo_color = Color(1.0, 0.95, 0.75, 0.0)
	_pillar.material_override = _pillar_mat
	_pillar.position.y = 10.0
	_pillar.visible = false
	add_child(_pillar)

	# A label over it so people can find it and know what it's for.
	var sign := Label3D.new()
	_sign = sign
	sign.text = "SHRINE"   # (and which key: _ready)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.font_size = 48
	sign.outline_size = 10
	sign.pixel_size = 0.01
	sign.modulate = Color(1.0, 0.93, 0.7)
	sign.position.y = 2.7
	sign.render_priority = 6   # (read the same inside a walk-through cloud: cloud_bank.gd)
	sign.outline_render_priority = 5
	add_child(sign)

	_voice = AudioStreamPlayer3D.new()
	_voice.unit_size = 12.0
	_voice.max_distance = 120.0
	_voice.position.y = 1.5
	add_child(_voice)


const HOLY := Color(1.0, 0.85, 0.35)

const SIGIL_SHADER := """
shader_type spatial;
render_mode cull_disabled;
// false on Low graphics: no weave, folds, spatter or fraying (just the aged colours)
uniform bool detail = true;
// a fract-based hash: the usual sin() one loses precision far from the origin, and neighbouring noise
// cells then disagree, which shows up as hard-edged squares
float h(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
// octaves turned against each other, so thresholded noise doesn't show the square grid it's built on
const mat2 ROT = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { v += a * n2(p); p = ROT * p * 2.07 + 3.1; a *= 0.5; } return v; }
float fbm3(vec2 p) { p = mat2(vec2(0.6, -0.8), vec2(0.8, 0.6)) * p; float v = 0.0; float a = 0.5; for (int i = 0; i < 3; i++) { v += a * n2(p); p = ROT * p * 2.13 + 1.7; a *= 0.5; } return v / 0.875; }
// distance from p to the segment a-b
float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a; vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}
// a blocky rune: a 4x4 grid of strokes picked by the rune's number
float rune(vec2 p, float id) {
	if (abs(p.x) > 0.5 || abs(p.y) > 0.5) return 0.0;
	vec2 g = floor((p + 0.5) * 4.0);
	vec2 f = fract((p + 0.5) * 4.0);
	float on = step(0.45, h(g + id * 17.3));
	float bar = h(g * 3.1 + id) > 0.5 ? step(abs(f.y - 0.5), 0.22) : step(abs(f.x - 0.5), 0.22);
	return on * bar;
}
// plain-woven cloth: the height of the threads (1 on top of a thread, 0 in the gaps between them)
float weave(vec2 p, float F) {
	vec2 q = p * F;
	vec2 c = floor(q);
	vec2 f = fract(q);
	float over = mod(c.x + c.y, 2.0);
	float wx = sin(3.14159 * f.x);
	float wy = sin(3.14159 * f.y);
	return over > 0.5 ? wx * (0.55 + 0.45 * wy) : wy * (0.55 + 0.45 * wx);
}
// slow folds and creases in the cloth
float folds(vec2 p) {
	float a = sin(dot(p, vec2(0.83, 0.56)) * 11.0 + n2(p * 1.6) * 4.0) * smoothstep(0.35, 0.75, n2(p * 1.3 + 9.0));
	float b = sin(dot(p, vec2(-0.4, 0.92)) * 17.0 + n2(p * 2.1 + 4.0) * 5.0) * smoothstep(0.45, 0.8, n2(p * 1.7 + 2.0));
	return a + b * 0.5;
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.24;           // metres from the middle
	float r = length(p);
	float ang = atan(p.y, p.x);
	// the ragged, charred edge of the cloth, with loose threads hanging off it
	float edge = 1.07 + (fbm(vec2(ang * 3.0, 1.0)) - 0.5) * 0.08 + (n2(vec2(ang * 40.0, 2.0)) - 0.5) * 0.02;
	float fibre = 0.0;
	if (r > edge) {
		if (!detail) discard;
		float fa = ang / 6.28318 * 420.0;
		float wig = sin(r * 70.0 + floor(fa) * 1.7) * 0.12;
		float ln = step(0.45, h(vec2(floor(fa), 5.0))) * pow(h(vec2(floor(fa), 3.0)), 2.0) * 0.04;
		if (r > edge + ln || abs(fract(fa + wig) - 0.5) > 0.22) discard;
		fibre = 1.0;
	}
	float grime = fbm(p * 3.0);
	float blotch = fbm(p * 1.4 + 7.0);
	// threadbare patches: the dye and the nap worn off, showing a coarser, looser weave (and the odd hole)
	float bare = smoothstep(0.6, 0.72, fbm3(p * 2.3 + 40.0) + smoothstep(0.9, 1.07, r) * 0.18);
	float F = mix(180.0, 80.0, step(0.5, bare));
	float wv = detail ? weave(p, F) : 0.6;
	// threads smaller than a pixel would shimmer: fade the weave out with distance
	float wfade = detail ? 1.0 - smoothstep(0.25, 0.6, fwidth(p.x * F) + fwidth(p.y * F)) : 0.0;
	if (detail && bare > 0.9 && wv < 0.06 && n2(p * 7.0 + 5.0) > 0.7) discard;
	vec3 crimson = mix(vec3(0.11, 0.008, 0.018), vec3(0.22, 0.014, 0.032), smoothstep(0.3, 0.75, blotch));
	crimson = mix(crimson, vec3(0.08, 0.035, 0.04), smoothstep(0.58, 0.72, fbm(p * 2.2 + 3.0)) * 0.8);   // dark scorch patches
	vec3 char_col = mix(vec3(0.03, 0.025, 0.03), vec3(0.2, 0.025, 0.04), smoothstep(0.55, 0.8, fbm(p * 2.6 + 11.0)));
	vec3 col = r > 0.86 ? char_col : crimson;
	// the star filled a richer crimson, the panels round it darker
	float R1 = 0.7;
	float R2 = 0.2674;   // (the inner corners of a pentagram drawn on R1: R1 * cos(72) / cos(36))
	float a0 = ang - 1.5708;
	float k = 6.28318 / 5.0;
	float m = mod(a0 + k * 0.5, k) - k * 0.5;
	vec2 q = r * vec2(cos(m), abs(sin(m)));
	vec2 t0 = vec2(R1, 0.0);
	vec2 c0 = R2 * vec2(cos(k * 0.5), sin(k * 0.5));
	vec2 e = c0 - t0;
	float star = step((q.x - t0.x) * e.y - (q.y - t0.y) * e.x, 0.0);
	col = mix(col, mix(vec3(0.2, 0.011, 0.03), vec3(0.3, 0.018, 0.045), blotch), star * 0.9);
	float pent_r = R1 * cos(k * 0.5) / cos(m);
	float panel = (1.0 - star) * step(r, pent_r);
	col = mix(col, col * 0.55, panel);
	// gold: one distance to the nearest gold line (rings, studs, star, pentagon, spokes), so grime can
	// gather along the edges of the gold leaf
	float saw = (n2(vec2(ang * 120.0, r * 60.0)) - 0.5) * 0.006;      // the slightly chewed edges
	float gd = abs(r - 0.97) - 0.03;
	gd = min(gd, abs(r - 0.81) - 0.045);
	for (int i = 0; i < 9; i++) {
		float a = 6.28318 * (float(i) + 0.5) / 9.0;
		gd = min(gd, length(p - vec2(cos(a), sin(a)) * 0.885) - 0.027);
	}
	float line_d = 9.0;
	for (int i = 0; i < 5; i++) {
		float at = 1.5708 + 6.28318 * float(i) / 5.0;
		// a pentagram (Ted, Nov 26): each point joined to the point two along, the lines crossing
		float a2 = at + 6.28318 * 2.0 / 5.0;
		vec2 tip = vec2(cos(at), sin(at)) * R1;
		vec2 far_tip = vec2(cos(a2), sin(a2)) * R1;
		line_d = min(line_d, seg(p, tip, far_tip));
		line_d = min(line_d, seg(p, tip, vec2(cos(at), sin(at)) * 0.8));
	}
	gd = min(gd, line_d - 0.03) + saw;
	float gold = 1.0 - smoothstep(0.0, 0.008, gd);
	for (int i = 0; i < 5; i++) {
		float a = 1.5708 + 6.28318 * (float(i) + 0.5) / 5.0;
		vec2 c = vec2(cos(a), sin(a)) * 0.47;
		vec2 lp = mat2(vec2(cos(a - 1.5708), sin(a - 1.5708)), vec2(-sin(a - 1.5708), cos(a - 1.5708))) * (p - c);
		gold = max(gold, rune(lp / 0.17, float(i) + 1.0));
	}
	// old gold leaf: flaked off in little chips where it is most worn, tarnished brown-green in patches,
	// and gone entirely on the threadbare bits
	float wear = fbm3(p * 3.0 + 21.0);
	vec2 fc = floor(p * 55.0 + vec2(n2(p * 30.0), n2(p * 30.0 + 7.0)) * 1.5);
	float flaked = step(1.75 - wear * 1.6, h(fc));
	float gold_left = gold * (1.0 - flaked * 0.9) * (1.0 - bare * 0.85);
	float tarnish = smoothstep(0.3, 0.8, grime);
	vec3 gold_col = mix(vec3(0.55, 0.35, 0.07), vec3(0.27, 0.17, 0.06), tarnish);
	gold_col = mix(gold_col, vec3(0.27, 0.26, 0.13), smoothstep(0.6, 0.8, fbm3(p * 5.0 + 33.0)) * 0.6);
	// where a chip came off, a darker rim of old size (glue) and dirt
	col = mix(col, col * 0.6 + vec3(0.04, 0.025, 0.01), gold * flaked);
	col = mix(col, gold_col, gold_left);
	// grime packed in along the edges of the gold
	float recess = 1.0 - smoothstep(0.0, 0.018, abs(gd));
	col *= 1.0 - recess * 0.45 * (0.6 + 0.4 * grime);
	// threadbare: faded to the dull backing
	vec3 backing = vec3(0.24, 0.16, 0.12) * (0.75 + 0.5 * grime);
	col = mix(col, mix(backing, col, 0.35), bare * 0.85);
	// sun-faded, a touch greyed overall
	float lum = dot(col, vec3(0.3, 0.55, 0.15));
	col = mix(col, vec3(lum) * vec3(1.1, 0.95, 0.85), 0.12 * (1.0 - gold_left));
	// old blood: a couple of faded brown stains with darker dried rims, and a light spatter
	vec2 c1 = vec2(0.32, -0.28);
	vec2 c2 = vec2(-0.45, 0.4);
	vec2 c3 = vec2(-0.75, -0.55);
	float S = fbm3(p * 3.1 + 5.0) - 0.62 + 0.5 * exp(-dot(p - c1, p - c1) * 9.0) + 0.42 * exp(-dot(p - c2, p - c2) * 14.0)
			+ 0.3 * exp(-dot(p - c3, p - c3) * 30.0);
	float stain = smoothstep(0.0, 0.03, S);
	float rim = stain * (1.0 - smoothstep(0.015, 0.06, S));
	float spat = 0.0;
	if (detail) {
		for (int s = 0; s < 2; s++) {
			float sc = s == 0 ? 22.0 : 45.0;
			vec2 g = floor(p * sc);
			vec2 f = fract(p * sc) - 0.5;
			float hh = h(g + float(s) * 31.0);
			float near = exp(-length(p - c1) * 2.2) + 0.7 * exp(-length(p - c2) * 3.0);
			vec2 o = (vec2(h(g + 1.3), h(g + 7.7)) - 0.5) * 0.5;
			float rad = 0.12 + 0.25 * h(g + 4.1);
			spat = max(spat, step(1.0 - near * 0.35, hh) * (1.0 - smoothstep(rad * 0.75, rad, length(f - o))));
		}
	}
	float blood = max(stain * 0.55 + rim * 0.45, spat * 0.75);
	col = mix(col, col * vec3(0.42, 0.3, 0.24) + vec3(0.045, 0.02, 0.01), blood);
	// soot and grime ground into the weave: darkest at the charred rim and down between the threads
	float soot = smoothstep(0.4, 0.85, fbm3(p * 4.0 + 50.0)) * 0.5 + smoothstep(0.8, 1.07, r) * 0.4;
	col *= 1.0 - soot * 0.55;
	col *= mix(1.0, mix(0.7, 1.05, wv) * (1.0 + 0.12 * (h(floor(p * F * vec2(1.0, 0.1))) - 0.5)), wfade);
	// the weave and the folds, as bumps
	float fold = 0.0;
	vec3 nm = vec3(0.0, 0.0, 1.0);
	if (detail) {
		float ep = 0.2 / F;
		float wx = weave(p + vec2(ep, 0.0), F) - wv;
		float wy = weave(p + vec2(0.0, ep), F) - wv;
		float fe = 0.01;
		fold = folds(p);
		float fx = folds(p + vec2(fe, 0.0)) - fold;
		float fy = folds(p + vec2(0.0, fe)) - fold;
		vec2 grad = vec2(wx, wy) / ep * (0.3 / F) * (1.0 - fibre) * wfade + vec2(fx, fy) / fe * 0.012;
		nm = normalize(vec3(-grad.x, grad.y, 1.0));
	}
	// dust settled in the low parts of the folds and over everything a little
	float dust = smoothstep(0.4, 0.9, fbm3(p * 5.0 + 70.0)) * 0.14 + max(-fold, 0.0) * 0.08;
	col = mix(col, vec3(0.3, 0.25, 0.2), clamp(dust, 0.0, 1.0) * (1.0 - gold_left * 0.5));
	col = mix(col, vec3(0.07, 0.05, 0.045) * (0.6 + 0.6 * grime), fibre * 0.85);
	ALBEDO = col;
	NORMAL_MAP = nm * 0.5 + 0.5;
	METALLIC = gold_left * 0.4 * (1.0 - tarnish * 0.5);
	ROUGHNESS = clamp(mix(0.95, 0.42 + tarnish * 0.25, gold_left) + dust * 0.2, 0.0, 1.0);
	SPECULAR = mix(0.12, 0.55, gold_left);
}
"""

const D20_SHADER := """
shader_type spatial;
varying float face;
void vertex() { face = UV.x; }
void fragment() {
	vec3 c = COLOR.rgb;
	// each face glints now and then (a slow twinkle, different per face) on top of the real reflections
	float tw = pow(max(sin(TIME * 2.3 + face * 7.13) * 0.5 + 0.5, 0.0), 12.0);
	ALBEDO = c;
	METALLIC = 0.55;
	ROUGHNESS = 0.2;
	EMISSION = c * (0.08 + tw * 2.5);
}
"""


# An icosahedron with flat faces (gold above, ruby below) and the numbers 1-20 on them.
func _d20(r: float) -> Node3D:
	var n := Node3D.new()
	var t := (1.0 + sqrt(5.0)) / 2.0
	var v: Array[Vector3] = []
	for a in [-1.0, 1.0]:
		for b in [-1.0, 1.0]:
			v.append(Vector3(0, a, b * t))
			v.append(Vector3(a, b * t, 0))
			v.append(Vector3(b * t, 0, a))
	# stand it on a point, one corner straight up (Ted, Nov 24: a tidier pattern)
	var turn := Quaternion(Vector3(0, 1, t).normalized(), Vector3.UP)
	for i in v.size():
		v[i] = turn * v[i]
	var faces := []
	for i in v.size():
		for j in range(i + 1, v.size()):
			for k in range(j + 1, v.size()):
				if absf(v[i].distance_to(v[j]) - 2.0) < 0.01 and absf(v[j].distance_to(v[k]) - 2.0) < 0.01 \
						and absf(v[i].distance_to(v[k]) - 2.0) < 0.01:
					faces.append([v[i], v[j], v[k]])
	# number them so opposite faces add up to 21
	var nums := {}
	var next := 1
	for fi in faces.size():
		if nums.has(fi):
			continue
		var c: Vector3 = (faces[fi][0] + faces[fi][1] + faces[fi][2]) / 3.0
		for fj in faces.size():
			var cj: Vector3 = (faces[fj][0] + faces[fj][1] + faces[fj][2]) / 3.0
			if (cj + c).length() < 0.01:
				nums[fi] = next
				nums[fj] = 21 - next
		next += 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sc := r / sqrt(1.0 + t * t)
	var gold_c := Color(0.8, 0.52, 0.08)
	var ruby_c := Color(0.5, 0.01, 0.03)
	# the numbers: flat text meshes in two colours, merged (they were 20 Label3Ds: 20 draws, all see-through)
	var nums_parts := []
	var ink := {}
	for upper_face: bool in [true, false]:
		var im := StandardMaterial3D.new()
		im.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		im.albedo_color = Color(0.3, 0.1, 0.02) if upper_face else Color(1.0, 0.9, 0.6)
		ink[upper_face] = im
	for fi in faces.size():
		var f: Array = faces[fi]
		var c: Vector3 = (f[0] + f[1] + f[2]) / 3.0
		var nrm := c.normalized()
		var a: Vector3 = f[0]
		var b: Vector3 = f[1]
		var d: Vector3 = f[2]
		if (b - a).cross(d - a).dot(nrm) > 0.0:   # (Godot wants clockwise from the outside)
			var tmp := b
			b = d
			d = tmp
		# a gold crown of five faces on top, a zigzag band of alternating ruby and gold round the
		# middle, and a ruby cap underneath
		var ny := c.normalized().y
		var upper := ny > 0.5 or (ny < 0.0 and ny > -0.5)
		var col := gold_c if upper else ruby_c
		for q in [a, b, d]:
			st.set_normal(nrm)
			st.set_color(col)
			st.set_uv(Vector2(float(fi), 0.0))
			st.add_vertex(q * sc)
		# its number, flat on the face (as the Label3D it was: 64 px font at 0.0022 m a pixel, unlit)
		var tm := TextMesh.new()
		tm.text = str(nums.get(fi, fi + 1))
		tm.font_size = 64
		tm.pixel_size = 0.0022
		tm.depth = 0.0
		tm.curve_step = 2.0   # (coarser curves than the default: these are a few centimetres tall)
		var face_xf := Transform3D(Basis.looking_at(-nrm, Vector3.UP if absf(nrm.y) < 0.95 else Vector3.FORWARD), c * sc * 1.03)
		_put(nums_parts, tm, ink[upper], face_xf)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	var sh: Shader = load("res://scripts/shader_ahead.gd").of(D20_SHADER)
	mat.shader = sh
	mi.material_override = mat
	n.add_child(mi)
	var nmi := MeshInstance3D.new()
	nmi.name = "Numbers"
	nmi.mesh = _merge(nums_parts)
	nmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(nmi)
	return n


# Parts gathered to be drawn as one mesh: [[mesh, material, transform], ...].
var _static := []        # the dais, steps, band and pillars (casting shadows)
var _static_flat := []   # the horns' necks (no shadow, as before)
var _halo_parts := []    # the two halos (bob together)
var _halo_node: MeshInstance3D


static func _put(into: Array, mesh: Mesh, mat: Material, at, scale := Vector3.ONE) -> void:
	var xf: Transform3D = at if at is Transform3D else Transform3D(Basis.from_scale(scale), at)
	into.append([mesh, mat, xf])


# One ArrayMesh, a surface per material (in the order first met), every part moved by its transform. Positions,
# normals (by the inverse transpose, for the squashed tori), UVs and colours; no tangents (no material here
# needs them: the stone and metal ones are triplanar).
static func _merge(parts: Array) -> ArrayMesh:
	var order := []
	var by := {}
	for p: Array in parts:
		var id: int = (p[1] as Material).get_instance_id()
		if not by.has(id):
			by[id] = []
			order.append(id)
		by[id].append(p)
	var out := ArrayMesh.new()
	for id: int in order:
		var list: Array = by[id]
		var vs := PackedVector3Array()
		var ns := PackedVector3Array()
		var us := PackedVector2Array()
		var cs := PackedColorArray()
		var ix := PackedInt32Array()
		var with_col := false
		for p: Array in list:
			var m: Mesh = p[0]
			for s in m.get_surface_count():
				if m.surface_get_arrays(s)[Mesh.ARRAY_COLOR] != null:
					with_col = true
		for p: Array in list:
			var m: Mesh = p[0]
			var xf: Transform3D = p[2]
			var nb := xf.basis.inverse().transposed()
			var flip := xf.basis.determinant() < 0.0
			for s in m.get_surface_count():
				var a := m.surface_get_arrays(s)
				var pv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var pn = a[Mesh.ARRAY_NORMAL]
				var pu = a[Mesh.ARRAY_TEX_UV]
				var pc = a[Mesh.ARRAY_COLOR]
				var base := vs.size()
				for i in pv.size():
					vs.append(xf * pv[i])
					ns.append((nb * (pn[i] as Vector3)).normalized() if pn != null and (pn as PackedVector3Array).size() > i else Vector3.UP)
					us.append(pu[i] if pu != null and (pu as PackedVector2Array).size() > i else Vector2.ZERO)
					if with_col:
						cs.append(pc[i] if pc != null and (pc as PackedColorArray).size() > i else Color.WHITE)
				var pi = a[Mesh.ARRAY_INDEX]
				if pi == null or (pi as PackedInt32Array).is_empty():
					pi = PackedInt32Array(range(pv.size()))
				var pix: PackedInt32Array = pi
				for t in range(0, pix.size() - 2, 3):
					ix.append(base + pix[t])
					ix.append(base + (pix[t + 2] if flip else pix[t + 1]))
					ix.append(base + (pix[t + 1] if flip else pix[t + 2]))
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_NORMAL] = ns
		arr[Mesh.ARRAY_TEX_UV] = us
		if with_col:
			arr[Mesh.ARRAY_COLOR] = cs
		arr[Mesh.ARRAY_INDEX] = ix
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(out.get_surface_count() - 1, (list[0] as Array)[1])
	return out

const HELL := Color(0.95, 0.15, 0.08)


func _glow_mat(c: Color, energy := 1.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


func _mesh(mesh: Mesh, mat: Material, pos: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	(parent if parent else self).add_child(mi)
	return mi


func _cyl(top: float, bottom: float, h: float, sides := 24) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = sides
	return c


# Where the foot of each of its four pillars stands, on the lower step: 0 and 2 the angels', 1 and 3 the demons'.
static func pillar_at(k: int) -> Vector3:
	var a := TAU * k / 4.0 + PI / 4.0
	return Vector3(cos(a), 0, sin(a)) * 1.45 + Vector3(0, 0.25, 0)


# The pillars, solid as they are drawn (Ted, Dec 27: they could be walked through): foot, shaft and cap, then the angels' halo (a disc
# where it bobs) or the demons' knot and horns. Worked out from the numbers they are drawn by, never from the mesh: that is coarser
# on Low, and every player's have to be the host's. Each shape is named after its pillar (Pillar0 to Pillar3).
func _solid_pillars(body: StaticBody3D) -> void:
	for k in 4:
		for s: Array in [[0.15, 0.0, 0.11, 0.12], [0.1, 0.12, 0.08, 1.22], [0.1, 1.22, 0.13, 1.32]]:   # [radius, height] below and above
			_hull(body, k, _ring(s[0], s[1]) + _ring(s[2], s[3]))
		if k % 2 == 0:
			_hull(body, k, _ring(0.135, 1.5) + _ring(0.135, 1.61))
			continue
		var knot := PackedVector3Array()
		for deg: float in [-60.0, -20.0, 20.0, 60.0, 85.0]:
			knot += _ring(0.15 * cos(deg_to_rad(deg)), 1.36 + 0.1 * sin(deg_to_rad(deg)))
		_hull(body, k, knot)
		for side: float in [-1.0, 1.0]:
			for span: Vector2 in [Vector2(0.0, 0.3), Vector2(0.3, 0.6), Vector2(0.6, 0.85), Vector2(0.85, 1.0)]:   # (it bends: a piece at a time)
				var pts := PackedVector3Array()
				for i in 3:
					var u := lerpf(span.x, span.y, i / 2.0)
					var way := (_horn_path(minf(u + 0.01, 1.0)) - _horn_path(maxf(u - 0.01, 0.0))).normalized()
					var x := way.cross(Vector3.BACK).normalized()
					var y := way.cross(x)
					for j in 8:
						var p := _horn_path(u) + (x * cos(TAU * j / 8.0) + y * sin(TAU * j / 8.0)) * maxf(0.096 * pow(1.0 - u, 0.9) + 0.006, 0.02)   # (the tip a little blunter than drawn)
						pts.append(Vector3(p.x * side, p.y, p.z))
				_hull(body, k, pts)


static func _ring(r: float, y: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 12:
		out.append(Vector3(cos(TAU * i / 12.0) * r, y, sin(TAU * i / 12.0) * r))
	return out


func _hull(body: StaticBody3D, k: int, pts: PackedVector3Array) -> void:
	var s := ConvexPolygonShape3D.new()
	s.points = pts
	var cs := CollisionShape3D.new()
	cs.name = "Pillar%d_%d" % [k, body.get_child_count()]
	cs.shape = s
	cs.position = pillar_at(k)
	body.add_child(cs)


func _build_ornaments() -> void:
	var stone := PropLib.mat(Color(0.82, 0.8, 0.76), "stone")
	var dark := PropLib.mat(Color(0.22, 0.18, 0.2), "stone")
	var gold := PropLib.mat(Color(0.95, 0.75, 0.3), "metal")
	# A smaller second step on top, and a gold band around the edge
	_put(_static, _cyl(1.15, 1.25, 0.12), stone, Vector3(0, 0.31, 0))
	var band := TorusMesh.new()
	band.rings = 32   # (Godot's default 64 x 32 is ~4000 triangles; Nov 26 audit)
	band.ring_segments = 12
	band.inner_radius = 1.62
	band.outer_radius = 1.72
	_put(_static, band, gold, Vector3(0, 0.24, 0), Vector3(1, 0.5, 1))
	# The sigil rug under the d20 (Ted, Nov 25, from a picture he liked): a charred, ragged-edged cloth,
	# two worn gold rings studded with gold dots, a crimson field, a gold pentagram with the star filled
	# in, and a gold rune in each of the five panels between its points. All drawn by a shader.
	# Ted, Nov 25 later: aged to match the grimy models: a woven texture with folds, threadbare patches,
	# frayed threads at the edge, soot, dust, faded old blood stains, and flaking tarnished gold.
	var rug := MeshInstance3D.new()
	var rq := PlaneMesh.new()
	rq.size = Vector2(2.24, 2.24)
	rug.mesh = rq
	var rug_mat := ShaderMaterial.new()
	var rug_sh: Shader = load("res://scripts/shader_ahead.gd").of(SIGIL_SHADER)
	rug_mat.shader = rug_sh
	rug_mat.set_shader_parameter("detail", preload("res://scripts/graphics.gd").quality > 0)
	rug.material_override = rug_mat
	rug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rug.position.y = 0.373
	add_child(rug)
	# The rune ring: glowing glyphs laid in the top, gold on the heavenly half, red on the hellish half
	_runes = Node3D.new()
	_runes.position.y = 0.255
	add_child(_runes)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1777   # the same runes on every screen
	var count := 14
	var rune_parts := []
	var hell := _glow_mat(HELL, 1.3)   # (one for all seven: they pulse together)
	_rune_mats.append(hell)
	for i in count:
		var a := TAU * (i + 0.5) / count
		var holy := i < count / 2
		var mat := _gold_mat() if holy else hell
		var glyph := Transform3D(Basis(Vector3.UP, -a + PI / 2), Vector3(cos(a), 0, sin(a)) * 1.38)
		# Each rune: a stem and two or three strokes, a different shape every time
		_put(rune_parts, _box(Vector3(0.035, 0.01, 0.26)), mat, glyph)
		for k in rng.randi_range(2, 3):
			var stroke_box := _box(Vector3(0.03, 0.01, rng.randf_range(0.1, 0.18)))
			var stroke_at := Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.1, 0.1))
			var stroke_turn := rng.randf_range(-1.2, 1.2)
			_put(rune_parts, stroke_box, mat, glyph * Transform3D(Basis(Vector3.UP, stroke_turn), stroke_at))
		if holy and i % 2 == 0:   # some holy runes get a little ring
			var ring := TorusMesh.new()
			ring.rings = 32   # (Godot's default 64 x 32 is ~4000 triangles; Nov 26 audit)
			ring.ring_segments = 12
			ring.inner_radius = 0.06
			ring.outer_radius = 0.085
			_put(rune_parts, ring, mat, glyph * Transform3D(Basis.from_scale(Vector3(1, 0.2, 1)), Vector3(0, 0, -0.17)))
	var rune_mi := MeshInstance3D.new()
	rune_mi.name = "Runes"
	rune_mi.mesh = _merge(rune_parts)
	_runes.add_child(rune_mi)
	# Four pillars at the corners of the dais, angels and demons facing each other across it (Ted, Nov 20):
	# ivory angel pillars with a floating halo, dark demon pillars topped with horns and a trident.
	var ivory := PropLib.mat(Color(1.0, 0.96, 0.86), "marble")
	ivory.roughness = 0.25
	for k in 4:
		var holy := k % 2 == 0   # opposite corners match
		var pil := pillar_at(k)
		_put(_static, _cyl(0.11, 0.15, 0.12, 12 if holy else 8), gold if holy else dark, pil + Vector3(0, 0.06, 0))
		_put(_static, _cyl(0.08, 0.1, 1.1, 12 if holy else 8), ivory if holy else dark, pil + Vector3(0, 0.67, 0))
		_put(_static, _cyl(0.13, 0.1, 0.1, 12 if holy else 8), gold if holy else dark, pil + Vector3(0, 1.27, 0))
		if holy:
			var halo := TorusMesh.new()
			halo.rings = 32   # (Godot's default 64 x 32 is ~4000 triangles; Nov 26 audit)
			halo.ring_segments = 12
			halo.inner_radius = 0.1
			halo.outer_radius = 0.135
			_put(_halo_parts, halo, _gold_mat(), Transform3D(Basis(Vector3.RIGHT, 0.25), pil + Vector3(0, 1.55, 0)))
		else:
			# big curved horns sweeping out and up from the top (Wife's notes, Nov 21: instead of a trident).
			# Ted, Nov 25: "more wicked, cruel twisting": gnarled, spiralling horns with ridged rings,
			# a twisting keel, little barbs, and a hooked tip glowing ember-hot (see _horn_mesh)
			for side in [-1.0, 1.0]:
				_put(_static, _horn_mesh(side), _horn_mat(), pil)
			# The horns grow out of one gnarled knot of horn sitting on the pillar's top, so pillar, knot and
			# horns read as one piece (playtest, Nov 26: the horns didn't look continuous with the pillar;
			# they used to stick out of the side of an iron collar).
			var knot := SphereMesh.new()
			knot.radius = 0.15
			knot.height = 0.2
			knot.radial_segments = 16
			knot.rings = 8
			_put(_static, knot, _horn_mat(), pil + Vector3(0, 1.36, 0))
			_put(_static_flat, _cyl(0.135, 0.1, 0.08, 16), _horn_mat(), pil + Vector3(0, 1.3, 0))
	var whole := MeshInstance3D.new()
	whole.name = "Stone"
	whole.mesh = _merge(_static)
	add_child(whole)
	var necks := MeshInstance3D.new()
	necks.name = "Necks"
	necks.mesh = _merge(_static_flat)
	necks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(necks)
	_halo_node = MeshInstance3D.new()
	_halo_node.name = "Halos"
	_halo_node.mesh = _merge(_halo_parts)
	add_child(_halo_node)
	# Gold sparkles rising on the holy side, red embers on the hellish side
	_add_motes(HOLY, Vector3(0, 0.4, -0.7), 0.3)
	_add_motes(HELL, Vector3(0, 0.4, 0.7), -0.3)
	# A soft light, so it glows on whatever's around it
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.8, 0.6)
	light.light_energy = 0.8
	light.omni_range = 5.0
	light.position.y = 1.6
	add_child(light)


# Polished metallic gold, like the base's band, with a faint glow (Wife's notes, Nov 21).
var _gold: StandardMaterial3D


func _gold_mat() -> StandardMaterial3D:
	if _gold == null:
		_gold = StandardMaterial3D.new()
		_gold.albedo_color = Color(1.0, 0.78, 0.3)
		_gold.metallic = 1.0
		_gold.roughness = 0.22
		_gold.emission_enabled = true
		_gold.emission = Color(1.0, 0.75, 0.3)
		_gold.emission_energy_multiplier = 0.25
	return _gold


# Half a thin disc (the rug is two halves of different cloth).
func _half_disc(r: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 24
	for i in segs:
		var a0 := PI * i / segs
		var a1 := PI * (i + 1) / segs
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(0, h, 0))
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(cos(a1) * r, h, -sin(a1) * r))
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(cos(a0) * r, h, -sin(a0) * r))
	return st.commit()


# The demon horns' surface: dark keratin with ridged growth rings (lighter, worn crests and grimy grooves),
# fine growth lines, cracks, and an ember heat creeping up to a red-hot tip (cracks and grooves glow first).
const HORN_SHADER := """
shader_type spatial;
varying vec3 lp;
void vertex() { lp = VERTEX; }
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void fragment() {
	float u = UV.y;
	float ring = 0.5 + 0.5 * cos(6.28318 * u * 12.0);   // the same rings as the mesh's ridges
	float ridge = pow(ring, 6.0);
	float groove = smoothstep(0.3, 0.0, ring);
	float g = n3(lp * 18.0);
	float g2 = n3(lp * 60.0);
	float fine = 0.5 + 0.5 * sin(u * 160.0 + g * 5.0);   // fine growth lines between the rings
	vec3 col = mix(vec3(0.025, 0.018, 0.02), vec3(0.07, 0.042, 0.038), g);
	col = mix(col, vec3(0.17, 0.12, 0.095), ridge * 0.6 * (1.0 - smoothstep(0.7, 0.9, u)));
	col *= (1.0 - groove * 0.55) * (0.82 + 0.18 * fine) * (0.72 + 0.28 * g2);
	// splits running along the horn
	float crack = 1.0 - smoothstep(0.0, 0.04, abs(n3(lp * vec3(9.0, 30.0, 9.0) + vec3(0.0, u * 6.0, 0.0)) - 0.5));
	crack *= smoothstep(0.45, 0.6, n3(lp * 6.0 + 3.0));
	col *= 1.0 - crack * 0.75;
	// heat toward the tip
	float heat = smoothstep(0.6, 1.0, u);
	float flick = 0.85 + 0.15 * sin(TIME * 3.0 + u * 12.0) * sin(TIME * 1.7 + 2.0);
	col = mix(col, vec3(0.22, 0.025, 0.012), heat * 0.8);
	vec3 ember = mix(vec3(0.9, 0.08, 0.02), vec3(1.0, 0.28, 0.06), pow(heat, 4.0));
	float glow = pow(heat, 3.0) * 1.9 + crack * smoothstep(0.3, 0.8, u) * 1.6 + groove * heat * 1.0;
	ALBEDO = col;
	EMISSION = ember * glow * flick;
	ROUGHNESS = mix(0.85, 0.5, ridge);
	SPECULAR = 0.3;
}
"""

static var _horn_cache := {}


func _horn_mat() -> ShaderMaterial:
	if not _horn_cache.has("mat"):
		var m := ShaderMaterial.new()
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(HORN_SHADER)
		m.shader = sh
		_horn_cache["mat"] = m
	return _horn_cache["mat"]


# The horn's centre line (for the right-hand horn; the left one is its mirror image): out sideways and
# up like before, the line itself corkscrewing a little, and the last fifth hooking in and forward.
func _horn_path(u: float) -> Vector3:
	var p := Vector3(0.04 + 0.33 * sin(u * PI * 0.8), 1.37 + 0.36 * u * u, 0.1 * sin(u * PI) * u)
	var th := u * PI * 3.5
	var a := 0.02 * (1.0 - 0.4 * u)
	p += Vector3(0.0, a * sin(th), a * (cos(th) - 1.0))
	var t := clampf((u - 0.78) / 0.22, 0.0, 1.0)
	p += Vector3(-0.07 * t * t, -0.015 * t * t, 0.07 * t * t)
	return p


# A twisted, ridged horn swept along _horn_path: rings of bumps along its length, a cross-section that is
# flattened and keeled and turns as it goes (so it reads as twisting), little swept-back barbs, and a
# sharp hooked tip. Built once per side and quality and shared.
func _horn_mesh(side: float) -> ArrayMesh:
	var q: int = preload("res://scripts/graphics.gd").quality
	var key := "%d_%d" % [int(side), q]
	if _horn_cache.has(key):
		return _horn_cache[key]
	var segs := 18 if q == 0 else 40
	var sides := 8 if q == 0 else 12
	var pts: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	var idx: Array[int] = []
	# parallel-transported frames along the path
	var tan_prev := (_horn_path(0.01) - _horn_path(0.0)).normalized()
	var nrm := (Vector3.UP - tan_prev * Vector3.UP.dot(tan_prev)).normalized()
	var centres := []
	for i in segs + 1:
		var u := float(i) / segs
		var c := _horn_path(u)
		var tg := (_horn_path(minf(u + 0.01, 1.0)) - _horn_path(maxf(u - 0.01, 0.0))).normalized()
		nrm = (nrm - tg * nrm.dot(tg)).normalized()
		var bin := tg.cross(nrm)
		var rad := 0.088 * pow(1.0 - u, 0.9) + 0.004
		var rings := 1.0 + 0.16 * pow(0.5 + 0.5 * cos(TAU * u * 12.0), 8.0) * (1.0 - smoothstep(0.8, 0.95, u))
		var tw := u * PI * 2.5
		centres.append([c, tg, nrm, bin, rad * rings, tw])
		for j in sides:
			var ph := TAU * j / sides
			var shape := 1.0 - 0.1 * cos(2.0 * (ph - tw)) + 0.2 * pow(maxf(cos(ph - tw), 0.0), 6.0)
			shape *= 1.0 + 0.05 * sin(ph * 3.0 + u * 23.0)   # a gnarled, uneven surface
			pts.append(c + (nrm * cos(ph) + bin * sin(ph)) * rad * rings * shape)
			uvs.append(Vector2(float(j) / sides, u))
	var row := sides
	for i in segs:
		for j in sides:
			var a := i * row + j
			var b := i * row + (j + 1) % sides
			idx.append_array([a, a + row, b, b, a + row, b + row])
	# the sharp tip
	var last: Array = centres[segs]
	var tip := pts.size()
	pts.append(last[0] + last[1] * 0.03)
	uvs.append(Vector2(0.5, 1.0))
	for j in sides:
		idx.append_array([segs * row + j, tip, segs * row + (j + 1) % sides])
	# barbs on the keel, swept back toward the base, the last one near the tip a cruel hook
	for bu: float in [0.3, 0.47, 0.63, 0.84]:
		var i := int(round(bu * segs))
		var f: Array = centres[i]
		var dir: Vector3 = f[2] * cos(f[5]) + f[3] * sin(f[5])
		if bu > 0.8:
			dir = -dir
		var base: Vector3 = f[0] + dir * f[4] * 0.85
		var axis: Vector3 = (dir - f[1] * 0.7).normalized()
		var length := 0.075 * (1.0 - bu * 0.45)
		var br := 0.026 * (1.0 - bu * 0.55)
		var side_a := axis.cross(f[1]).normalized()
		var side_b := axis.cross(side_a)
		var b0 := pts.size()
		for j in 6:
			var ph := TAU * j / 6.0
			pts.append(base + (side_a * cos(ph) + side_b * sin(ph)) * br - axis * 0.01)
			uvs.append(Vector2(0.0, bu))
		pts.append(base + axis * length)
		uvs.append(Vector2(0.0, minf(bu + 0.35, 1.0)))
		for j in 6:
			idx.append_array([b0 + j, b0 + 6, b0 + (j + 1) % 6])
	# the left horn is the mirror image (flip x, and the winding with it)
	if side < 0.0:
		for i in pts.size():
			pts[i].x = -pts[i].x
		for t in range(0, idx.size(), 3):
			var tmp := idx[t + 1]
			idx[t + 1] = idx[t + 2]
			idx[t + 2] = tmp
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size():
		st.set_uv(uvs[i])
		st.add_vertex(pts[i])
	for i in idx:
		st.add_index(i)
	st.generate_normals()
	var mesh := st.commit()
	_horn_cache[key] = mesh
	return mesh


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


# Motes drifting up, animated by hand: Godot's particle systems draw from the game's shared random
# numbers, which would shift the seeded layouts the tests rely on.
func _add_motes(color: Color, at: Vector3, drift: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242 if drift > 0.0 else 666
	var mesh := SphereMesh.new()
	mesh.radius = 0.03
	mesh.height = 0.06
	mesh.radial_segments = 6
	mesh.rings = 3
	mesh.material = _glow_mat(color, 3.0)
	# (one MultiMesh for the 14: they were 14 nodes)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = 14
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(at + Vector3(-1.6, -0.2, -1.0), Vector3(3.2, 2.6, 2.0))   # (where they can get to)
	add_child(mmi)
	for i in 14:
		var base := at + Vector3(rng.randf_range(-1.2, 1.2), 0.0, rng.randf_range(-0.6, 0.6))
		_motes.append([mm, i, base, rng.randf_range(0.3, 0.7), rng.randf(), drift])
	var rest := []
	rest.resize(14)
	rest.fill(Transform3D(Basis.from_scale(Vector3.ONE * 0.001), at))
	load("res://scripts/multi_fill.gd").fill(mm, rest)   # (till they first move: `_move_motes`)


func _move_motes() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for m in _motes:
		var k := fmod(t * m[3] / 1.8 + m[4], 1.0)   # 0 -> 1 as it rises, then starts over
		var at: Vector3 = m[2] + Vector3(m[5] * k + sin(t * 2.0 + m[4] * 9.0) * 0.05, k * 1.8, 0.0)
		(m[0] as MultiMesh).set_instance_transform(m[1], Transform3D(Basis.from_scale(Vector3.ONE * maxf(sin(k * PI), 0.001)), at))


# Someone started swapping here: light it up for everyone to see and hear.
func flare() -> void:
	_glow = SWAP_TIME + 0.5
	Sfx.put(_voice, Sfx.file("shrine_chime"))
	_voice.play()


func _process(delta: float) -> void:
	_crystal.rotation.y += delta * (4.0 if _glow > 0.0 else 0.6)
	_halo_node.position.y = sin(Time.get_ticks_msec() / 500.0) * 0.04   # (both halos bob together, as before)
	for i in _rings.size():
		_rings[i].rotation.x += delta * (1.1 if i == 0 else -0.8) * (3.0 if _glow > 0.0 else 1.0)
	_runes.rotation.y -= delta * (1.5 if _glow > 0.0 else 0.15)
	var pulse := 1.1 + 0.4 * sin(Time.get_ticks_msec() / 400.0) + (2.0 if _glow > 0.0 else 0.0)
	for m in _rune_mats:
		m.emission_energy_multiplier = pulse
	_move_motes()
	_crystal.position.y = 1.6 + sin(Time.get_ticks_msec() / 600.0) * 0.1
	_glow = maxf(_glow - delta, 0.0)
	_pillar.visible = _glow > 0.0
	_pillar_mat.albedo_color.a = minf(_glow, 1.0) * 0.35
