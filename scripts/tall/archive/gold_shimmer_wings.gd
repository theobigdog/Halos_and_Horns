# ARCHIVED, NOT IN THE GAME (Dec 15). DJ Sqrltail_'s shimmering gold feathered wings exactly as they shipped (v0.13.1 to
# v0.13.5: the Knight's feather mesh drawn 1.1x in GOLD_WING_SHADER). Ted: "His wings are beautiful, but they won't belong
# on him after update, so please save them for the next angel we make". Nothing loads this file (no Characters table
# names it); the squirrel's new wings are squirrel_angel_wings.gd.
#
# To use them on a new angel: call `GoldShimmerWings.wings()` from that skin's own `static func wings(skin)` (preload
# this file), or copy the file next to the skin and rename the material key ("gold_shimmer_wings_archived") so the two
# never share a cached shader. They hang where the Knight's do (Knight.WING_ROOT; move the L / R nodes back
# if the new skin's back stands further out, e.g. a coat), the mesh is Knight._wing_mesh (so wing_motion.gd folds and
# flaps it as it does the Knight's), and WingMotion.glow_guard caps the gloss as for every angel's wings. Change the four
# colours in wings() to recolour them (sent with linear_to_srgb(): the shader converts once).
#
# The look (from the Dec 13 note "Change his wings to be shimmery and gold"): gold by colour, not by mirror; a warm
# sheen that grows toward glancing angles so the gold shifts as the wings move; barbs; a few small glints, each fixed on
# its feather and seen over a broad range of angles (they fade in and out slowly, never blink), faded out where they'd
# be smaller than a pixel. Integer hashes only.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const Knight = preload("res://scripts/tall/knight.gd")

const WING_K := 1.1          # a touch bigger than the Knight's

static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mat := K.material("gold_shimmer_wings_archived", GOLD_WING_SHADER, {"main_col": Color("#d69b2e").linear_to_srgb(),
			"tip_col": Color("#efc65c").linear_to_srgb(), "shade_col": Color("#8a5614").linear_to_srgb(),
			"hi_col": Color("#ffd97c").linear_to_srgb()})
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(Knight.WING_ROOT.x * side, Knight.WING_ROOT.y, Knight.WING_ROOT.z)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Feathers"
		mi.mesh = Knight._wing_mesh(side)
		mi.material_override = mat
		mi.scale = Vector3.ONE * WING_K
		wing.add_child(mi)
	return n


# Gold feathers (UV.x across a vane -1..1, UV.y along it, UV2 its seed and length, CUSTOM0.w its kind: the Knight's
# mesh). Gold by colour, not by mirror (WingMotion.glow_guard caps a wing's gloss, metal and glow anyway): a warm sheen
# that grows toward glancing angles, so the gold shifts as the wings move; barbs; and a few small glints, each fixed on
# its feather and seen over a broad range of angles (they fade in and out slowly, never blink), faded out where they'd
# be smaller than a pixel. Integer hashes only.
const GOLD_WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 main_col; uniform vec3 tip_col; uniform vec3 shade_col; uniform vec3 hi_col;
varying float kind;
varying vec2 sl;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
}

uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float hs(float n) { return float(ih(uint(int(floor(n * 1000.0)) + 50000)) & 16777215u) / 16777215.0; }
float hv(vec2 p) { ivec2 c = ivec2(floor(p)); return float(ih(uint(c.x + 70000) ^ ih(uint(c.y + 90000))) & 16777215u) / 16777215.0; }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hv(i), hv(i + vec2(1, 0)), f.x), mix(hv(i + vec2(0, 1)), hv(i + vec2(1, 1)), f.x), f.y); }

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y;
	// the round tip (the mesh ends square)
	float tip = sqrt(max(0.0, 1.0 - pow(max(u - 0.72, 0.0) / 0.28, 2.0)));
	float av = abs(v) / max(tip, 0.001);
	float edge = 0.95 - 0.06 * vn(vec2(u * 24.0 * len + seed * 50.0, sign(v) * 3.0));
	if (av > edge) { discard; }
	float barbs = 0.5 + 0.5 * sin((u * len - av * 0.03) * 700.0);
	barbs = mix(barbs, 0.5, smoothstep(0.15, 0.6, fwidth(u * len * 700.0) / 6.2832));
	vec3 col = mix(main_col, tip_col, smoothstep(0.55, 1.0, u) * 0.55);
	col *= 0.9 + 0.12 * barbs;
	col = mix(col, shade_col, (1.0 - smoothstep(0.0, 0.35, u)) * 0.5);
	col = mix(col, shade_col, smoothstep(0.55, 0.9, av) * 0.3);
	col *= 0.94 + 0.1 * hs(seed * 29.0);
	float quill = 1.0 - smoothstep(0.02, 0.06 * (1.0 - u * 0.7), av);
	col = mix(col, tip_col, quill * 0.6);
	// the sheen: brighter, paler gold toward glancing angles (so it shifts as the wing turns), a little along the barbs
	float fres = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float sheen = pow(fres, 1.8) * (0.75 + 0.25 * barbs);
	col = mix(col, hi_col, sheen * 0.3);
	// glints: one cell in twenty-two along a feather holds a small bright fleck, turned its own way
	vec2 gp = vec2(u * len * 90.0, (v * 0.5 + 0.5) * 5.0 + seed * 37.0);
	vec2 gc = floor(gp);
	float on = step(0.955, hv(gc + vec2(seed * 211.0, 0.0)));
	vec2 gf = fract(gp) - 0.5;
	float dot_shape = 1.0 - smoothstep(0.12, 0.38, length(gf * vec2(1.0, 1.6)));
	vec3 gd = normalize(vec3(hv(gc + 3.1) - 0.5, hv(gc + 7.7) - 0.5, 0.7));
	float facing = smoothstep(0.55, 0.92, abs(dot(normalize(NORMAL + gd * 0.6), VIEW)));
	float small = 1.0 - smoothstep(0.25, 0.7, max(fwidth(gp.x), fwidth(gp.y)));
	float glint = on * dot_shape * facing * small;
	col = mix(col, hi_col, glint * 0.55);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.62;
	METALLIC = 0.2;
	SPECULAR = 0.35;
	EMISSION = pow(hi_col, vec3(2.2)) * (glint * 0.22 + sheen * 0.05);
	BACKLIGHT = vec3(0.34, 0.27, 0.12);
}
"""
