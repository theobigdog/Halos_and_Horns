# A bouncy: step on it and it flings you high into the air (angels, demons,
# minions, everyone). Three kinds (Ted, Nov 19): one-use pads are wooden, permanent ones are
# solid metal, and super-bouncy ones are magical and shiny and throw you much higher. Alarm Cherubs and Vacuum Orbs that land on one go
# bouncing off too (cherub.gd's bounce_from, projectile.gd's bounces_on_pads). Permanent ones are part of the map; one-use ones vanish
# after their first bounce for the rest of the round.
#
# Each player's own game bounces them (movement is theirs to report); using up a
# one-use bouncy goes through the decider so everyone sees it go.
extends Node3D

const Surfaces = preload("res://scripts/surfaces.gd")

# Ted, Nov 19: higher (1.5x the height: speed x 1.22). First guesses.
const BOUNCE_VELOCITY := 18.4     # about 13 m up
const SUPER_BOUNCE_VELOCITY := 26.9   # about 27 m up (the map's ceiling stops it a bit lower on most maps)
const RADIUS := 0.9

var bouncy_id := 0
var one_use := false
var super_bouncy := false
var skin := 0                     # which look (SKINS: Ted, Nov 24; reworked Dec 13)

# Looks for each kind of pad: [name, base, top, trim/coil, options]. A map stores a pad's look as its place in its
# list ("look"), so NEW LOOKS GO AT THE END and an old place must stay the same look or the nearest one.
# Options: wood "gap" (plank width, m), "rough", "band" (the iron band's colour); metal "metal", "rough", "rivet";
# super "face": "yy" heaven and hell, "heaven", "hell", "ground" (blends into that ground: "ground" = a
# ground_block.gd kind, or "rock" / "snow" / "soil" for the land's own), "prism" (the rainbow).
const SKINS := {
	# (Ted, Dec 13: "For the wooden single-use, can we have a couple different types of wood?")
	"wood": [["Oak", Color(0.36, 0.22, 0.12), Color(0.62, 0.42, 0.24), Color(0.45, 0.45, 0.48), {}],
		["Dark walnut", Color(0.2, 0.12, 0.07), Color(0.36, 0.22, 0.13), Color(0.4, 0.4, 0.42), {"gap": 0.29, "rough": 0.6}],
		["Birch", Color(0.6, 0.52, 0.4), Color(0.88, 0.8, 0.64), Color(0.5, 0.5, 0.52), {"gap": 0.36}],
		["Painted red", Color(0.3, 0.1, 0.08), Color(0.72, 0.16, 0.12), Color(0.85, 0.75, 0.4), {"rough": 0.55}],
		["Painted blue", Color(0.12, 0.16, 0.3), Color(0.2, 0.38, 0.72), Color(0.9, 0.9, 0.92), {"rough": 0.55}],
		["Pine", Color(0.5, 0.36, 0.2), Color(0.86, 0.68, 0.42), Color(0.42, 0.42, 0.45), {"gap": 0.25}],
		["Weathered grey", Color(0.36, 0.35, 0.33), Color(0.6, 0.59, 0.56), Color(0.5, 0.34, 0.22),
			{"gap": 0.34, "rough": 0.97, "band": Color(0.42, 0.24, 0.14)}],
		["Mahogany", Color(0.22, 0.08, 0.05), Color(0.48, 0.17, 0.1), Color(0.75, 0.6, 0.32), {"gap": 0.31, "rough": 0.45}],
		["Charred", Color(0.07, 0.06, 0.05), Color(0.15, 0.12, 0.1), Color(0.2, 0.19, 0.19), {"gap": 0.3, "rough": 1.0}]],
	# (Ted, Dec 13: "Maybe the metal permanent one could get a few color options too": each finish its own now,
	# painted ones painted, not just a tint on the same steel)
	"metal": [["Steel", Color(0.32, 0.33, 0.36), Color(0.78, 0.8, 0.84), Color(0.7, 0.72, 0.76), {}],
		["Brass", Color(0.35, 0.27, 0.12), Color(0.85, 0.66, 0.3), Color(0.9, 0.75, 0.4), {"metal": 0.6, "rough": 0.3}],
		["Copper", Color(0.3, 0.15, 0.1), Color(0.8, 0.45, 0.3), Color(0.55, 0.75, 0.65), {"metal": 0.6, "rough": 0.35}],
		["Black iron", Color(0.12, 0.12, 0.13), Color(0.26, 0.26, 0.28), Color(0.6, 0.18, 0.12), {"metal": 0.45, "rough": 0.62}],
		["Painted green", Color(0.12, 0.25, 0.15), Color(0.3, 0.62, 0.36), Color(0.9, 0.9, 0.85),
			{"metal": 0.1, "rough": 0.5, "rivet": Color(0.62, 0.64, 0.66)}],
		["Painted red", Color(0.28, 0.07, 0.06), Color(0.74, 0.13, 0.1), Color(0.92, 0.9, 0.85),
			{"metal": 0.1, "rough": 0.5, "rivet": Color(0.62, 0.64, 0.66)}],
		["Hazard yellow", Color(0.16, 0.15, 0.14), Color(0.92, 0.72, 0.1), Color(0.14, 0.14, 0.15),
			{"metal": 0.1, "rough": 0.55, "rivet": Color(0.2, 0.2, 0.21)}],
		["Rusted iron", Color(0.24, 0.13, 0.08), Color(0.5, 0.27, 0.14), Color(0.36, 0.22, 0.15),
			{"metal": 0.2, "rough": 0.9, "rivet": Color(0.3, 0.17, 0.1)}]],
	# (Ted, Nov 27: Heaven & Hell first. Dec 13: "the color options don't work for me because I can't hide them in
	# terrain. I love the heaven & hell option, but the rest suck": heaven only, hell only, ground you can hide it
	# in, and a rainbow that looks better. The old looks map onto the nearest: Amethyst (1) is Heaven now, Emerald
	# (2) grass, Ruby (3) Hell, Sapphire (4) snow, Rainbow (5) the new rainbow.)
	"super": [["Heaven & Hell", Color(0.12, 0.1, 0.16), Color(0.55, 0.55, 0.6), Color(0.85, 0.86, 0.92), {"face": "yy"}],
		["Heaven", Color(0.08, 0.08, 0.16), Color(0.3, 0.3, 0.5), Color(0.82, 0.82, 0.95), {"face": "heaven"}],
		["Blend: grass", Color(0.2, 0.3, 0.12), Color(0.3, 0.45, 0.17), Color(0.16, 0.23, 0.1), {"face": "ground", "ground": "grass"}],
		["Hell", Color(0.1, 0.05, 0.04), Color(0.5, 0.12, 0.04), Color(0.78, 0.42, 0.2), {"face": "hell"}],
		["Blend: snow", Color(0.74, 0.76, 0.82), Color(0.9, 0.92, 0.96), Color(0.6, 0.63, 0.7), {"face": "ground", "ground": "snow"}],
		["Rainbow", Color(0.7, 0.7, 0.76), Color(0.9, 0.9, 0.95), Color(0.92, 0.91, 0.96), {"face": "prism"}],
		["Blend: dirt", Color(0.28, 0.19, 0.12), Color(0.4, 0.28, 0.18), Color(0.22, 0.15, 0.1), {"face": "ground", "ground": "soil"}],
		["Blend: stone", Color(0.38, 0.37, 0.35), Color(0.47, 0.46, 0.44), Color(0.3, 0.29, 0.28), {"face": "ground", "ground": "rock"}],
		["Blend: sand", Color(0.74, 0.64, 0.45), Color(0.86, 0.77, 0.56), Color(0.6, 0.52, 0.36), {"face": "ground", "ground": "sand"}],
		["Blend: gravel", Color(0.46, 0.45, 0.43), Color(0.58, 0.56, 0.52), Color(0.36, 0.35, 0.33), {"face": "ground", "ground": "gravel"}],
		["Blend: asphalt", Color(0.28, 0.3, 0.31), Color(0.43, 0.46, 0.48), Color(0.2, 0.21, 0.22), {"face": "ground", "ground": "asphalt"}],
		["Blend: concrete", Color(0.58, 0.58, 0.56), Color(0.74, 0.73, 0.71), Color(0.46, 0.46, 0.45), {"face": "ground", "ground": "concrete"}]],
}


static func skin_names(kind: String) -> Array:
	return SKINS[kind].map(func(s): return s[0])
var _mote_time := 0.0
var _sparkles := []            # [mesh, spot, phase] (the rainbow's motes)
var on_used: Callable             # main: a one-use bouncy was used
var _used := false
var _top: MeshInstance3D
var _squish := 0.0


func _ready() -> void:
	build()


# Everything in it (`skin` and `super_bouncy` set first). May be called before it is in the tree, on a worker
# (main._piece_node).
var _made := false

func build() -> void:
	if _made:
		return
	_made = true
	# The base you can stand on
	var base := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = RADIUS
	cyl.height = 0.25
	shape.shape = cyl
	shape.position.y = 0.125
	base.add_child(shape)
	base.add_to_group("bouncy_pad")   # thrown things that hit it bounce (projectile.gd)
	add_child(base)
	_build_look()
	# The trigger: anyone landing on (or walking onto) the cushion
	var area := Area3D.new()
	var tshape := CollisionShape3D.new()
	var tcyl := CylinderShape3D.new()
	tcyl.radius = RADIUS + 0.2       # (walking up against its edge counts too)
	tcyl.height = 0.9
	tshape.shape = tcyl
	tshape.position.y = 0.45
	area.add_child(tshape)
	area.monitorable = false
	area.body_entered.connect(_on_body_entered)
	add_child(area)


func velocity() -> float:
	return SUPER_BOUNCE_VELOCITY if super_bouncy else BOUNCE_VELOCITY


func _build_look() -> void:
	var kind := "super" if super_bouncy else ("wood" if one_use else "metal")
	var sk: Array = SKINS[kind][clampi(skin, 0, SKINS[kind].size() - 1)]
	var opt: Dictionary = sk[4]
	var face: String = opt.get("face", "")
	var blend := face == "ground"
	# The base plate it all sits on
	var base := _disc(RADIUS, RADIUS, 0.08, 0.04)
	if blend:
		base.material_override = _matte(sk[1])
	else:
		base.material_override = _surface(sk[1], "wood" if kind == "wood" else "metal")
	# The coil (matte and earth-coloured on a pad meant to hide)
	var coil: Color = sk[3]
	var coil_mat: Material = _matte(coil) if blend else _surface(coil, "metal")
	for i in 3:
		var ring := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.rings = 32   # (Godot's default 64 x 32 is ~4000 triangles; Nov 26 audit)
		t.ring_segments = 12
		t.inner_radius = RADIUS * 0.55
		t.outer_radius = RADIUS * 0.7
		ring.mesh = t
		ring.material_override = coil_mat
		ring.position.y = 0.1 + i * 0.06
		add_child(ring)
	# The top you land on
	_top = _disc(RADIUS, RADIUS * 0.9, 0.12, 0.28)
	match kind:
		"wood":
			# A round wooden lid: grainy planks with dark gaps, held by an iron band
			var lid := _surface(sk[2], "wood")
			lid.uv1_scale = Vector3(2.0, 2.0, 2.0 / 7.0)   # grain running along the planks (the top face)
			lid.roughness = opt.get("rough", lid.roughness)
			_top.material_override = lid
			var gap_w: float = opt.get("gap", 0.33)
			var gap_mat := _plain((sk[2] as Color).darkened(0.65))
			var j0 := -int(ceil(RADIUS / gap_w))
			for j in range(j0, -j0 + 1):
				var x := (j + 0.5) * gap_w
				if absf(x) > RADIUS - 0.1:
					continue
				var gap := MeshInstance3D.new()
				var b := BoxMesh.new()
				b.size = Vector3(0.025, 0.01, sqrt(maxf(RADIUS * RADIUS - x * x, 0.01)) * 2.0 - 0.06)
				gap.mesh = b
				gap.material_override = gap_mat
				gap.position = Vector3(x, 0.065, 0)
				_top.add_child(gap)
			var band := MeshInstance3D.new()
			var tb := TorusMesh.new()
			tb.rings = 32   # (Godot's default 64 x 32 is ~4000 triangles; Nov 26 audit)
			tb.ring_segments = 12
			tb.inner_radius = RADIUS - 0.04
			tb.outer_radius = RADIUS + 0.03
			band.mesh = tb
			band.material_override = _surface(opt.get("band", (sk[3] as Color).darkened(0.45)), "metal")
			band.scale.y = 0.6
			_top.add_child(band)
		"metal":
			# A riveted plate: bare metal, or painted
			var plate := _surface(sk[2], "metal")
			plate.metallic = opt.get("metal", 0.5)   # (fully metal looks black wherever there's little sky to reflect)
			plate.roughness = opt.get("rough", plate.roughness)
			_top.material_override = plate
			var rivet_mat := _surface(opt.get("rivet", (sk[3] as Color).darkened(0.35)), "metal")
			var sm := SphereMesh.new()
			sm.radial_segments = 8   # (Godot's default is 64 x 32: ~4000 triangles each; Nov 26 audit)
			sm.rings = 4
			sm.radius = 0.045
			sm.height = 0.05
			for i in 8:
				var rivet := MeshInstance3D.new()
				rivet.mesh = sm
				rivet.material_override = rivet_mat
				var a := TAU * i / 8.0
				rivet.position = Vector3(cos(a), 0, sin(a)) * (RADIUS - 0.12) + Vector3.UP * 0.06
				_top.add_child(rivet)
		"super":
			match face:
				"yy", "heaven", "hell":
					_top.material_override = _yin_yang(["yy", "heaven", "hell"].find(face))
				"prism":
					_top.material_override = _prism()
				_:
					_top.material_override = _ground(opt.get("ground", "grass"))
			# a fine band round the edge: silver, copper, pearl, or (blending) the ground's own darker shade
			var rim := MeshInstance3D.new()
			var tr := TorusMesh.new()
			tr.rings = 32
			tr.ring_segments = 12
			tr.inner_radius = RADIUS - 0.05
			tr.outer_radius = RADIUS + 0.04
			rim.mesh = tr
			if blend:
				rim.material_override = _matte((sk[2] as Color).darkened(0.2))
			else:
				var shine := StandardMaterial3D.new()
				shine.albedo_color = sk[3]
				shine.metallic = 0.9 if face != "prism" else 0.5
				shine.roughness = 0.2
				if face == "prism":
					shine.clearcoat_enabled = true
				rim.material_override = shine
			rim.scale.y = 0.6
			rim.position.y = 0.05
			_top.add_child(rim)
			if face == "prism":
				# a few pearly motes drifting up off it, animated by hand (particle systems would use the shared
				# random numbers); slow and soft
				var mote := SphereMesh.new()
				mote.radius = 0.03
				mote.height = 0.06
				mote.radial_segments = 6
				mote.rings = 3
				mote.material = _mat(Color(0.95, 0.93, 1.0), true)
				for i in 8:
					var mi := MeshInstance3D.new()
					mi.mesh = mote
					add_child(mi)
					var a := TAU * i / 8.0
					_sparkles.append([mi, Vector3(cos(a), 0, sin(a)) * RADIUS * (0.3 + 0.5 * fmod(i * 0.37, 1.0)), fmod(i * 0.618, 1.0)])


# A plain, dull material (pads that hide: no shine to give them away).
func _matte(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	m.metallic_specular = 0.3
	return m


# Heaven and hell swirled together as a yin-yang on top of the pad (Ted, Nov 27, with a picture; redone Nov 28 to
# look like it: the first try was pastel clouds). Deep space on one side: near-black, with violet and blue nebula,
# thin teal and pink filaments, stars of every size and colour (thick as glitter along the seam) and one bright
# star with long rays. Fire on the other: black char with glowing cracks, tongues of flame from deep red to
# yellow-white, sparks drifting (a few over the seam into the stars). A dark red eye in each: a smoke ring round
# the one in the fire, a thin ring of light round the one in the stars. A fine metal band round the lot, silver
# on the star side and copper on the fire side. The whole picture turns slowly as one. It is drawn as its own
# light (emission), so it stays dark and rich in full sun. All in the shader (time-driven, no particles), shared
# by every such pad.
const YIN_YANG := """
shader_type spatial;
render_mode cull_back;
uniform int mode = 0;   // 0 heaven and hell, 1 heaven only, 2 hell only (Dec 13)
varying vec3 lp;
float h(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float v = 0.0, a = 0.5; for (int k = 0; k < 5; k++) { v += a * n2(p); p = p * 2.03 + 3.1; a *= 0.5; } return v; }
// one layer of stars: `cells` to the metre, `dens` of the cells lit, each star `size` of its cell across
float star_layer(vec2 p, float cells, float dens, float size, out vec3 tint) {
	vec2 g = p * cells;
	vec2 id = floor(g);
	float rnd = h(id);
	vec2 off = vec2(h(id + 7.1), h(id + 13.7)) * 0.6 + 0.2;
	float d = length(fract(g) - off);
	float tw = 0.65 + 0.35 * sin(TIME * (1.5 + rnd * 5.0) + rnd * 40.0);
	float hue = h(id + 3.3);
	tint = hue < 0.6 ? vec3(1.0, 0.97, 1.0) : (hue < 0.75 ? vec3(0.65, 0.82, 1.0) : (hue < 0.9 ? vec3(1.0, 0.65, 0.95) : vec3(1.0, 0.88, 0.55)));
	return step(1.0 - dens, rnd) * smoothstep(size, 0.0, d) * tw;
}
// sparks: little streaks drifting along `drift`
float sparks(vec2 p, float cells, vec2 drift, float dens) {
	vec2 g = p * cells + drift * TIME;
	vec2 id = floor(g);
	float rnd = h(id);
	vec2 off = vec2(h(id + 5.1), h(id + 9.7)) * 0.6 + 0.2;
	float d = length((fract(g) - off) * vec2(1.0, 0.55));
	return step(1.0 - dens, rnd) * smoothstep(0.17, 0.0, d) * (0.55 + 0.45 * sin(TIME * 3.0 + rnd * 50.0));
}
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 p0 = lp.xz;   // (the pad's radius is about 1 m)
	float r = length(p0) / 0.9;
	float t = TIME * 0.12;
	mat2 rot = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t)));
	vec2 p = rot * (p0 / 0.9);
	// which half: the stars on the left with their head at the bottom, the fire on the right with its head on top
	float heaven = step(p.x, 0.0);
	if (length(p - vec2(0.0, 0.5)) < 0.5) heaven = 1.0;
	if (length(p - vec2(0.0, -0.5)) < 0.5) heaven = 0.0;
	// how far from the S between them (the left half of the top circle, the right half of the bottom one)
	float seam = min(abs(length(p - vec2(0.0, -0.5)) - 0.5) + step(0.0, p.x) * 9.0, abs(length(p - vec2(0.0, 0.5)) - 0.5) + step(p.x, 0.0) * 9.0);
	if (mode != 0) { heaven = mode == 1 ? 1.0 : 0.0; seam = 9.0; }   // (one side only: no S, no eyes)

	// ---- the stars ----
	vec2 q = p * 2.4;
	vec2 nw = vec2(fbm(q + vec2(TIME * 0.02, 3.0)), fbm(q + vec2(7.0, -TIME * 0.015)));
	float n1 = fbm(q + nw * 1.6);
	float fil = pow(max(1.0 - abs(2.0 * fbm(q * 0.9 + nw * 2.2 + 11.0) - 1.0), 0.0), 3.0);   // soft wisps
	vec3 neb = vec3(0.012, 0.006, 0.035);
	neb = mix(neb, vec3(0.17, 0.05, 0.4), smoothstep(0.35, 0.7, n1));
	neb = mix(neb, vec3(0.07, 0.15, 0.55), smoothstep(0.5, 0.8, fbm(q * 1.5 + 4.0 + nw)) * 0.7);
	neb += vec3(0.75, 0.3, 0.85) * smoothstep(0.62, 0.9, n1) * 0.35;
	neb += vec3(0.2, 0.6, 0.8) * fil * 0.22;
	neb += vec3(0.85, 0.7, 1.0) * pow(fil, 4.0) * 0.3;
	vec3 tint;
	vec3 stars = vec3(0.0);
	float s1 = star_layer(p, 70.0, 0.35, 0.22, tint);
	stars += tint * s1 * 0.6;
	float s2 = star_layer(p + 3.7, 34.0, 0.16, 0.26, tint);
	stars += tint * s2 * 1.3;
	float s3 = star_layer(p + 9.1, 13.0, 0.12, 0.3, tint);
	stars += tint * s3 * 2.4;
	float s4 = star_layer(p + 5.5, 95.0, 0.6, 0.25, tint);
	stars += tint * s4 * smoothstep(0.26, 0.0, seam) * 1.0;
	// the bright star: a hot core, four long rays, four short ones, a violet halo
	vec2 dd = p - vec2(-0.46, 0.06);
	float core = 0.012 / (dot(dd, dd) + 0.0008);
	float rays = 0.0035 / (abs(dd.x) + 0.0035) * exp(-abs(dd.y) * 7.0) + 0.0035 / (abs(dd.y) + 0.0035) * exp(-abs(dd.x) * 7.0);
	vec2 dg = vec2(dd.x + dd.y, dd.x - dd.y) * 0.7071;
	float short_rays = 0.002 / (abs(dg.x) + 0.002) * exp(-abs(dg.y) * 16.0) + 0.002 / (abs(dg.y) + 0.002) * exp(-abs(dg.x) * 16.0);
	vec3 flare = vec3(1.0, 0.97, 1.0) * min(core * 0.35, 3.0) + vec3(0.9, 0.85, 1.0) * (rays + short_rays * 0.6) * 1.2
			+ vec3(0.6, 0.35, 0.95) * exp(-length(dd) * 9.0) * 0.6;
	flare *= 0.9 + 0.1 * sin(TIME * 2.3);
	vec3 heaven_c = neb + stars + flare;
	// a few sparks from the fire over the seam
	heaven_c += vec3(1.0, 0.45, 0.08) * sparks(p, 26.0, vec2(-0.5, -0.9), 0.3) * smoothstep(0.3, 0.02, seam) * 1.6;

	// ---- the fire ----
	vec2 fq = p * 2.6;
	vec2 warp = vec2(fbm(fq * 1.3 + vec2(1.7, -TIME * 0.35)), fbm(fq * 1.3 + vec2(8.3, -TIME * 0.28)));
	float f = fbm(fq + warp * 1.8 + vec2(0.0, -TIME * 0.25));
	float ridge = 1.0 - abs(2.0 * fbm(fq * 1.6 + warp * 2.4 + vec2(3.0, -TIME * 0.45)) - 1.0);
	float burns = smoothstep(0.36, 0.62, fbm(p * 1.5 + vec2(4.0, TIME * 0.05)));   // (the rest is black char)
	float heat = clamp((f * 1.12 + pow(max(ridge, 0.0), 3.0) * 0.5) * burns, 0.0, 1.0);
	float cracks = pow(max(1.0 - abs(2.0 * fbm(p * 5.0 + 20.0) - 1.0), 0.0), 8.0);
	vec3 fire = vec3(0.035, 0.012, 0.008) + vec3(0.3, 0.035, 0.0) * cracks * 0.6;
	fire = mix(fire, vec3(0.45, 0.03, 0.0), smoothstep(0.25, 0.45, heat));
	fire = mix(fire, vec3(0.95, 0.28, 0.02), smoothstep(0.42, 0.6, heat));
	fire = mix(fire, vec3(1.0, 0.62, 0.12), smoothstep(0.58, 0.75, heat));
	fire = mix(fire, vec3(1.0, 0.9, 0.55), smoothstep(0.84, 0.98, heat));
	vec3 hell_c = fire + vec3(1.0, 0.5, 0.1) * (sparks(p, 22.0, vec2(0.3, -1.1), 0.22) * 2.2 + sparks(p + 4.4, 40.0, vec2(-0.6, -1.6), 0.2) * 1.4);

	vec3 col = mix(hell_c, heaven_c, heaven);
	// the seam: a thin line of light
	col += vec3(0.95, 0.8, 1.0) * (0.0035 / (seam + 0.0035)) * 0.35;

	// ---- the two eyes: dark red balls ----
	for (int k = 0; k < (mode == 0 ? 2 : 0); k++) {
		vec2 ec = vec2(0.0, k == 0 ? -0.5 : 0.5);
		float d = length(p - ec);
		float er = 0.14;
		vec2 nrm = (p - ec) / er;
		float sph = sqrt(max(0.0, 1.0 - dot(nrm, nrm)));
		vec3 ball = mix(vec3(0.05, 0.005, 0.005), vec3(0.42, 0.06, 0.03), pow(sph, 1.5) * (0.6 + 0.4 * n2(p * 30.0 + float(k) * 9.0)));
		ball += vec3(0.5, 0.12, 0.05) * pow(max(0.0, dot(normalize(vec3(nrm, sph)), normalize(vec3(-0.4, -0.5, 0.75)))), 6.0) * 0.4;
		if (k == 0) {
			// in the fire: a ring of grey smoke round it
			float smoke = smoothstep(er + 0.14, er + 0.01, d) * (0.5 + 0.7 * fbm(p * 9.0 + vec2(TIME * 0.1, 0.0)));
			col = mix(col, vec3(0.2, 0.17, 0.16) * (0.5 + 0.9 * fbm(p * 14.0 + 3.0)), clamp(smoke, 0.0, 0.9));
			col = mix(col, vec3(0.02, 0.01, 0.01), smoothstep(er + 0.035, er, d) * 0.8);
		} else {
			// in the stars: a thin ring of light
			col += vec3(0.95, 0.85, 1.0) * (0.004 / (abs(d - er - 0.012) + 0.004)) * 0.5 * smoothstep(er + 0.2, er, d);
		}
		col = mix(col, ball, smoothstep(er, er - 0.012, d));
	}
	// a fine metal band round it: silver by the stars, copper by the fire
	vec3 metal = mix(vec3(0.75, 0.72, 0.92), vec3(0.9, 0.48, 0.2), mode == 0 ? smoothstep(-0.5, 0.5, p.x) : float(mode - 1));
	float band = smoothstep(0.022, 0.012, abs(r - 1.0));
	col = mix(col, metal * (0.55 + 0.45 * n2(vec2(atan(p.y, p.x) * 6.0, 2.0))), band);
	// outside it: dark
	col = mix(col, vec3(0.02, 0.02, 0.03), smoothstep(1.02, 1.035, r));
	col = pow(max(col, vec3(0.0)), vec3(2.2));   // (the colours above are as seen; light adds up in linear)
	ALBEDO = col * 0.12;
	EMISSION = col * 1.5;
	ROUGHNESS = 0.35;
	SPECULAR = 0.3;
}
"""
static var _yy_shader: Shader
static var _yy_mats := {}


# mode 0 heaven and hell (as Ted's picture), 1 the heaven half all over, 2 the hell half all over.
static func _yin_yang(mode := 0) -> ShaderMaterial:
	if not _yy_mats.has(mode):
		if _yy_shader == null:
			_yy_shader = load("res://scripts/shader_ahead.gd").of(YIN_YANG)
		var m := ShaderMaterial.new()
		m.shader = _yy_shader
		m.set_shader_parameter("mode", mode)
		_yy_mats[mode] = m
	return _yy_mats[mode]


# The Rainbow (Ted, Dec 13: "I like the rainbow option, but not the pattern on the bouncy... keep some sort of
# rainbow option, just looking better"): mother-of-pearl. A pale pearly disc with a soft prismatic film over it,
# the colours running round and out from the middle in slow, warped bands; they shift a little as you walk round it
# (by view angle) and drift very slowly (one turn of colour in about 40 s). Glossy, a touch of its own light, well
# under the glow threshold: nothing flashes.
const PRISM := """
shader_type spatial;
render_mode cull_back;
varying vec3 lp;
float h(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float v = 0.0, a = 0.5; for (int k = 0; k < 4; k++) { v += a * n2(p); p = p * 2.03 + 3.1; a *= 0.5; } return v; }
vec3 hue(float x) { return clamp(abs(fract(x + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 p = lp.xz / 0.9;
	float r = length(p);
	float t = TIME * 0.025;
	float w = fbm(p * 1.7 + vec2(t * 2.0, -t * 1.3));
	float w2 = fbm(p * 4.0 - vec2(t, 3.0));
	float view = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float x = r * 0.9 + (w - 0.5) * 1.3 + view * 0.4 + t;   // (no spiral: soft warped bands, like opal)
	vec3 film = hue(x);
	vec3 pearl = vec3(0.94, 0.93, 0.97);
	vec3 col = mix(pearl, film, 0.3 + 0.16 * w2);                   // pastel: mostly pearl, the colour over it
	col *= 0.93 + 0.07 * sin(r * 22.0 + w * 7.0);                   // soft growth rings, as in shell
	col = mix(col, vec3(0.97, 0.96, 1.0), smoothstep(0.9, 0.99, r)); // a pearly lip at the edge
	col = pow(clamp(col, 0.0, 1.0), vec3(2.2));   // (written as seen; light adds up in linear)
	ALBEDO = col * 0.85;
	EMISSION = col * 0.12;
	METALLIC = 0.15;
	ROUGHNESS = 0.2;
	SPECULAR = 0.6;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.08;
}
"""
static var _prism_mat: ShaderMaterial


static func _prism() -> ShaderMaterial:
	if _prism_mat == null:
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(PRISM)
		_prism_mat = ShaderMaterial.new()
		_prism_mat.shader = sh
	return _prism_mat


# The pads that hide (Ted, Dec 13: "terrain-type of background so it blends in a little more"): the top is drawn
# with the ground's own surfaces, the same functions the ground blocks and the land use (everything above
# ground_block.gd's vertex(), as terrain.gd takes it), measured in world metres: on that kind of ground the pattern
# carries straight on across the pad. Its side is a shade darker, so it can still be found by someone who looks.
# Snow settles on it as on the land. `pick`: a ground block kind's number, or ROCK / SNOW / SOIL (the land's own).
const GROUND_MAIN := """
uniform int pick = 0;
varying float side;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lp = wp;
	op = VERTEX;
	on = NORMAL;
	bs = vec2(100.0);
	across = wp.x;
	dep = 0.0;
	side = step(0.5, 1.0 - abs(NORMAL.y));
}
void fragment() {
	pxm = max(length(dFdx(wp.xz)), length(dFdy(wp.xz)));
	vec2 p = mix(wp.xz, vec2(wp.x + wp.z, wp.y * 1.3), side);
	vec3 c; float hh;
	if (pick == 100) rock_top(p, c, hh);
	else if (pick == 101) { c = lin(vec3(0.9, 0.93, 0.98)) * (0.92 + 0.1 * fbm(p * 3.0)); hh = fbm(p * 1.5) * 0.02; }
	else if (pick == 102) soil_top(p, p.x, c, hh, false);
	else top_mat_k(pick, 0.0, p, wp.x, c, hh);
	c *= mix(1.0, 0.72, side);
	float sn = smoothstep(0.35, 0.75, 1.0 + (n2(p * 2.5) - 0.5) * 0.35 - (1.0 - snow_cover) * 0.4) * clamp(snow_cover * 1.4, 0.0, 1.0) * (1.0 - side);
	c = mix(c, vec3(0.85, 0.88, 0.95), sn);
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.3;
#ifndef LOW
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	float dhx = dFdx(hh);
	float dhy = dFdy(hh);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dhx * r1 + dhy * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - sn) * (1.0 - side));
	AO = clamp(0.55 + hh * 30.0, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.3;
#endif
}
"""
const GROUND_SPECIAL := {"rock": 100, "snow": 101, "soil": 102}
static var _ground_shaders := {}
static var _ground_mats := {}


static func _ground(kind: String) -> ShaderMaterial:
	var GB = load("res://scripts/ground_block.gd")
	var low: bool = GB._quality() == 0
	var key := "%s|%s" % [kind, low]
	if not _ground_mats.has(key):
		GB._globals()   # (the ground surfaces read global shader values: snow_cover and the ground-mix map)
		var pick: int = GROUND_SPECIAL.get(kind, GB._KIND_ID.get(kind, 0))
		var what: String = GB.part(pick) + ("\n#define LOW" if low else "")
		if not _ground_shaders.has(what):
			var src: String = GB.SHADER
			var helpers := src.substr(0, src.find("void vertex()"))
			helpers = helpers.replace("render_mode cull_back;", "render_mode cull_back;" + what)
			_ground_shaders[what] = load("res://scripts/shader_ahead.gd").of(helpers + GROUND_MAIN)
		var m := ShaderMaterial.new()
		m.shader = _ground_shaders[what]
		m.set_shader_parameter("pick", pick)
		m.set_shader_parameter("kind", pick if pick < 100 else 0)   # (some ground kinds read their own number)
		if GB.ai_textures and not low and GB.AI.has(kind):   # (the same AI-made picture as the street kinds)
			var ai: Array = GB.AI[kind]
			m.set_shader_parameter("ai_col", load(GB.AI_DIR + ai[0] + ".png"))
			m.set_shader_parameter("ai_h", load(GB.AI_DIR + ai[0] + "_h.png"))
			m.set_shader_parameter("ai_tile", ai[1])
			m.set_shader_parameter("ai_depth", ai[2])
		_ground_mats[key] = m
	return _ground_mats[key]


func _disc(top_r: float, bottom_r: float, h: float, y: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top_r
	c.bottom_radius = bottom_r
	c.height = h
	c.radial_segments = 40   # (round to a couple of millimetres at this size; the default is 64 x 4)
	c.rings = 1
	mi.mesh = c
	mi.position.y = y
	add_child(mi)
	return mi


func _surface(color: Color, kind: String) -> StandardMaterial3D:
	var m := _plain(color)
	Surfaces.apply(m, kind)
	return m


func _plain(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	return m


func _mat(color: Color, glow: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if glow:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 0.6
	return m


func _on_body_entered(body: Node) -> void:
	if _used:
		return
	if body.has_method("bounce_from"):   # an Alarm Cherub: it flies off, away from the middle
		if body.bounce_from(global_position, velocity()):   # (true only in the deciding game)
			squish()
			if one_use:
				shot()   # ...and that uses up a one-use pad, like a player would
		return
	if not body.has_method("bounce"):
		return
	if not body.bounce(velocity()):
		return
	_squish = 0.25
	if one_use and body.get("net_mode") != null:
		# Our own player used it up: tell the decider (it tells everyone).
		_used = true
		if on_used.is_valid():
			on_used.call(bouncy_id)


# Something an angel threw hit it (projectile.gd) or a cherub landed on it: a one-use pad is used up.
# Only the deciding game (host / practice) calls this; it tells everyone the pad's gone.
func shot() -> void:
	if not one_use or _used:
		return
	_used = true
	_squish = 0.25
	if on_used.is_valid():
		on_used.call(bouncy_id)


func squish() -> void:
	_squish = 0.25


func use_up() -> void:
	_used = true
	queue_free()


func _process(delta: float) -> void:
	if not _sparkles.is_empty():
		_mote_time += delta
		for sp in _sparkles:   # (each rises over about three seconds, growing in and fading out)
			var k := fmod(_mote_time * 0.33 + sp[2], 1.0)
			sp[0].position = sp[1] + Vector3(0, 0.35 + k * 1.2, 0)
			sp[0].scale = Vector3.ONE * sin(k * PI)
	if _squish > 0.0:
		_squish -= delta
		var s := 1.0 - 0.5 * sin(clampf(_squish / 0.25, 0.0, 1.0) * PI)
		_top.scale = Vector3(1.0 + (1.0 - s) * 0.3, s, 1.0 + (1.0 - s) * 0.3)
