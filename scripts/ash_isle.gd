# Ash daylight round a map that isn't square (map_edge.gd): the play area is an island of ash in a river of lava, with a
# cliff of stacked slabs on the far side (Ted, Dec 22, from the previews in v015_previews/ash_island_dec22: "Build it").
# What tells you where the edge is, from far to near: the river and the far cliff; the island's last metres, where the
# paving breaks up into black plates with glowing cracks; and the wall's own shimmer (map_barrier.gd). The rule given to
# Ted: anything that looks like an edge is one.
# Looks only: nothing here is solid (the wall stands just inside the brink). ash_day.gd draws the country beyond.
extends RefCounted

const Ash = preload("res://scripts/ash_day.gd")
const Graphics = preload("res://scripts/graphics.gd")
const AshRock = preload("res://scripts/ash_rock.gd")
const AshStone = preload("res://scripts/ash_stone.gd")
const FlameGrass = preload("res://scripts/flame_grass.gd")
const AshGround = preload("res://scripts/ash_ground.gd")

const BRINK := 0.3           # m the island goes on past the wall's face
const RIVER := 11.0          # m from the outline's middle distance to the far bank's (bays open into wide pools)
const NARROW := 6.5          # m: the river is nowhere narrower
const LAVA_Y := -0.35
const RIM := 7.0             # m of cracked ash along the brink (the first plates; whole from about half that)
const RIM_Y := 0.05          # just over a floor block laid on the ground, under the lava paths
const STEPS := 720           # pieces round (Low: STEPS_LOW)
const STEPS_LOW := 360


# The outline as the scenery sees it: a smooth line BRINK past the wall, and the far bank round it. By angle from the middle.
class Isle:
	var radii := PackedFloat32Array()
	var mid := 36.0                      # the outline's middle distance
	var banks := PackedFloat32Array()

	func _init(edge: RefCounted) -> void:
		mid = 0.0
		for p: Vector2 in edge.pts:
			radii.append(p.length() + BRINK)
			mid += (p.length() + BRINK) / edge.pts.size()
		# the far bank: a gentler line, and never too near
		var want := PackedFloat32Array()
		for i in 360:
			var a := TAU * i / 360.0
			var near := 0.0
			for k in range(-4, 5):
				near = maxf(near, r(a + deg_to_rad(k)))
			want.append(maxf(mid + RIVER + (r(a) - mid) * 0.2 + 0.8 * sin(7.0 * a + 0.6), near + NARROW))
		for i in 360:
			var s := 0.0
			for k in range(-2, 3):
				s += want[posmod(i + k, 360)] / 5.0
			banks.append(s)

	static func _on(t: PackedFloat32Array, a: float) -> float:
		var u := fposmod(a, TAU) / TAU * t.size()
		var i := int(u) % t.size()
		var n := t.size()
		return cubic_interpolate(t[i], t[(i + 1) % n], t[posmod(i - 1, n)], t[(i + 2) % n], u - floorf(u))

	func r(a: float) -> float:
		return _on(radii, a)

	func far(a: float) -> float:
		return _on(banks, a)

	# how much of a step outward is really a step away from the line (it runs aslant in the bays)
	static func _slant(t: PackedFloat32Array, a: float) -> float:
		var s := (_on(t, a + 0.01) - _on(t, a - 0.01)) / 0.02 / _on(t, a)
		return 1.0 / sqrt(1.0 + s * s)

	# The brink in the direction `a`, or `out` metres past it, square to it (so rims keep their width in the bays).
	func at(a: float, out := 0.0) -> Vector2:
		var p := Vector2.from_angle(a) * r(a)
		if out == 0.0:
			return p
		var t := Vector2.from_angle(a + 0.01) * r(a + 0.01) - Vector2.from_angle(a - 0.01) * r(a - 0.01)
		return p + Vector2(t.y, -t.x).normalized() * out

	func far_at(a: float, out := 0.0) -> Vector2:
		return Vector2.from_angle(a) * (far(a) + out)

	# Metres past the far bank (minus: this side of it).
	func past_far(x: float, z: float) -> float:
		var a := atan2(z, x)
		return (Vector2(x, z).length() - far(a)) * _slant(banks, a)

	# Both lines for the shaders, by angle: how far out (from `mid`) and how aslant.
	func texture() -> ImageTexture:
		var img := Image.create(1024, 1, false, Image.FORMAT_RGBAH)
		for i in 1024:
			var a := TAU * (i + 0.5) / 1024.0
			img.set_pixel(i, 0, Color(r(a) - mid, _slant(radii, a), far(a) - mid, _slant(banks, a)))
		return ImageTexture.create_from_image(img)


const OUTLINE := """
uniform sampler2D outline : filter_linear, repeat_enable;
uniform float outline_mid = 36.0;
vec4 lines(vec2 p) {
	return textureLod(outline, vec2(atan(p.y, p.x) / 6.2831853, 0.5), 0.0) + vec4(outline_mid, 0.0, outline_mid, 0.0);
}
float past(vec2 p) {
	vec2 o = lines(p).rg;
	return (length(p) - o.r) * o.g;
}
"""

# UV.x: once round the island. The noises that flow along it come round to where they began (n3r), so there is no seam.
const RIVER_SHADER := AshGround.MOLTEN + """
float n3r(vec3 p, float turn) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, turn);
	float x1 = mod(i.x + 1.0, turn);
	return mix(mix(mix(hv(vec3(x0, i.yz)), hv(vec3(x1, i.yz)), f.x), mix(hv(vec3(x0, i.y + 1.0, i.z)), hv(vec3(x1, i.y + 1.0, i.z)), f.x), f.y),
			mix(mix(hv(vec3(x0, i.y, i.z + 1.0)), hv(vec3(x1, i.y, i.z + 1.0)), f.x), mix(hv(vec3(x0, i.yz + 1.0)), hv(vec3(x1, i.yz + 1.0)), f.x), f.y), f.z);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	vec4 o = lines(p);
	float d = (length(p) - o.r) * o.g;
	float bank = min(d, (o.b - length(p)) * o.a);      // metres from the nearer bank
	float warp = n3(vec3(p * 0.3, 2.0)) * 2.2;
	float fl = n3r(vec3(UV.x * 52.0 - TIME * 0.065 + warp, d * 0.42 + warp, TIME * 0.04), 52.0) * 0.6
			+ n3r(vec3(UV.x * 160.0 - TIME * 0.2, d * 1.1 + warp, TIME * 0.06), 160.0) * 0.4;
	float px = length(fwidth(p));
	float heat;
	float crust;
	float lift;
	float light;
	molten(p * 0.62, px * 0.62, heat, crust, lift, light);
	// crusted over along the banks, in rafts out in the middle, running open between
	float by_bank = 1.0 - smoothstep(0.4, 4.2, bank + (n3(vec3(p * 0.45, 8.0)) - 0.5) * 3.4);
	float raft = smoothstep(0.52, 0.66, n3(vec3(p * 0.23, 12.0)) * 0.62 + (1.0 - fl) * 0.38);
	float skin = max(by_bank, raft);
	float streak = ln2(vec2(dot(p, vec2(0.8, 0.6)), dot(p, vec2(-0.6, 0.8))) * vec2(1.1, 3.4) + fl * 5.0 + vec2(TIME * 0.05, 0.0), 41);
	float run = 0.38 + 0.40 * smoothstep(0.38, 0.84, fl) - 0.16 * smoothstep(0.52, 0.25, fl) + (light - 0.5) * 0.12 + (streak - 0.5) * 0.24;
	heat = mix(run, heat, skin);
	crust *= skin;
	ALBEDO = vec3(0.03, 0.023, 0.021) * (0.4 + light) * crust;
	EMISSION = heat_color(heat);
	vec3 gn = texture(grain, p * 0.34).rgb - 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(gn.x * crust, 1.0, gn.y * crust)), 0.0)).xyz);
	ROUGHNESS = 1.0;
	FOG = mist(length(VERTEX) * 0.45, wp.y);
}
"""

# The island's last metres: black ash plates with glowing cracks, more of them and hotter toward the brink.
const RIM_SHADER := AshGround.MOLTEN + """
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	float px = length(fwidth(p));
	vec2 q = p * 0.95 + (vec2(n3(vec3(p * 0.5, 4.0)), n3(vec3(p * 0.5, 9.0))) - 0.5) * 0.9;
	vec2 i0 = floor(q);
	vec2 f0 = fract(q);
	float d1 = 9.0;
	float d2 = 9.0;
	vec2 best = vec2(0.0);
	vec2 mid = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = vec2(hv(vec3(i0 + g, 1.0)), hv(vec3(i0 + g, 2.0))) * 0.8 + 0.1;
			float dd = length(g + o - f0);
			if (dd < d1) { d2 = d1; d1 = dd; best = i0 + g; mid = g + o - f0; } else if (dd < d2) { d2 = dd; }
		}
	}
	// (a whole plate is there or not, by where its middle is)
	if (hv(vec3(best, 8.0)) > smoothstep(-6.2, -3.0, past(p + mid / 0.95))) {
		discard;
	}
	float near = smoothstep(-5.5, -0.3, past(p));
	float e = d2 - d1;
	float wide = mix(0.03, 0.2, near * near);
	float crack = 1.0 - smoothstep(wide * 0.5, wide + px * 0.8, e);
	vec3 g1 = texture(grain, p * 0.23 + hv(vec3(best, 6.0))).rgb - 0.5;
	vec4 g2 = texture(grain, p * 0.83) - 0.5;
	crack = 1.0 - smoothstep(wide * 0.5, wide + px * 0.8, e + g2.a * 0.10 + g1.b * 0.05);
	vec3 c = mix(vec3(0.27, 0.24, 0.235), vec3(0.17, 0.14, 0.135), near) * (0.75 + 0.5 * hv(vec3(best, 5.0)));
	c *= clamp(1.0 + g1.b * 1.3 + g2.b * 1.0, 0.3, 1.8);
	c = mix(c, c * 0.45, 1.0 - smoothstep(0.0, wide * 2.0 + 0.10, e));                 // (scorched along its edges)
	float heat = crack * mix(0.18, 0.86, near) * (0.75 + 0.5 * n3(vec3(p * 1.7, TIME * 0.12))) * mix(1.0, 0.7 + 0.45 * smoothstep(wide, 0.0, e), near);
	heat = max(heat, 0.34 * near * smoothstep(-0.18, -0.34, g2.a) * (1.0 - crack));     // (finer cracks across the plates)
	float halo = (1.0 - smoothstep(0.0, wide * 2.2 + 0.05, e)) * near * 0.05;
	vec3 wn = normalize(vec3((g1.x + g2.x) * 0.9, 1.0, (g1.y + g2.y) * 0.9));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ALBEDO = lin(c) * (1.0 - crack);
	EMISSION = heat_color(heat) + vec3(1.0, 0.2, 0.03) * halo * (1.0 - crack);
	ROUGHNESS = 1.0;
	FOG = mist(length(VERTEX), wp.y);
}
"""


# A band along the brink from `o0` to `o1` metres past it, at heights y0 and y1.
static func _ring(g: Ash.Geo, isle: Isle, o0: float, o1: float, y0: float, y1: float, up: bool, steps: int) -> void:
	var col := Color("3a302c")
	for i in steps:
		var p0 := isle.at(TAU * i / steps, o0)
		var p1 := isle.at(TAU * (i + 1) / steps, o0)
		var q0 := isle.at(TAU * i / steps, o1)
		var q1 := isle.at(TAU * (i + 1) / steps, o1)
		var n := Vector3.UP if up else Vector3(p0.x, 0, p0.y)
		g.tri(Vector3(p0.x, y0, p0.y), Vector3(p1.x, y0, p1.y), Vector3(q1.x, y1, q1.y), n, col)
		g.tri(Vector3(p0.x, y0, p0.y), Vector3(q1.x, y1, q1.y), Vector3(q0.x, y1, q0.y), n, col)


static func build(n: Node3D, isle: Isle, s: int, land: Ash.Land, ground: Color, low: bool, haze, B) -> void:
	var steps := STEPS_LOW if low else STEPS
	var lines := isle.texture()
	# the map's own bare floor, out to the brink (its collision is main's)
	var g := Ash.Geo.new()
	for i in 180:
		var p := isle.at(TAU * i / 180.0)
		var q := isle.at(TAU * (i + 1) / 180.0)
		g.tri(Vector3.ZERO, Vector3(p.x, 0, p.y), Vector3(q.x, 0, q.y), Vector3.UP, Color.WHITE)
	g.node(n, "IsleFloor", Ash.floor_mat(ground))
	g = Ash.Geo.new()
	for i in steps:
		var u := TAU * i / steps
		var v := TAU * (i + 1) / steps
		var c0 := Vector2.from_angle(u) * (isle.r(u) - 1.2)
		var c1 := Vector2.from_angle(v) * (isle.r(v) - 1.2)
		var f0 := isle.far_at(u, 3.0)
		var f1 := isle.far_at(v, 3.0)
		var u0 := Vector2(float(i) / steps, 0)
		var u1 := Vector2(float(i + 1) / steps, 0)
		g.tri(Vector3(c0.x, LAVA_Y, c0.y), Vector3(c1.x, LAVA_Y, c1.y), Vector3(f1.x, LAVA_Y, f1.y), Vector3.UP, Color.WHITE, u0, u1, u1)
		g.tri(Vector3(c0.x, LAVA_Y, c0.y), Vector3(f1.x, LAVA_Y, f1.y), Vector3(f0.x, LAVA_Y, f0.y), Vector3.UP, Color.WHITE, u0, u1, u0)
	var river := Ash._mat("isle_river", OUTLINE + RIVER_SHADER, haze, Ash.HAZE_FLAME, ", shadows_disabled")
	river.set_shader_parameter("outline", lines)
	river.set_shader_parameter("outline_mid", isle.mid)
	g.node(n, "River", river)
	g = Ash.Geo.new()
	_ring(g, isle, -RIM, 0.05, RIM_Y, RIM_Y, true, steps)
	var rim := Ash._mat("isle_rim", OUTLINE + RIM_SHADER, haze, Ash.HAZE_K)
	rim.set_shader_parameter("outline", lines)
	rim.set_shader_parameter("outline_mid", isle.mid)
	g.node(n, "Rim", rim)
	_banks(n, isle, s, land, low, haze, steps)
	_grass(n, isle, s, low, haze, B)


# The island's own side with broken rock along it, its feet in the lava; the far cliff; rocks in the river. All of it but the
# wall under the brink is the map's own stone (ash_rock.gd), so it's as fine as what stands on the island; the engine swaps
# to its plainer versions as it gets smaller on screen.
static func _banks(n: Node3D, isle: Isle, s: int, land: Ash.Land, low: bool, haze, steps: int) -> void:
	var g := Ash.Geo.new()
	_ring(g, isle, 0.0, 0.0, RIM_Y, -1.4, false, steps)
	g.node(n, "Banks", Ash._mat("rock", Ash.ROCK_SHADER, haze, Ash.HAZE_K, ", cull_disabled"))
	var rocks := Node3D.new()
	rocks.name = "Rocks"
	n.add_child(rocks)
	var rng := Ash._dice(s + 1700)
	var a := 0.0
	while a < TAU:      # (no two alike: other rocks, sunk and tipped each its own way)
		var dice := rng.randf()
		var kind := "slab_mound_small" if dice < 0.4 else ("slab_mound_large" if dice < 0.75 else ("slab_ledge_low" if dice < 0.92 else "stone_pillar_leaning"))
		var w := rng.randf_range(0.55, 1.0) if kind == "slab_mound_small" else rng.randf_range(0.26, 0.46)
		var turn := Basis.from_euler(Vector3(rng.randf_range(-0.32, 0.32), rng.randf() * TAU, rng.randf_range(-0.32, 0.32)))
		if kind == "stone_pillar_leaning":      # (a fallen stack, lying along the brink)
			turn = Basis(Vector3.UP, -a + rng.randf_range(-0.3, 0.3)) * Basis(Vector3.RIGHT, PI * 0.5 + rng.randf_range(-0.14, 0.14)) * Basis(Vector3.UP, rng.randf() * TAU)
		var bs := turn.scaled_local(Vector3(w, w * rng.randf_range(0.8, 1.1), w))
		var box := _reach(kind, bs)
		var out := rng.randf_range(0.0, 0.3) if rng.randf() < 0.7 else rng.randf_range(0.6, 1.3)
		var half := minf(maxf(box.size.x, box.size.z) * 0.5, 1.7)
		var o := isle.at(a, half - BRINK + out)   # (they stand off the brink: nothing for feet to sink into)
		var top := rng.randf_range(-0.08, 0.11) if out < 0.5 else rng.randf_range(0.0, 0.4)
		_put(rocks, kind, low, _clear(isle, a, kind, bs, Vector3(o.x, top - box.end.y, o.y)), bs)
		a += half * 2.0 * rng.randf_range(0.5, 0.95) / isle.r(a)
	# the far bank: a broken cliff, higher and lower along its run
	a = 0.0
	while a < TAU:
		var top := land.bank(a) + rng.randf_range(-0.15, 0.2)
		var kind: String = "slab_ledge_low" if top < 1.0 else ("slab_ledge_mid" if top < 2.0 else "slab_ledge_high")
		if rng.randf() < 0.3:
			kind = "slab_mound_large"
			top += 0.25
		var sz: Vector3 = AshStone.SIZES[kind]
		var grow := rng.randf_range(1.0, 1.4)
		var on_end := rng.randf() < 0.25      # (its short side to the lava)
		var o := isle.far_at(a)
		var out := o.normalized()
		var c := o + out * ((sz.x if on_end else sz.z) * 0.5 * grow - rng.randf_range(0.2, 1.3))
		var face := atan2(out.x, out.y) + (PI if rng.randf() < 0.5 else 0.0) + (PI * 0.5 if on_end else 0.0) + rng.randf_range(-0.3, 0.3)
		_put(rocks, kind, low, Vector3(c.x, -0.75, c.y), _turned(face, Vector3(grow, (top + 0.75) / sz.y, grow), rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05)))
		if rng.randf() < 0.5:      # what fell off it, half sunk in the lava
			var f := isle.far_at(a + rng.randf_range(-0.03, 0.03), -rng.randf_range(0.0, 0.9))
			var w := rng.randf_range(0.8, 1.5)
			_put(rocks, "slab_mound_small", low, Vector3(f.x, LAVA_Y - 0.25 * w, f.y), _turned(rng.randf() * TAU, Vector3(w, w * rng.randf_range(0.9, 1.5), w), rng.randf_range(-0.2, 0.2), rng.randf_range(-0.2, 0.2)))
		a += (sz.z if on_end else sz.x) * grow * rng.randf_range(0.5, 0.74) / isle.far(a)
	for q: Array in _stacks(isle, rng):
		var o := Vector2.from_angle(q[0]) * (isle.r(q[0]) + float(q[1]))
		var up: float = float(q[2]) + 0.8
		var pillar := float(q[2]) > 1.75
		var kind := "stone_pillar_leaning" if pillar else "slab_mound_small"
		var tall: float = up / float(AshStone.SIZES[kind].y)
		var w: float = tall * rng.randf_range(1.3, 1.7) if pillar else rng.randf_range(0.8, 1.1)
		_put(rocks, kind, low, Vector3(o.x, -0.8, o.y), _turned(rng.randf() * TAU, Vector3(w, tall, w)))
		if pillar:
			_put(rocks, "slab_mound_small", low, Vector3(o.x, LAVA_Y - 0.25, o.y), _turned(rng.randf() * TAU, Vector3(0.9, 0.8, 0.9) * w * 1.3))


# The box a rock fills once it's turned and tipped (by its plainest version's own points, not by its box's corners).
static func _reach(kind: String, bs: Basis) -> AABB:
	var pts: PackedVector3Array = AshRock.plain(kind).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var box := AABB(bs * pts[0], Vector3.ZERO)
	for v in pts:
		box = box.expand(bs * v)
	return box


# Where a rock of the brink goes so that nothing of it above the ground lies on the play area: `at`, or as far out as it takes.
static func _clear(isle: Isle, a: float, kind: String, bs: Basis, at: Vector3) -> Vector3:
	var off := isle.at(a, 1.0) - isle.at(a)
	var tops := PackedVector3Array()
	for v in AshRock.plain(kind).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var w: Vector3 = bs * v + at
		if w.y > 0.07:
			tops.append(w)
	for go in 4:
		var short := 0.0
		for w in tops:
			var p := Vector2(w.x, w.z)
			short = maxf(short, isle.r(p.angle()) - BRINK + 0.05 - p.length())
		if short <= 0.0:
			break
		var step := Vector3(off.x, 0, off.y) * short
		at += step
		for i in tops.size():
			tops[i] += step
	return at


static func _turned(turn: float, grow: Vector3, tip_x := 0.0, tip_z := 0.0) -> Basis:
	return Basis.from_euler(Vector3(tip_x, turn, tip_z)).scaled_local(grow)


static func _put(rocks: Node3D, kind: String, low: bool, at: Vector3, bs: Basis) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = AshRock.mesh(kind)
	mi.material_override = AshRock.material(kind, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.lod_bias = 0.3 if low else 0.6
	mi.transform = Transform3D(bs, at)
	rocks.add_child(mi)


# Rocks standing in the river: a tall one off each bay with a small one or two beside it, and a middling one every so often
# between. [angle, metres past the brink, height]
static func _stacks(isle: Isle, rng: RandomNumberGenerator) -> Array:
	var out := []
	for i in 180:   # (a bay: nowhere within 24 degrees comes nearer the middle)
		var a := TAU * i / 180.0
		var deep := isle.mid - isle.r(a)
		var least := true
		for k in range(-12, 13):
			least = least and (k == 0 or isle.r(a) < isle.r(a + TAU * k / 180.0) + (0.0 if k < 0 else 0.0001))
		if not least or deep < 2.5:
			continue
		out.append([a, 6.2, clampf(1.6 + deep * 0.2, 2.0, 4.0)])
		if deep > 6.0:
			out.append([a + deg_to_rad(rng.randf_range(5.5, 7.5)), rng.randf_range(4.0, 4.7), rng.randf_range(1.3, 1.7)])
			if rng.randf() < 0.5:
				out.append([a - deg_to_rad(rng.randf_range(6.5, 8.5)), 6.8, rng.randf_range(1.7, 2.2)])
	for i in 11:
		var a := TAU * (i + rng.randf_range(0.2, 0.8)) / 11.0
		if out.all(func(q: Array) -> bool: return absf(angle_difference(float(q[0]), a)) > deg_to_rad(16.0)):
			out.append([a, 6.5, rng.randf_range(1.8, 3.0)])
	for q: Array in out:
		q[1] = minf(q[1], (isle.far(q[0]) - isle.r(q[0])) * 0.68)
	return out


# Flame-grass in stands along both banks: the map's own (flame_grass.gd), grown taller across the river, each on its own
# char.
static func _grass(n: Node3D, isle: Isle, s: int, low: bool, _haze, B) -> void:
	var rng := Ash._dice(s + 1800)
	var all := Node3D.new()
	all.name = "BankGrass"
	n.add_child(all)
	var clump: FastNoiseLite = B._noise(s + 71, 0.07, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 2)
	var size: Vector3 = AshStone.SIZES["flame_grass_strip"]
	for far: bool in [true, false]:
		var a := 0.0
		while a < TAU:
			var o := isle.far_at(a, -rng.randf_range(0.35, 1.5)) if far else isle.at(a, rng.randf_range(-0.9, -0.55))
			var v := clump.get_noise_2d(o.x, o.y)
			var wide := rng.randf_range(1.2, 1.6) if far else rng.randf_range(0.9, 1.15)
			a += size.x * wide * rng.randf_range(0.34, 0.62) * (1.0 if far else 1.7) / o.length()
			if v < (-0.02 if far else 0.08):   # (thinner and lower on the island's side: the lava shows over it from a way off)
				continue
			var tall := (1.7 + 1.5 * smoothstep(0.0, 0.4, v)) * rng.randf_range(0.8, 1.15) if far else rng.randf_range(0.9, 1.3)
			var turn := atan2(o.x, o.y) + rng.randf_range(-0.25, 0.25) + (PI if rng.randf() < 0.5 else 0.0)
			for part: String in ["Blades", "Mat"]:
				var mi := MeshInstance3D.new()
				mi.mesh = FlameGrass.mesh(part, true, size)
				mi.material_override = FlameGrass.material(part)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.lod_bias = 0.4 if low else 0.8
				mi.extra_cull_margin = 0.3
				mi.transform = Transform3D(Basis(Vector3.UP, turn).scaled_local(Vector3(wide, tall if part == "Blades" else 1.0, wide)), Vector3(o.x, LAVA_Y + 0.03 if far else RIM_Y + 0.002, o.y))
				all.add_child(mi)
