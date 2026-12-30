# Garment kit (Dec 14, Ted's wife's note: "The newer humanoid angels and demons are not at the same level of detail and
# quality"). What the newer skins lacked next to the Alchemist, the Saint or the Lantern Guide was mostly CLOTH: their
# shirts, jackets and trousers were the figure's own skin painted, so they read as body suits and leggings. These
# helpers build cloth that stands off the body and hangs, on either shared figure (pass tall_figure.gd or
# tall_figure_m.gd as `fig`; both have the same surface API):
#   - trouser_leg(): a trouser leg that falls from the thigh instead of hugging the calf, gathers or breaks at its hem
#     (stacked folds), with soft ripples behind the knee; a turned-in hem so the opening has a thickness;
#   - shell(): a torso panel from just under the chest to a hem, standing off the body more toward the hem (the cloth
#     falls from the chest instead of following the waist), with drape ripples, optional cinching at a waist line
#     (apron strings) and a turned-in hem;
#   - sleeve(): a sleeve over the painted arm, roomy past the shoulder, gathering into a cuff, with elbow folds;
#   - CLOTH (GLSL): cloth shading for a skin's shader (paste with .replace("$CLOTH", GK.CLOTH)): the cloth darkening as
#     it turns away from the view, a faint sheen at grazing angles, dashed stitching, creases.
# Everything is deterministic (no RNG); every fold is a smooth function of position, so the mesh is the same on every
# screen. Model space at rest (tall_kit.gd), skinned by the bag's current rule (use fig.rule()).
extends RefCounted


static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# ================================================================ cloth the thighs push about

# (Dec 14, the motion check: a lifted thigh came through the jersey's front and through the aprons in a sprint and a
# sneak.) A skinning rule for cloth hanging below the waist: `base` (the figure's rule) above `top`, then more and more
# krampus.gd's CoatPanels down to `full` (front panels in front, back panels behind, each side its own): a front panel
# lifts with its knee as it comes forward, a back panel goes out with the heel. The skin's add() must call
# KR.CoatPanels.ensure_bones(sk) before its first K.put, put the mesh through KR.CoatPanels.remapped() and add the
# CoatPanels node once (see the Alchemist's skirt, whose weights these are). `thigh`: the share of a front panel's
# weight given to the thigh itself instead (a panel only lifts so far, ~49 degrees; cloth right over the thigh must
# go all the way up with it). `front_only`: an apron, open behind: all of it on the front panels and thighs. `split`: how
# wide the blend between the two sides is round the front middle (as a sine); `thigh_over` (>= 0): the thigh share on
# the columns lying over each thigh (about 0.1 to 1.1 radians round from the front), easing back to `thigh` toward the
# middle and the side edges. `cap_legs`: never more of a thigh than the figure has at that point (see below).
const KR = preload("res://scripts/tall/krampus.gd")
const FM = preload("res://scripts/tall/tall_figure_m.gd")
const TK = preload("res://scripts/tall/tall_kit.gd")


static func panel_rule(base: Callable, top: float, full: float, thigh := 0.0, front_only := false, split := 0.22,
		thigh_over := -1.0, cap_legs := false) -> Callable:
	return func(p: Vector3) -> Dictionary:
		var h := smoothstep(top, full, p.y)
		var dz := p.z - 0.02
		var a := absf(atan2(p.x, dz))
		var fr := 1.0 if front_only else smoothstep(2.05, 1.05, a)
		var sl := smoothstep(-split, split, p.x / maxf(Vector2(p.x, dz).length(), 0.001))
		var th := thigh
		if thigh_over >= 0.0:
			th = lerpf(thigh, thigh_over, smoothstep(0.04, 0.22, a) * smoothstep(1.35, 0.95, a))
		var w: Dictionary = base.call(p)
		var out := {}
		for k in w:
			out[k] = float(w[k]) * (1.0 - h)
		var st: Array = KR.CoatPanels.STANDINS
		out[st[0]] = h * sl * fr * (1.0 - th) + 0.0001
		out[st[1]] = h * (1.0 - sl) * fr * (1.0 - th) + 0.0001
		if th > 0.0:
			out["upperleg.l"] = float(out.get("upperleg.l", 0.0)) + h * sl * fr * th
			out["upperleg.r"] = float(out.get("upperleg.r", 0.0)) + h * (1.0 - sl) * fr * th
		if cap_legs:
			# (never more of a thigh than the figure itself has there: the trousers under it. More, and a thigh swinging back
			# took the cloth back past the trousers' hip crease; the rest goes to that side's front panel, which follows a
			# thigh forward but hardly back)
			for s in 2:
				var leg: String = "upperleg.l" if s == 0 else "upperleg.r"
				var over := float(out.get(leg, 0.0)) - float(w.get(leg, 0.0))
				if over > 0.0:
					out[leg] = float(out[leg]) - over
					out[st[s]] = float(out[st[s]]) + over
		out[st[2]] = h * sl * (1.0 - fr) + 0.0001
		out[st[3]] = h * (1.0 - sl) * (1.0 - fr) + 0.0001
		return FM._top4(out)


# Puts `mesh` on sk through the coat panels (adding the bones' modifier once): for meshes skinned with panel_rule().
static func put_paneled(sk: Skeleton3D, name: String, mesh: ArrayMesh, mat: Material, panels: bool) -> void:
	TK.put(sk, name, KR.CoatPanels.remapped(mesh, sk, panels), mat)
	if panels and sk.get_node_or_null("CoatPanels") == null:
		var cp: SkeletonModifier3D = KR.CoatPanels.new()
		cp.name = "CoatPanels"
		sk.add_child(cp)


# ================================================================ trousers

# Heights for a trouser leg from y0 down to hem: the figure's own rings, plus close rings where the folds are (over the
# hem and behind the knee, unless knee_rings is off: no ripples there), so the ripples are drawn, not aliased.
static func trouser_ys(fig, y0: float, hem: float, fold_h := 0.16, knee_rings := true) -> Array:
	var base: Array = fig.leg_ys(y0, hem)
	var out := []
	for i in base.size():
		var y: float = base[i]
		out.append(y)
		if i + 1 < base.size():
			var y2: float = base[i + 1]
			var dense := maxf(1.0 - smoothstep(hem + fold_h, hem + fold_h + 0.03, y), g(y - 0.6, 0.07) if knee_rings else 0.0)
			var step := lerpf(0.05, 0.0115, dense)
			var n := int(ceil((y - y2) / step))
			for k in range(1, n):
				out.append(lerpf(y, y2, float(k) / n))
	return out


# A point of a trouser leg at height y, `a` round from the front toward the outside. o: options
#   ease_top, ease_knee: how far off the leg (thigh, knee); hang: the radius the leg falls to below the knee
#   (0: follow the calf), taper: the hang's radius at the hem as a share of it at the knee; hem; gather: >0 a jogger's
#   cuff (the leg blouses over a cuff gathered to the ankle, this the cuff's ease); stack: the amplitude of the folds
#   over the hem; knee: the amplitude of the ripples behind the knee; phase: turns the fold pattern (per side).
static func trouser_pt(fig, side: float, y: float, a: float, o: Dictionary, extra := 0.0) -> Vector3:
	var hem: float = o.get("hem", 0.16)
	var ease := lerpf(float(o.get("ease_knee", 0.012)), float(o.get("ease_top", 0.006)), smoothstep(0.62, 1.0, y))
	var c: Vector3 = fig.leg_center(side, y)
	var p0: Vector3 = fig.leg_point(side, y, a, ease)
	var off := Vector3(p0.x - c.x, 0.0, p0.z - c.z)
	var r0 := off.length()
	var dir := off / maxf(r0, 1e-6)
	var r := r0
	var hang: float = o.get("hang", 0.0)
	var knee_y: float = fig.KNEE.y
	if hang > 0.0 and y < knee_y + 0.08:
		var t := clampf((knee_y - y) / maxf(knee_y - hem, 0.01), 0.0, 1.0)
		var rh := hang * lerpf(1.0, float(o.get("taper", 0.9)), t)
		# (the leg falls straight from the knee: it takes over smoothly as the calf narrows away under it)
		var k := smoothstep(knee_y + 0.08, knee_y - 0.02, y)
		var rr := _smax(r0, rh, 0.008)
		r = lerpf(r0, rr, k)
	var gather: float = o.get("gather", 0.0)
	var cuff_top: float = o.get("cuff_top", hem + 0.05)
	if gather > 0.0:
		# a jogger: the cuff gathered to the ankle; above it the leg blouses out over it
		var lr0: Vector3 = fig.leg_point(side, y, a, gather)
		var rc := Vector3(lr0.x - c.x, 0.0, lr0.z - c.z).length()
		var into := smoothstep(cuff_top + 0.05, cuff_top, y)
		r = lerpf(r, rc, into)
		r += 0.006 * g(y - cuff_top - 0.055, 0.04)
	var ph: float = o.get("phase", 0.0) + side * 0.7
	# stacked folds over the hem: rings tilted a little round the leg, stronger at the front and outside
	var stack: float = o.get("stack", 0.0)
	if stack > 0.0:
		var top := (cuff_top if gather > 0.0 else hem) + 0.015
		var zone := smoothstep(top + 0.15, top + 0.03, y) * smoothstep(top - 0.02, top + 0.01, y)
		var wave := sin((y - top) / 0.034 * TAU + 1.1 * sin(2.0 * a + ph) + 0.6 * sin(a * 3.0 - ph))
		var front := 0.6 + 0.4 * cos(a)
		r += stack * zone * front * (0.55 + 0.45 * wave)
	# ripples behind the knee (where it bends), and a few soft drag folds down the shin's front
	var knee: float = o.get("knee", 0.0)
	if knee > 0.0:
		var back := smoothstep(-0.2, -0.8, cos(a))
		r += knee * back * g(y - (knee_y - 0.01), 0.045) * (0.5 + 0.5 * sin((y - knee_y) / 0.022 * TAU + 0.8 * a + ph))
		var shin := smoothstep(0.3, 0.9, cos(a))
		r += knee * 0.6 * shin * smoothstep(knee_y - 0.02, knee_y - 0.12, y) * smoothstep(hem + 0.1, hem + 0.2, y) \
				* (0.5 + 0.5 * sin(a * 5.0 + y * 9.0 + ph))
	return Vector3(c.x, y, c.z) + dir * (r + extra)


# One trouser leg as a tube (n round, UV.x round from the front, 0.25 the outside), its hem turned in. hem_lift(a): how
# far the hem rises at a (the break: lower behind than in front), optional.
static func trouser_leg(b, fig, side: float, y0: float, o: Dictionary, n := 24, uv2s_y := true) -> void:
	var hem: float = o.get("hem", 0.16)
	var ys := trouser_ys(fig, y0, hem, float(o.get("fold_h", 0.16)), float(o.get("knee", 0.0)) > 0.0)
	var rings := []
	var uv2s := []
	var drop: float = o.get("drop", 0.0)     # the hem lower behind by this much (a break over a shoe)
	for y: float in ys:
		var ring := []
		for j in n:
			var a := TAU * j / n
			var yy := y
			if drop != 0.0 and y < hem + 0.06:
				var k := smoothstep(hem + 0.06, hem, y)
				yy = y - drop * k * (0.5 - 0.5 * cos(a))
			ring.append(trouser_pt(fig, side, yy, a, o))
		rings.append(ring)
		uv2s.append(Vector2(y, side))
	# the hem turned in: a short lip back up inside
	for e: Array in [[0.0, -0.0035], [0.012, -0.0045]]:
		var ring := []
		for j in n:
			var a := TAU * j / n
			var yy := hem + float(e[0])
			if drop != 0.0:
				yy -= drop * (0.5 - 0.5 * cos(a))
			ring.append(trouser_pt(fig, side, yy, a, o, float(e[1])))
		rings.append(ring)
		uv2s.append(Vector2(hem, side))
	b.tube(rings, false, uv2s if uv2s_y else [], true)


# ================================================================ a torso panel that hangs

# Rows of a torso shell from y_top down to hem, n round (th from his/her front toward the left), `d(y, th)` off the
# body. The top row lies on the body (d there should be ~0.0015). Returns the rows (the last the hem).
static func shell_rows(fig, y_top: float, hem: float, n: int, d: Callable, rows_n := 24) -> Array:
	var rows := []
	for i in rows_n + 1:
		var t := float(i) / rows_n
		var y := lerpf(y_top, hem, 1.0 - pow(1.0 - t, 1.15))
		var row := []
		for j in n:
			var th := TAU * j / n
			row.append(fig.torso_th(y, th, float(d.call(y, th)), 1.0))
		rows.append(row)
	return rows


# The shell as a tube with its hem turned in (an inner lip `lip` up inside). UV.y 0 at the top.
static func shell(b, fig, y_top: float, hem: float, n: int, d: Callable, rows_n := 24, lip := 0.014) -> void:
	var rows := shell_rows(fig, y_top, hem, n, d, rows_n)
	for e: Array in [[0.0, -0.0035], [lip, -0.0045]]:
		var row := []
		for j in n:
			var th := TAU * j / n
			row.append(fig.torso_th(hem + float(e[0]), th, float(d.call(hem, th)) + float(e[1]), 1.0))
		rows.append(row)
	b.tube(rows, false)


# Soft vertical drape ripples round a torso (how much at `th`): a few long folds, more at the sides and back.
static func drape(th: float, k := 1.0, phase := 0.0) -> float:
	return 0.5 + 0.5 * sin(th * 7.0 + phase + 0.8 * sin(th * 3.0 + phase * 0.5))


# ================================================================ sleeves

# A sleeve over the arm from x0 (on the arm's tube, lying on it) out to x1 (its end), `d(x, phi)` off the arm.
static func sleeve_rings(fig, side: float, x0: float, x1: float, n: int, d: Callable) -> Array:
	var rings := []
	for x: float in fig.arm_xs(x0, x1):
		var ring := []
		for j in n:
			var phi := TAU * j / n
			ring.append(fig.arm_point(side, x, phi, float(d.call(x, phi))))
		rings.append(ring)
	return rings


# Elbow folds (the crook: phi toward the front, PI / 2) and a little bunching above a cuff at cuff_x: how much at x, phi.
static func sleeve_folds(fig, x: float, phi: float, cuff_x: float, k := 1.0) -> float:
	var ex: float = x - fig.ELBOW_X
	var crook := smoothstep(-0.2, 0.8, sin(phi))
	var f := 0.0032 * crook * g(ex, 0.05) * (0.5 + 0.5 * sin(ex / 0.024 * TAU + 1.5 * cos(phi)))
	f += 0.0024 * g(x - (cuff_x - 0.045), 0.035) * (0.5 + 0.5 * sin((x - cuff_x) / 0.022 * TAU + 2.0 * phi))
	# a long soft fold down the underside from the armpit
	f += 0.002 * smoothstep(0.0, -0.8, cos(phi)) * g(x - 0.4, 0.09) * (0.5 + 0.5 * sin(phi * 4.0))
	return f * k


# The sleeve as a tube, its end turned in.
static func sleeve(b, fig, side: float, x0: float, x1: float, n: int, d: Callable) -> void:
	var rings := sleeve_rings(fig, side, x0, x1, n, d)
	for e: Array in [[0.0, -0.0035], [-0.012, -0.0045]]:
		var ring := []
		for j in n:
			var phi := TAU * j / n
			ring.append(fig.arm_point(side, x1 + float(e[0]), phi, float(d.call(x1, phi)) + float(e[1])))
		rings.append(ring)
	b.tube(rings, false)


static func _smax(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (a - b) / k, 0.0, 1.0)
	return lerpf(b, a, h) + k * h * (1.0 - h)


# ================================================================ cloth shading (GLSL, fragment helpers)
# gk_cloth(c, n, view, sheen): the cloth's colour darkening as it turns away (its folds and sides read), a sheen at
#   grazing angles (0 matte cotton .. 1 satin);
# gk_stitch(d, along, w, period): a dashed line of stitches at distance d from a seam (fades to a faint line where the
#   dashes would shimmer);
# gk_crease(d, w): a crease's shading across it (dark in the fold, a lighter lip beside it);
# gk_weave(p, k): a fine plain weave (0..1, faded to 0.5 where it would shimmer).
const CLOTH := """
vec3 gk_cloth(vec3 c, vec3 n, vec3 view, float sheen) {
	float f = clamp(dot(n, view), 0.0, 1.0);
	c *= 0.8 + 0.2 * pow(f, 0.7);
	c += c * sheen * 0.6 * pow(1.0 - f, 3.0);
	return c;
}
float gk_stitch(float d, float along, float w, float period) {
	float fw = max(fwidth(d), 1e-5);
	float line = 1.0 - smoothstep(w - fw, w + fw, abs(d));
	float u = along / period;
	float dash = smoothstep(0.15, 0.25, fract(u)) * smoothstep(0.85, 0.75, fract(u));
	dash = mix(dash, 0.5, smoothstep(0.25, 0.6, fwidth(u)));
	return line * dash;
}
float gk_crease(float d, float w) { return exp(-pow(abs(d / w), 2.0)) - 0.5 * exp(-pow(abs((d - w * 1.6) / w), 2.0)); }
float gk_weave(vec3 p, float k) {
	float a = sin((p.x + p.z) * k) * sin(p.y * k);
	float v = 0.5 + 0.5 * a;
	return mix(v, 0.5, smoothstep(0.3, 1.0, length(fwidth(p)) * k / 3.0));
}
"""
