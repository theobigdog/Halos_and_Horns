# Cobwebs (Ted, Dec 20: "who drew those cobwebs... please try again, and include any other building models that have
# these"). Every web on every building is made here: they used to be five white rods and three arcs, a copy in each file.
# Now a web is a thin see-through sheet strung across a corner, 36 triangles, with the silk drawn on it from one picture
# (assets/textures/village/cobwebs.png, drawn by tools/make_cobwebs.gd: two orb webs with a hub, two fans). Threads are
# about half a millimetre; mipmaps turn them to a faint haze from far off instead of shimmering lines.
#   web(k, corner, e1, e2, a1, a2, out)   into Kit k's "cobweb" bucket. corner: where two timbers or walls meet; e1, e2:
#       along each of them, a1 / a2 metres: those edges must lie ON something for their whole length (the silk ends
#       there). out: the way the sheet bellies (away from a wall just behind it); left out, it hangs flat.
# Which web, and which way round, comes from where it hangs, so a building always looks the same.
# holy_houses.gd routes the bucket to material() and dress(). No collision, no shadow, no instance uniforms.
extends RefCounted

const PICTURE := "res://assets/textures/village/cobwebs.png"
const PAD := 0.05   # (the picture's own border: tools/make_cobwebs.gd)
const N := 5
const SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D silk : filter_linear_mipmap_anisotropic, repeat_disable;
// COLOR.r: how far this corner of the sheet may move (0 on the timbers), .g: the web's size in metres
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 1.3 + dot(floor(w * 0.7), vec3(1.7, 2.3, 3.1));
	VERTEX += NORMAL * (sin(t) + 0.5 * sin(t * 2.7 + UV.x * 5.0)) * 0.014 * COLOR.r * COLOR.g;
}
void fragment() {
	float s = texture(silk, UV).r;
	// far off the threads average away: keep a little more of them than that, or a web across the yard is nothing
	float far = clamp(length(dFdx(UV) + dFdy(UV)) * 2048.0 / 6.0, 0.0, 1.0);
	ALPHA = clamp(s * mix(0.6, 1.15, far), 0.0, 0.8);
	ALBEDO = vec3(0.8, 0.79, 0.76);
	ROUGHNESS = 0.45;
	SPECULAR = 0.5;
	BACKLIGHT = vec3(0.45);
}
"""

static var _mat: ShaderMaterial


static func web(k, corner: Vector3, e1: Vector3, e2: Vector3, a1: float, a2: float, out := Vector3.ZERO) -> void:
	var st: SurfaceTool = k.st("cobweb")
	k.grp(st)
	e1 = e1.normalized()
	e2 = e2.normalized()
	var h := absi(hash("%d %d %d" % [roundi(corner.x * 100.0), roundi(corner.y * 100.0), roundi(corner.z * 100.0)]))
	if h & 1:   # (the picture the other way round)
		var e := e1
		e1 = e2
		e2 = e
		var a := a1
		a1 = a2
		a2 = a
	var cell := (h >> 1) & 3
	var n := e1.cross(e2).normalized()
	var belly := 0.0
	if out != Vector3.ZERO:
		belly = signf(n.dot(out)) * 0.09
	var size := (a1 + a2) * 0.5
	var at := []
	for j in N + 1:
		for i in N + 1:
			# from a little inside the timbers (under the picture's border) to the threads' far ends
			var u := lerpf(-0.03, 1.0, float(i) / N)
			var v := lerpf(-0.03, 1.0, float(j) / N)
			var loose := clampf(u, 0.0, 1.0) * clampf(v, 0.0, 1.0) * 4.0
			var p := corner + e1 * a1 * u + e2 * a2 * v + n * belly * size * minf(loose, 1.0)
			var uv := (Vector2(u, v) * (1.0 - PAD) + Vector2(PAD, PAD) + Vector2(cell % 2, cell / 2)) * 0.5
			at.append([p, uv, Color(clampf(loose, 0.0, 1.0), clampf(size, 0.0, 1.0), 0.0)])
	for j in N:
		for i in N:
			if i + j > N:   # (nothing out past the free thread)
				continue
			var q := j * (N + 1) + i
			var tris := [q, q + 1, q + N + 1] if i + j == N else [q, q + 1, q + N + 2, q, q + N + 2, q + N + 1]
			for x: int in tris:
				st.set_color(at[x][2])
				st.set_uv(at[x][1])
				st.add_vertex(at[x][0])


static func material(_bucket := "cobweb") -> Material:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://scripts/shader_ahead.gd").of(SHADER)
		_mat.set_shader_parameter("silk", load(PICTURE))
	return _mat


static func dress(mi: MeshInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_grime", true)
	mi.set_meta("no_collide", true)
