# The Harpist's crown (harpist.gd's CROWN "lyre_halo", "Halo of the Harpist"): a gold laurel ring floating over her head, two
# branches of leaves running round from the back to meet at her brow in a small rose, strung across like a round harp
# with fine strings of light. A soft gleam passes along each string in turn, slowly, as if someone were playing it
# (each well under 1 Hz, soft edges, gentle light). Built in its own frame (the ring in the xz plane round the origin),
# placed over the head from the hull like the other halos (doom_herald_halo.gd's crown()).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const H = preload("res://scripts/tall/harpist_head.gd")

const R := 0.15                # the ring's radius (head-bone units, before the holder's scale)
const CLEAR := 0.075           # its middle over the top of the head
const TILT := -0.3             # leaning back, so its strings are seen from in front (from below) and behind (above)
const STRINGS := 11
const LEAVES := 15             # pairs up each branch

static var _cache := {}


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "LyreHalo"
	var top := -INF
	var rx := 0.0
	var z0 := INF
	var z1 := -INF
	for p in hull_pts:
		top = maxf(top, p.y)
	for p in hull_pts:
		if p.y > top - 0.08:
			rx = maxf(rx, absf(p.x))
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	if hull_pts.is_empty() or rx == 0.0:
		top = 0.38
		rx = 0.12
		z0 = 0.0
		z1 = 0.0
	var k := clampf(rx / 0.13, 0.6, 2.2)
	var holder := Node3D.new()
	holder.name = "Ring"
	holder.position = Vector3(0, top + CLEAR * k, (z0 + z1) * 0.5 - 0.02 * k)
	holder.rotation.x = TILT
	holder.scale = Vector3.ONE * k
	n.add_child(holder)
	var mi := MeshInstance3D.new()
	mi.name = "Laurel"
	mi.mesh = _ring_mesh()
	mi.material_override = H.laurel_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	var st := MeshInstance3D.new()
	st.name = "Strings"
	st.mesh = _string_mesh()
	st.material_override = K.material("harpist_halo_strings", STRING_SHADER, {"light_col": Color("#ffe9b0").linear_to_srgb(),
			"teal_col": Color("#8fe6dc").linear_to_srgb()})
	st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(st)
	return n


static func _ring_mesh() -> ArrayMesh:
	if _cache.has("ring"):
		return _cache["ring"]
	var b := K.Bag.new()
	b.use(["head"])
	b.group()
	b.paint(Color(1, 0.5, 0.0), 0.0)
	var path := []
	for i in 41:
		var a := TAU * i / 40.0
		path.append(Vector3(sin(a), 0.0, cos(a)) * R)
	b.round_tube(path, Vector3.UP, 5, func(_t: float) -> float: return 0.0052, false)
	for side: float in [-1.0, 1.0]:
		for i in LEAVES:
			var a := side * lerpf(3.02, 0.24, float(i) / (LEAVES - 1))
			var out := Vector3(sin(a), 0.0, cos(a))
			var fwd := Vector3(-cos(a), 0.0, sin(a)) * side
			for k: float in [-1.0, 1.0]:
				b.paint(Color(0.5, K.hash1(i * 7.0 + k + side), 1.0), 0.0)
				# (one leaf of each pair outside the ring, one over it)
				var dir := fwd * 0.84 + out * (0.5 if k > 0.0 else -0.12) + Vector3.UP * (0.08 if k > 0.0 else 0.5)
				H.leaf(b, out * (R + 0.003 * k) + Vector3.UP * 0.002, dir, (Vector3.UP * 0.8 + out * (0.35 if k > 0.0 else 0.8)).normalized(), 0.046, 0.0092, 0.16)
	H.rose(b, Vector3(0.0, 0.002, R + 0.005), Vector3(0.0, 0.25, 1.0), 0.019, 0.0, 0.4)
	for sd: float in [-1.0, 1.0]:
		H.rose(b, Vector3(sin(0.17 * sd) * (R + 0.003), 0.001, cos(0.17) * (R + 0.003)), Vector3(0.3 * sd, 0.3, 1.0), 0.013, 1.0, sd)
	_cache["ring"] = b.commit_rigid()
	return _cache["ring"]


# The strings: chords across the ring from front to back. UV.y along one; COLOR.r which.
static func _string_mesh() -> ArrayMesh:
	if _cache.has("strings"):
		return _cache["strings"]
	var b := K.Bag.new()
	b.use(["head"])
	for i in STRINGS:
		var x := lerpf(-0.82, 0.82, float(i) / (STRINGS - 1)) * R
		var z := sqrt(R * R - x * x)
		b.group()
		b.paint(Color(float(i) / STRINGS, 1, 1), 0.0)
		b.round_tube([Vector3(x, 0, -z), Vector3(x, 0, 0), Vector3(x, 0, z)], Vector3.UP, 5, func(_t: float) -> float: return 0.0019, false)
	_cache["strings"] = b.commit_rigid()
	return _cache["strings"]


const STRING_SHADER := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 light_col; uniform vec3 teal_col;
varying float which;
void vertex() {
	which = COLOR.r;
	// (never thinner than about a pixel, so they can't break up far off)
	vec3 vp = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float px = 2.0 * -vp.z / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	VERTEX += normalize(NORMAL) * clamp(px * 0.6 / max(length(MODEL_MATRIX[0].xyz), 0.01) - 0.0019, 0.0, 0.0032);
}
void fragment() {
	// the player's hand runs across them and back in about nine seconds; each string glows and fades as it passes
	float hand = 0.5 + 0.55 * sin(TIME * 0.7);
	float near = exp(-pow(abs((which + 0.045 - hand) / 0.17), 2.0));
	// (held to the string: read off its end, seen edge on, the color went below zero, and pow() of that is no number)
	float mid = 1.0 - 0.35 * pow(abs(clamp(UV.y, 0.0, 1.0) * 2.0 - 1.0), 2.0);
	vec3 c = mix(light_col, teal_col, 0.25 + 0.5 * near * mid);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2)) * (0.6 + 0.35 * near * mid);
}
"""
