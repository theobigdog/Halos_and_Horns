# The one lantern every Heavenly / Hellish building (and the village Tavern) hangs (Ted, Dec 18: "The lantern, like most
# others from this remodel, all of which need to be fixed"; they were flat glowing panels in a black box). A wall
# bracket or a chain, a roofed cage of thin bars, glass you see through, a candle in a dish and the shared flame
# (flame_fx.gd) on it, with a soft halo of light round the flame: the flame glows, never a panel.
#   "holy"     gilt, six-sided, clear glass, a small halo over the roof, a warm pearly flame
#   "hell"     black forged iron, a bent bar, horned roof corners, smoked and cracked glass (one pane smashed out), an ember flame
#   "village"  plain iron, four-sided, a warm candle
# Drawn into a PG.Kit (`k`), in the model's own space (places already through the caller's F()):
#   wall(k, at, n, ch, lit, tilt)   bracket and lantern: `at` where the arm leaves the wall, `n` straight out of it
#   bracket(k, at, n, ch)           the bracket alone; returns where a lantern hangs
#   chain(k, from, links)           links of iron down from a point; returns the end
#   hang(k, top, bas, ch, lit)      the lantern alone, its ring at `top` (about 0.47 m tall)
#   node(at, n, ch)                 wall() as a Node3D of its own, for a building that isn't made with PG.Kit
# Buckets: "gilt" / "iron", and its own "lk_*" (holy_houses.gd `_mat` asks material() here, and dress() for each mesh).
# No lights, scripts, particles or instance uniforms.
extends RefCounted

const PG = preload("res://scripts/playground.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")

const S := 1.15   # (drawn this much bigger than its measures below)
const METAL := {"holy": Color(0.95, 0.76, 0.36), "hell": Color(0.15, 0.12, 0.11), "village": Color(0.2, 0.19, 0.18)}
const FLAME := {"holy": "holy", "hell": "hell", "village": "candle"}
const YB := -0.335   # the cage's floor and
const YT := -0.135   # ...the eaves, below the ring

static var _mats := {}


static func wall(k, at: Vector3, n: Vector3, ch: String, lit := true, tilt := 0.0) -> void:
	var tip := bracket(k, at, n, ch)
	if ch == "hell":
		tip = chain(k, tip, 2 if lit else 4)
	var yaw := Basis(Vector3.UP, atan2(n.x, n.z))
	hang(k, tip, yaw * Basis(Vector3.BACK, tilt), ch, lit)


static func bracket(k, at: Vector3, n: Vector3, ch: String) -> Vector3:
	var ms: SurfaceTool = _metal(k, ch)
	var col: Color = METAL[ch]
	var bas := Basis(Vector3.UP, atan2(n.x, n.z))
	var up := Vector3.UP
	var reach := 0.31
	var sag := -0.045 if ch == "hell" else 0.0
	# the plate on the wall, two bolts, the arm out of it and a curled stay under the arm
	k.cbox(ms, at - up * 0.07 + n * 0.007, Vector3(0.06, 0.25, 0.018), 0.004, col, bas)
	for y: float in [0.033, -0.173]:
		_rings(k, ms, Transform3D(bas * Basis(Vector3.RIGHT, PI * 0.5), at + up * y + n * 0.014), [[0.012, 0.0], [0.0, 0.009]], 5, 0.0, col)
	var tip := at + n * reach + up * sag
	k.tube(ms, [at + n * 0.01, at + n * reach * 0.55 + up * (0.006 if sag < 0.0 else 0.0), tip], 0.011, col, 6)
	k.tube(ms, [at - up * 0.15 + n * 0.012, at - up * 0.135 + n * 0.09, at - up * 0.07 + n * 0.17, at + up * (sag * 0.45 - 0.004) + n * 0.215], 0.0075, col, 5)
	if ch == "holy":
		k.blob(ms, tip, Vector3.ONE * 0.02, col, 3, 6)
	else:   # (the end hammered to a point and turned up)
		k.tube(ms, [tip, tip + n * 0.022 + up * 0.014, tip + n * 0.026 + up * 0.04], 0.008, col, 5)
	# the eye round the arm that the lantern's ring (or the chain) goes through
	var eye := at + n * (reach - 0.035) + up * (sag * 0.85 - 0.014)
	k.torus(ms, eye, n, 0.023, 0.005, col, 8, 3)
	return eye - up * 0.016


static func chain(k, from: Vector3, links: int) -> Vector3:
	var p := from
	for i in links:
		var c := p - Vector3.UP * 0.02
		var side := Vector3.RIGHT if i % 2 == 0 else Vector3.BACK
		k.torus(_metal(k, "hell"), c, side, 0.022, 0.005, METAL["hell"], 7, 3)
		p = c - Vector3.UP * 0.017
	return p


static func hang(k, top: Vector3, bas: Basis, ch: String, lit := true) -> void:
	var xf := Transform3D(bas.orthonormalized().scaled(Vector3.ONE * S), top)
	var ms: SurfaceTool = _metal(k, ch)
	var col: Color = METAL[ch]
	var n := 6 if ch == "holy" else 4
	var a0 := 0.0 if n == 6 else PI * 0.25
	var R := 0.082 if n == 6 else 0.096   # (a corner bar, from the middle)
	k.torus(ms, xf * Vector3(0, -0.018, 0), xf.basis.x.normalized(), 0.022 * S, 0.005 * S, col, 8, 3)
	# the roof: eaves, a swept hip, a vent collar and its cap
	var E := R * 1.28
	_rings(k, ms, xf, [[0.0, YT], [E, YT], [E, YT + 0.01], [E * 0.5, YT + 0.052], [E * 0.36, YT + 0.056], [E * 0.36, YT + 0.074], [0.0, YT + 0.098]], n, a0, col)
	# the floor: a tray and a drop under it
	_rings(k, ms, xf, [[0.0, YB - 0.05], [R * 0.4, YB - 0.024], [R * 1.14, YB - 0.018], [R * 1.14, YB], [0.0, YB]], n, a0, col)
	for i in n:
		var a := a0 + TAU * i / n
		var d := Vector3(cos(a), 0, sin(a)) * R
		var lo := xf * (d + Vector3(0, YB - 0.004, 0))
		var hi := xf * (d * 0.98 + Vector3(0, YT + 0.004, 0))
		if ch == "hell" and i == 1:   # (a bar knocked in)
			k.tube(ms, [lo, xf * (d * 0.86 + Vector3(0.008, (YB + YT) * 0.5 + 0.02, 0)), hi], 0.0062 * S, col, 3, false)
		else:
			k.bar(ms, lo, hi, 0.0062 * S, col, 4, false)
		if ch == "hell":   # (the eaves' corners drawn out into little horns)
			var e := Vector3(cos(a), 0, sin(a))
			var t := Vector3(-e.z, 0, e.x)
			var o := e * E * 0.94 + Vector3(0, YT + 0.006, 0)
			var pts := [xf * (o + t * 0.011), xf * (o - t * 0.011), xf * (o - e * 0.004 + Vector3.UP * 0.017), xf * (o + e * 0.03 + Vector3.UP * (0.052 if i != 2 else 0.02))]
			var mid: Vector3 = (pts[0] + pts[1] + pts[2]) / 3.0
			for f: Array in [[0, 1, 3], [1, 2, 3], [2, 0, 3]]:
				k.grp(ms)
				k.tri(ms, pts[f[0]], pts[f[1]], pts[f[2]], col, (pts[f[0]] + pts[f[1]]) * 0.5 - mid)
	if ch == "holy":
		k.torus(ms, xf * Vector3(0, YT + 0.083, 0), xf.basis.y.normalized(), 0.052 * S, 0.0046 * S, col, 14, 3)
	elif ch == "village":   # (a glazing bar round the middle)
		for i in n:
			var b0 := a0 + TAU * i / n
			var b1 := a0 + TAU * (i + 1) / n
			k.bar(ms, xf * Vector3(cos(b0) * R, -0.222, sin(b0) * R), xf * Vector3(cos(b1) * R, -0.222, sin(b1) * R), 0.004 * S, col, 4, false)
	if not lit and ch == "hell":
		return   # (smashed: an empty cage)
	# glass, a pane to a side, just inside the bars
	var gl: SurfaceTool = k.st("lk_glass_" + ch)
	var q := R * 0.965
	for i in n:
		var b0 := a0 + TAU * i / n
		var b1 := a0 + TAU * (i + 1) / n
		var p0 := Vector3(cos(b0) * q, 0, sin(b0) * q)
		var p1 := Vector3(cos(b1) * q, 0, sin(b1) * q)
		var out := (xf.basis * (p0 + p1)).normalized()
		var y0 := Vector3(0, YB + 0.001, 0)
		var y1 := Vector3(0, YT - 0.001, 0)
		var u0 := float(i)   # (the whole number tells the shader which pane)
		k.grp(gl)
		if ch == "hell" and i == 0:   # (smashed: two shards left in the frame)
			k.tri(gl, xf * (p0 + y0), xf * (p0.lerp(p1, 0.62) + y0), xf * (p0 + y0.lerp(y1, 0.45)), Color.WHITE, out, Vector2(u0, 0), Vector2(u0 + 0.62, 0), Vector2(u0, 0.45))
			k.tri(gl, xf * (p1 + y1), xf * (p0.lerp(p1, 0.45) + y1), xf * (p1 + y0.lerp(y1, 0.6)), Color.WHITE, out, Vector2(u0 + 0.999, 1), Vector2(u0 + 0.45, 1), Vector2(u0 + 0.999, 0.6))
			continue
		k.quad(gl, xf * (p0 + y0), xf * (p1 + y0), xf * (p1 + y1), xf * (p0 + y1), Color.WHITE, out, Vector2(u0, 0), Vector2(u0 + 0.999, 0), Vector2(u0 + 0.999, 1), Vector2(u0, 1))
	# the candle and its wick
	var wax := Color(0.97, 0.94, 0.86) if ch != "hell" else Color(0.5, 0.2, 0.15)
	var ht := 0.062 if ch != "hell" else 0.05
	var prof := [[0.036, YB, wax], [0.02, YB + 0.012], [0.019, YB + ht], [0.0, YB + ht - 0.005]]
	for e: Array in prof:
		e[0] = float(e[0]) * S
		e[1] = float(e[1]) * S
	k.lathe(k.st("lk_wax_" + ch), prof, 7, top, Callable(), bas)
	var wick := xf * Vector3(0, YB + ht - 0.006, 0)
	k.bar(ms, wick, wick + Vector3.UP * 0.013, 0.0018, Color(0.06, 0.05, 0.05), 3, false)
	if not lit:
		return
	var sd := fposmod(top.x * 3.17 + top.z * 1.71 + top.y, 1.0)
	var fh := 0.1 if ch != "hell" else 0.115
	FlameFX.add(k.st("lk_flame_" + ch), wick + Vector3.UP * 0.006, fh, 0.02 if ch != "hell" else 0.024, {"seed": sd, "wild": 0.06 if ch != "hell" else 0.3, "cards": 1 if ch != "hell" else 2})
	_halo(k.st("lk_halo_" + ch), wick + Vector3.UP * fh * 0.45, 0.62)


# wall() on its own: a Node3D with a mesh a bucket (nothing to bump into).
static func node(at: Vector3, n: Vector3, ch: String) -> Node3D:
	var k = PG.Kit.new()
	wall(k, at, n, ch)
	var root := Node3D.new()
	root.name = "Lantern"
	for e: Array in k.done()["parts"]:
		var mi := MeshInstance3D.new()
		mi.name = "Lantern" + String(e[0]).to_pascal_case()
		mi.mesh = e[1]
		mi.material_override = material(e[0])
		mi.set_meta("no_collide", true)
		dress(mi, e[0])
		root.add_child(mi)
	return root


static func dress(mi: MeshInstance3D, bucket: String) -> void:
	if bucket.begins_with("lk_flame") or bucket.begins_with("lk_halo"):
		FlameFX.dress(mi)
	elif bucket.begins_with("lk_glass"):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("no_grime", true)
		mi.set_meta("no_collide", true)


static func material(bucket: String) -> Material:
	if _mats.has(bucket):
		return _mats[bucket]
	var ch := bucket.get_slice("_", 2)
	var m: Material
	if bucket.begins_with("lk_flame"):
		m = FlameFX.material(FLAME[ch])
	elif bucket.begins_with("lk_glass") or bucket.begins_with("lk_halo"):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://scripts/shader_ahead.gd").of(GLASS_SHADER if bucket.begins_with("lk_glass") else HALO_SHADER)
		sm.set_shader_parameter("light", {"holy": Color(1.0, 0.84, 0.58), "hell": Color(1.0, 0.3, 0.06), "village": Color(1.0, 0.64, 0.28)}[ch])
		if bucket.begins_with("lk_glass"):
			sm.set_shader_parameter("smoke", 1.0 if ch == "hell" else 0.0)
			sm.render_priority = -1   # (the flame is drawn over it, and the halo over both)
		else:
			sm.set_shader_parameter("power", 0.34 if ch == "hell" else 0.42)
			sm.render_priority = 1
		m = sm
	elif bucket.begins_with("lk_wax"):
		var p := StandardMaterial3D.new()   # (wax, lit through by its own flame)
		p.vertex_color_use_as_albedo = true
		p.vertex_color_is_srgb = true
		p.roughness = 0.5
		p.emission_enabled = true
		p.emission = Color(0.9, 0.55, 0.25) if ch != "hell" else Color(0.7, 0.12, 0.03)
		p.emission_energy_multiplier = 0.28
		m = p
	elif bucket == "iron":
		m = load("res://scripts/refined_models.gd")._paint(Color.WHITE, 0.6, 0.45)
	else:
		m = load("res://scripts/cloud_houses.gd").material("gilt")
	_mats[bucket] = m
	return m


static func _metal(k, ch: String) -> SurfaceTool:
	return k.st("gilt" if ch == "holy" else "iron")


# Rings joined flat-faced (radius, height pairs from the bottom up), n-sided from angle a0, placed by xf.
static func _rings(k, st: SurfaceTool, xf: Transform3D, prof: Array, n: int, a0: float, col: Color) -> void:
	for i in prof.size() - 1:
		var r0: float = prof[i][0]
		var y0: float = prof[i][1]
		var r1: float = prof[i + 1][0]
		var y1: float = prof[i + 1][1]
		for j in n:
			var a := a0 + TAU * j / n
			var b := a0 + TAU * (j + 1) / n
			var da := Vector3(cos(a), 0, sin(a))
			var db := Vector3(cos(b), 0, sin(b))
			var out := xf.basis * ((da + db).normalized() * (y1 - y0) - Vector3.UP * (r1 - r0))
			var up := Vector3.UP
			k.grp(st)
			if r0 < 0.0001:
				k.tri(st, xf * (up * y0), xf * (da * r1 + up * y1), xf * (db * r1 + up * y1), col, out)
			elif r1 < 0.0001:
				k.tri(st, xf * (da * r0 + up * y0), xf * (db * r0 + up * y0), xf * (up * y1), col, out)
			else:
				k.quad(st, xf * (da * r0 + up * y0), xf * (db * r0 + up * y0), xf * (db * r1 + up * y1), xf * (da * r1 + up * y1), col, out)


# The light round a flame: one card the shader turns to the camera. Written facing +z at its full size (the bounds).
static func _halo(st: SurfaceTool, c: Vector3, size: float) -> void:
	for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		st.set_color(Color.WHITE)
		st.set_normal(Vector3.BACK)
		st.set_uv(q)
		st.set_uv2(Vector2(size, size))
		st.add_vertex(c + Vector3(q.x - 0.5, q.y - 0.5, 0) * size)


# Light only, fading where it meets a wall (scene depth) and gone before the card's edge.
const HALO_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform vec3 light : source_color = vec3(1.0, 0.7, 0.4);
uniform float power = 0.4;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
void vertex() {
	vec3 c = VERTEX - vec3((UV - 0.5) * UV2, 0.0);
	vec3 v = (MODELVIEW_MATRIX * vec4(c, 1.0)).xyz;
	float s = length(MODEL_MATRIX[1].xyz);
	v += vec3((UV - 0.5) * UV2 * s, 0.0);
	v *= 1.0 - min(0.13 * s / max(length(v), 0.3), 0.4);   // (just in front of the cage, so its bars don't cut it)
	VERTEX = v;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float g = exp(-r * r * 5.0) * 0.45 + exp(-r * r * 34.0) * 0.55;
	g *= smoothstep(1.0, 0.6, r);
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	g *= smoothstep(-0.02, 0.16, VERTEX.z - p.z / p.w);
	ALBEDO = light * g * power * (1.0 + 0.05 * sin(TIME * 1.7));
}
"""

# Thin glass you see through: a sheen at a glance, the flame's light caught low in each pane. smoke: sooted toward the
# top, cracked from a blow (UV.x's whole number: which pane).
const GLASS_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 light : source_color = vec3(1.0, 0.7, 0.4);
uniform float smoke = 0.0;
float h1(float n) { return fract(n * 0.7548 + n * n * 0.2113 + 0.13); }
void fragment() {
	float pid = floor(UV.x);
	vec2 p = vec2(fract(UV.x), UV.y);
	float fres = pow(1.0 - min(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.0), 3.0);
	vec2 q = (p - vec2(0.5, 0.45)) * vec2(1.7, 1.5);
	float lit = exp(-dot(q, q) * 2.6);
	float a = 0.07 + 0.35 * fres;
	vec3 c = vec3(0.85, 0.92, 0.95);
	float crack = 0.0;
	if (smoke > 0.5) {
		float soot = smoothstep(0.35, 1.0, p.y + 0.12 * sin(p.x * 9.0 + pid * 2.0));
		a = 0.2 + 0.5 * soot + 0.25 * fres;
		c = mix(vec3(0.1, 0.06, 0.045), vec3(0.015), soot);
		vec2 o = p - vec2(0.3 + 0.4 * h1(pid + 1.0), 0.3 + 0.35 * h1(pid + 4.0));
		float px = fwidth(UV.y) + 0.003;
		for (int i = 0; i < 5; i++) {
			float an = 1.2566 * float(i) + h1(pid * 5.0 + float(i)) * 0.9;
			vec2 d = vec2(cos(an), sin(an));
			float t = dot(o, d);
			float w = abs(dot(o, vec2(-d.y, d.x)) + 0.012 * sin(t * 23.0 + float(i) * 2.0));
			crack = max(crack, step(0.0, t) * smoothstep(px * 1.6, px * 0.4, w) * smoothstep(0.62, 0.2, t));
		}
	}
	ALBEDO = mix(c, vec3(0.75, 0.6, 0.5), crack * 0.6);
	EMISSION = light * (lit * (0.2 + 0.35 * smoke) + crack * 0.12 * smoke);
	ROUGHNESS = 0.06 + 0.3 * smoke;
	SPECULAR = 0.6;
	ALPHA = clamp(a + lit * 0.12 + crack * 0.5, 0.0, 0.92);
}
"""
