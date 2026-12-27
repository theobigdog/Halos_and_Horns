# Portals (Ted, Nov 28: "little teleportation portals... where we can set where the portals go, how big they
# are, whether they are uni- or bi-directional, what color the portal itself is, what angle the portal is").
# A map piece of type "portal":
#   pos, rot     where its middle is and how it is turned (any angle: upright, lying flat, tilted)
#   radius       0.5 to 4 m
#   color        the colour of its swirl
#   channel      1 to 50: portals on the same channel are linked
#   way          0 both ways, 1 entrance only, 2 exit only
# Where one leads: to the next portal on its channel (in the map's order, going round) that can be come out of.
# So two on a channel swap with each other, three or more pass you round, and an entrance with an exit-only
# partner is one-way.
# Walk (fall, fly, roll) into the disc and you come out of the other one the same way round: in through the
# front, out of the front; your speed turned to match, and at least a shove so you clear it. You can't go back
# in until you have stepped out of it. Anyone can use them, disguised or not; everyone hears it.
# The game is moved by each player's own machine and checked by the host, so the host is told the portals too:
# a jump from beside an entrance to beside its exit is not a speed hack (net_game.gd asks jump_ok()).
extends RefCounted

const Unstick = preload("res://scripts/unstick.gd")

const MIN_RADIUS := 0.5
const MAX_RADIUS := 4.0
const WAYS := ["Both ways", "Entrance only", "Exit only"]
const DEPTH := 0.38          # how near the disc's plane some part of you must be to go through
const COOLDOWN := 0.35       # s before any portal takes you again (and you must have stepped out of the last)
const PUSH := 3.5            # m/s out of the exit at least
# a channel's own colour, until someone picks another
const CHANNEL_COLORS := ["#8a5cff", "#ff8a2a", "#2ad4ff", "#ff4f8b", "#5cff7a", "#ffe14a", "#ff5c5c", "#4a7dff"]

const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_opaque;
uniform vec4 tint : source_color = vec4(0.54, 0.36, 1.0, 1.0);
uniform float way = 0.0;      // 0 both ways, 1 entrance, 2 exit
uniform float dead = 0.0;     // 1: leads nowhere (no partner)
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	// an entrance winds inward, an exit unwinds; a dead one barely stirs
	float dir = way > 1.5 ? -1.0 : 1.0;
	float speed = mix(1.0, 0.12, dead);
	float t = TIME * speed * dir;
	float arms = sin(a * 3.0 + r * 9.0 - t * 3.0) * 0.5 + 0.5;
	float fine = noise(vec2(a * 4.0 + t, r * 7.0 - t * 1.6));
	float swirl = mix(arms, fine, 0.45);
	float core = smoothstep(0.55, 0.0, r);
	float rim = smoothstep(0.82, 0.97, r) * smoothstep(1.0, 0.97, r);
	vec3 deep = tint.rgb * 0.16;
	vec3 col = mix(deep, tint.rgb, swirl * (0.55 + 0.45 * (1.0 - r)));
	col = mix(col, vec3(1.0), core * 0.55 + rim * 0.5);
	col = mix(col, vec3(dot(col, vec3(0.33))) * 0.5, dead * 0.8);
	ALBEDO = col;
	EMISSION = col * (0.6 + rim);
	ALPHA = smoothstep(1.0, 0.94, r) * mix(0.92, 0.6, dead);
}
"""

static var _shader: Shader
static var _mats := {}
static var _sound: AudioStreamWAV


static func default_color(channel: int) -> String:
	return CHANNEL_COLORS[(maxi(channel, 1) - 1) % CHANNEL_COLORS.size()]


static func _material(color: Color, way: int, dead: bool) -> ShaderMaterial:
	var key := "%s|%d|%s" % [color.to_html(false), way, dead]
	if not _mats.has(key):
		if _shader == null:
			_shader = load("res://scripts/shader_ahead.gd").of(SHADER)
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("tint", color)
		m.set_shader_parameter("way", float(way))
		m.set_shader_parameter("dead", 1.0 if dead else 0.0)
		_mats[key] = m
	return _mats[key]


# The portal's look, its middle on the origin, its disc facing +z and -z. `dead`: it leads nowhere (greyed).
static func make(p: Dictionary, dead := false) -> Node3D:
	var root := Node3D.new()
	root.name = "Portal"
	var r := clampf(float(p.get("radius", 1.2)), MIN_RADIUS, MAX_RADIUS)
	var color := Color(str(p.get("color", default_color(int(p.get("channel", 1))))))
	var way := clampi(int(p.get("way", 0)), 0, 2)
	var disc := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * r * 2.0
	disc.mesh = q
	disc.name = "Disc"
	disc.material_override = _material(color, way, dead)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(disc)
	# a dark stone ring round it, with four studs in the portal's colour
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = r * 0.97
	torus.outer_radius = r * 0.97 + maxf(0.07, r * 0.09)
	torus.rings = clampi(int(r * 22.0), 20, 56)
	torus.ring_segments = 8
	ring.mesh = torus
	ring.rotation.x = PI * 0.5
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.2, 0.2, 0.24)
	stone.roughness = 0.8
	ring.material_override = stone
	root.add_child(ring)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = color
	glow.emission_enabled = true
	glow.emission = color
	glow.emission_energy_multiplier = 0.2 if dead else 1.6
	for k in 4:
		var stud := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = maxf(0.05, r * 0.06)
		sm.height = sm.radius * 2.0
		sm.radial_segments = 10
		sm.rings = 5
		stud.mesh = sm
		stud.material_override = glow
		var a := PI * 0.25 + PI * 0.5 * k
		stud.position = Vector3(cos(a), sin(a), 0.0) * (r * 0.97 + maxf(0.035, r * 0.045))
		stud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(stud)
	if not dead:
		var l := OmniLight3D.new()
		l.light_color = color
		l.light_energy = 0.7
		l.omni_range = r * 2.5 + 1.0
		l.shadow_enabled = false
		root.add_child(l)
	return root


# Every portal in these map pieces, linked up: [{xf: Transform3D, r, way, channel, color, to: index or -1}, ...].
# The same on every machine, since it only depends on the map.
static func from_pieces(pieces: Array) -> Array:
	var out := []
	for p in pieces:
		if p.get("type", "") != "portal":
			continue
		var rot: Array = p.get("rot", [0, 0, 0])
		var basis := Basis.from_euler(Vector3(deg_to_rad(float(rot[0])), deg_to_rad(float(rot[1])), deg_to_rad(float(rot[2]))))
		var pos: Array = p["pos"]
		out.append({"xf": Transform3D(basis, Vector3(float(pos[0]), float(pos[1]), float(pos[2]))), "r": clampf(float(p.get("radius", 1.2)), MIN_RADIUS, MAX_RADIUS),
				"way": clampi(int(p.get("way", 0)), 0, 2), "channel": int(p.get("channel", 1)), "color": str(p.get("color", default_color(int(p.get("channel", 1))))), "to": -1})
	for i in out.size():
		if out[i]["way"] == 2:
			continue   # exit only: nothing goes in
		for step in range(1, out.size()):
			var j := (i + step) % out.size()
			if out[j]["channel"] == out[i]["channel"] and out[j]["way"] != 1:
				out[i]["to"] = j
				break
	return out


# How much further than a person a body of this collision shape reaches sideways (0 for anything slim).
static func wider(shape: Shape3D) -> float:
	var reach := 0.3
	if shape is BoxShape3D:
		var sz: Vector3 = (shape as BoxShape3D).size
		reach = 0.5 * Vector2(sz.x, sz.z).length()
	elif shape is CylinderShape3D:
		reach = (shape as CylinderShape3D).radius
	elif shape is CapsuleShape3D:
		reach = (shape as CapsuleShape3D).radius
	elif shape is SphereShape3D:
		reach = (shape as SphereShape3D).radius
	return clampf(reach - 0.3, 0.0, 1.5)


# Is a body standing at `feet`, `height` tall, in the mouth of this portal? Returns which side of it the body is
# on (+1 its front, -1 its back), or 0 if it isn't in it.
# `wide`: how much fatter the body is than a person (see wider()). A portal set on a wall is only as near as a
# body's own girth lets its middle come: a barrel's middle stays 45 cm off a wall, further than DEPTH, so the
# chapel's portal never took a barrel (Sara, Nov 29).
static func side_in(portal: Dictionary, feet: Vector3, height: float, wide := 0.0) -> int:
	var inv: Transform3D = (portal["xf"] as Transform3D).affine_inverse()
	var best := 0
	var nearest := INF
	for k in 3:
		var local := inv * (feet + Vector3.UP * (0.1 + (height - 0.1) * k * 0.5))
		if Vector2(local.x, local.y).length() <= float(portal["r"]) + wide and absf(local.z) < DEPTH + wide and absf(local.z) < nearest:
			nearest = absf(local.z)
			best = 1 if local.z >= 0.0 else -1
	return best


# Clear of it (so it will take you again)?
static func clear_of(portal: Dictionary, feet: Vector3, height: float, wide := 0.0) -> bool:
	var inv: Transform3D = (portal["xf"] as Transform3D).affine_inverse()
	for k in 3:
		var local := inv * (feet + Vector3.UP * (0.1 + (height - 0.1) * k * 0.5))
		if Vector2(local.x, local.y).length() <= float(portal["r"]) + 0.3 + wide and absf(local.z) < DEPTH + 0.35 + wide:
			return false
	return true


# Going in through `from` on this side, where and how you come out of `to`:
# {feet: Vector3, velocity: Vector3, facing: Vector3 (which way you now look, flat; ZERO: keep it)}.
static func through(from: Dictionary, to: Dictionary, side: int, height: float, velocity: Vector3, facing: Vector3, wide := 0.0) -> Dictionary:
	var a: Basis = (from["xf"] as Transform3D).basis.orthonormalized()
	var b: Basis = (to["xf"] as Transform3D).basis.orthonormalized()
	# (turned half round the portal's own upright: in through a front, out of a front)
	var turn := func(v: Vector3) -> Vector3:
		var l := a.inverse() * v
		return b * Vector3(-l.x, l.y, -l.z)
	var out_dir: Vector3 = b.z * float(side)
	var v: Vector3 = turn.call(velocity)
	var along := v.dot(out_dir)
	if along < PUSH:
		v += out_dir * (PUSH - along)
	# far enough out that no part of you is still in the disc's reach, whichever way it faces
	var centre: Vector3 = (to["xf"] as Transform3D).origin + out_dir * (DEPTH + 0.4 + wide + height * 0.5 * absf(out_dir.y) + 0.35 * (1.0 - absf(out_dir.y)))
	var f: Vector3 = turn.call(facing)
	f.y = 0.0
	return {"feet": centre - Vector3.UP * height * 0.5, "velocity": v, "facing": f.normalized() if f.length() > 0.2 else Vector3.ZERO}


# Room at the other side (Ted, Dec 17: a portal "clipped me into the blacksmith building (which has no
# entrance/exit) and I was just stuck there"). The spot through() picks is only the disc's middle pushed out in
# front: a portal set close to a building's wall (or a big disguise coming out of a small one) put you through the
# wall, into the closed room behind it. So the spot must take the body's own shape clear of everything solid, with
# nothing solid between the disc and it (the wall the spot is behind). If it doesn't, the nearest spot round about
# that does, in front of the disc and within what the host's speed check allows (jump_ok); null if none, and the
# trip is refused. Everyone gets the same rule, disguised or not: only their own shape decides.
const EXIT_SEARCH := [0.3, 0.6, 0.9, 1.2, 1.6, 2.0, 2.5, 3.0]   # m round the first spot, nearest first


# `rel`: where the body's collision shape sits relative to its feet, turned as it will come out; `height`: its height.
static func clear_exit(space: PhysicsDirectSpaceState3D, to: Dictionary, side: int, feet: Vector3, shape: Shape3D, rel: Transform3D,
		height: float, skip: Array = []):
	var xf: Transform3D = to["xf"]
	var out_dir: Vector3 = xf.basis.orthonormalized().z * float(side)
	var r := float(to["r"])
	# (lines from the disc's face: its middle and four points half way out, in case part of it is in a wall)
	var face := [xf.origin + out_dir * 0.05]
	for k in 4:
		var a := k * TAU / 4.0
		face.append(xf.origin + xf.basis.orthonormalized() * (Vector3(cos(a), sin(a), 0.0) * r * 0.5) + out_dir * 0.05)
	var ok := func(f: Vector3) -> bool:
		var middle := f + Vector3.UP * height * 0.5
		if (middle - xf.origin).dot(out_dir) < 0.05 or middle.distance_to(xf.origin) > r + 3.8:
			return false   # (behind the disc, or further than the host's speed check allows)
		if not Unstick.fits(space, shape, rel, f, skip):
			return false
		for p: Vector3 in face:
			if Unstick.clear_line(space, p, middle, skip):
				return true
		return false
	if ok.call(feet):
		return feet
	var dirs := []
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for z in [-1, 0, 1]:
				if x != 0 or y != 0 or z != 0:
					dirs.append(Vector3(x, y, z).normalized())
	for d: float in EXIT_SEARCH:
		for v: Vector3 in dirs:
			if ok.call(feet + v * d):
				return feet + v * d
	return null


# Host: could a player honestly have got from a to b in one step by a portal?
static func jump_ok(portals: Array, a: Vector3, b: Vector3) -> bool:
	for p in portals:
		if int(p["to"]) < 0:
			continue
		var q: Dictionary = portals[int(p["to"])]
		if a.distance_to((p["xf"] as Transform3D).origin) < float(p["r"]) + 3.0 and b.distance_to((q["xf"] as Transform3D).origin) < float(q["r"]) + 4.0:
			return true
	return false


# The sound of going through: a quick rising whoosh with a glassy ring on the end. Made once.
static func sound() -> AudioStreamWAV:
	if _sound == null:
		var rate := 22050
		var n := int(rate * 0.55)
		var data := PackedByteArray()
		data.resize(n * 2)
		var rng := RandomNumberGenerator.new()
		rng.seed = 8086
		var lp := 0.0
		var phase := 0.0
		for i in n:
			var t := float(i) / rate
			var k := t / 0.55
			lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.06 + 0.5 * k)
			phase += TAU * lerpf(180.0, 900.0, k * k) / rate
			var v := lp * 0.5 * sin(PI * k) + sin(phase) * 0.22 * sin(PI * k) + sin(TAU * 1760.0 * t) * 0.12 * exp(-maxf(t - 0.3, 0.0) * 14.0) * float(t > 0.3)
			data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 30000.0))
		_sound = AudioStreamWAV.new()
		_sound.format = AudioStreamWAV.FORMAT_16_BITS
		_sound.mix_rate = rate
		_sound.data = data
	return _sound
