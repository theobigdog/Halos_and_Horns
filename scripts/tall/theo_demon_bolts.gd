# The Griefer's lightning (theo_demon.gd): thin jagged green bolts crawling round his forearms, over his cuffs and fists.
# Calm on purpose (nothing may flash or strobe): each bolt is a fixed jagged line (laid out once from a fixed-seed
# RandomNumberGenerator, so it is the same on every screen) that the shader GROWS along its length over a second or two,
# holds, then draws back from its root, and rests a while before the next; its brightness never changes, only how much of
# it is drawn, and each bolt keeps its own slow clock (6.5-10.5 s a cycle), so there are always a few out, never all at
# once. A fork grows from its bolt once the bolt has reached it. The bolts sway a hair (well under 1 Hz).
# Skinned to his arms with the body's own weights, so they ride his forearms and hands. Unshaded, a hot pale core
# fading to green at the edge; no blending (no sorting trouble).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")

const R := 0.0024            # a bolt's radius (metres, model space)
const SIDES := 3
const PER_ARM := 3           # bolts round each forearm (plus the fist's)

static var _cache := {}


static func add(sk: Skeleton3D) -> void:
	K.put(sk, "TheoDemon_Bolts", mesh(), material())


static func mesh() -> ArrayMesh:
	if _cache.has("m"):
		return _cache["m"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 61917
	var b := K.Bag.new()
	b.use(M.rule())
	var n_bolts := PER_ARM * 2 + 4
	var id := 0
	for side: float in [-1.0, 1.0]:
		# spirals round the forearm, over the sleeve and out over the cuff, elbow to wrist (or the other way)
		for k in PER_ARM:
			var x0 := rng.randf_range(0.66, 0.74)
			var x1 := rng.randf_range(0.9, 0.99)
			if k % 2 == 1:
				var t := x0
				x0 = x1
				x1 = t
			var ph0 := rng.randf() * TAU
			var turns := rng.randf_range(0.5, 0.9) * (1.0 if rng.randf() < 0.5 else -1.0)
			var pts := []
			var n := 13
			for i in n:
				var t := float(i) / (n - 1)
				var x := lerpf(x0, x1, t)
				var ph := ph0 + TAU * turns * t + rng.randf_range(-0.22, 0.22)
				pts.append(M.arm_point(side, x, ph, lerpf(0.03, 0.058, smoothstep(0.8, 0.86, x)) + rng.randf_range(-0.004, 0.007)))
			_bolt(b, rng, pts, (id + 0.5) / n_bolts, side)
			id += 1
		# over the fist: two arcs from the wrist over the back of the hand to the knuckles
		for k in 2:
			var z := rng.randf_range(-0.02, 0.02) + (0.018 if k == 0 else -0.018)
			var pts := []
			var n := 9
			for i in n:
				var t := float(i) / (n - 1)
				var x := lerpf(0.96, 1.13, t)
				var up := 0.028 + 0.022 * sin(PI * t) + rng.randf_range(-0.004, 0.004)
				pts.append(Vector3(x * side, M.ARM_Y + up, z + rng.randf_range(-0.008, 0.008)))
			_bolt(b, rng, pts, (id + 0.5) / n_bolts, side)
			id += 1
	_cache["m"] = b.commit()
	return _cache["m"]


# One bolt through `pts` (already jagged), plus a fork or two; COLOR.r its clock (0..1), UV2.x how far along (the
# fork's carries on from where it leaves).
static func _bolt(b, rng: RandomNumberGenerator, pts: Array, clock: float, side: float) -> void:
	_tube(b, pts, clock, 0.0, 1.0, 1.0)
	var forks := 1 + int(rng.randf() < 0.6)
	for f in forks:
		var i0 := rng.randi_range(2, pts.size() - 4)
		var t0 := float(i0) / (pts.size() - 1)
		var a: Vector3 = pts[i0]
		var dir: Vector3 = ((pts[i0 + 1] as Vector3) - a).normalized()
		var out := Vector3(a.x - M.arm_center(side, absf(a.x)).x, a.y - M.ARM_Y, a.z).normalized()
		var fp := [a]
		var p := a
		for k in 4:
			p += (dir * 0.5 + out * 0.8 + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.6, 0.6), rng.randf_range(-0.6, 0.6))).normalized() * 0.011
			fp.append(p)
		_tube(b, fp, clock, t0, t0 + 0.25, 0.7)


static func _tube(b, pts: Array, clock: float, t0: float, t1: float, thick: float) -> void:
	var fr: Array = K.frames(pts, Vector3.UP)
	var rings := []
	var u2 := []
	for i in pts.size():
		var t := float(i) / (pts.size() - 1)
		var r := R * thick * (1.0 - 0.6 * t)
		var ring := []
		for j in SIDES:
			var a := TAU * (j + 0.5) / SIDES
			ring.append((pts[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * r)
		rings.append(ring)
		u2.append(Vector2(lerpf(t0, t1, t), 0.0))
	b.group()
	b.paint(Color(clock, 0, 0, 1), 0.0)
	b.tube(rings, false, u2)


static func material() -> ShaderMaterial:
	return K.material("theo_demon_bolts", SHADER)


const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying float clock;
varying float along;
varying float edge;
void vertex() {
	clock = COLOR.r;
	along = UV2.x;
	// a hair of sway, slow (0.3-0.6 Hz), never a jump
	float s = TIME * (1.9 + 1.7 * clock) + along * 9.0 + clock * 40.0;
	VERTEX += NORMAL * 0.0006 * sin(s) + vec3(0.0, 0.0012 * sin(s * 0.7 + 1.3), 0.0);
	edge = 0.0;
}
void fragment() {
	// each bolt's clock: grow along it (1.6 s), hold (2.2 s), draw back from the root (1.6 s), rest
	float per = 6.5 + 4.0 * fract(clock * 7.31);
	float t = mod(TIME + clock * 37.0, per);
	float grow = smoothstep(0.0, 1.6, t);
	float back = smoothstep(3.8, 5.4, t);
	float head = grow * 1.3;               // forks (along > 1) reach their end after the bolt
	float tail = back * 1.3;
	float on = step(along, head) * step(tail, along);
	if (on < 0.5) { discard; }
	// a soft hot core: pale where the tube faces the eye, red at its edge
	float f = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	vec3 green = vec3(0.2, 0.92, 0.22);
	vec3 core = vec3(0.82, 1.0, 0.72);
	vec3 c = mix(green, core, smoothstep(0.55, 0.95, f));
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2)) * 1.6;
}
"""
