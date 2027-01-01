# "Softer flashes" (Dec 30, a switch in the settings and in the warning at the first start; off to begin with): for whoever flashing light
# makes ill. On this screen only, and only how bright things are: what blinds an angel hides as much for as long, a blast is as big and as
# loud, and nothing is sent.
#   what goes off (demon_blast.gd, blind_powder.gd, fire.gd, vortex.gd, a rocket in main.gd) asks pop() how bright it is, light() how
#   bright its glow may be, and beat() how much its light may shake
#   the star in every hot puff (effects.gd) is left out, and neon tubes (neon_signs.gd) stop flickering: put() and tick() see to both from
#   here, because those files feed the crowns' hash (tools/make_piece_hashes.gd)
#   the white of Blinding Powder: blind_powder.gd veil()
extends RefCounted

const Effects = preload("res://scripts/effects.gd")
const Ahead = preload("res://scripts/finished_ahead.gd")
const SIGNS := "res://scripts/neon_signs.gd"          # (not loaded before one is built; a map off the disk needs neither: Ahead.neon)
const WELL_DONE := "res://scripts/well_done_pieces.gd"   # (its sign has materials of its own)

const LEFT := 0.22        # how much is left of a light that would go off all at once
const SLOWER := 2.0       # signs that change their picture take this many times as long
const GRAY := 0.5         # as seen: what a blinded screen is instead of white

static var on := false
static var _star: ArrayMesh    # the hot flash's own mesh, while NO_STAR stands in for it
static var _signs := 0         # how many kinds of neon have been seen to


static func put(to: bool) -> void:
	if to == on:
		return
	on = to
	_stars()
	_signs = -1
	tick()


# How bright something is that goes off: `k` 0 as it does .. 1 when it is over.
static func pop(k: float) -> float:
	return LEFT * sin(clampf(k, 0.0, 1.0) * PI) if on else (1.0 - k) * (1.0 - k)   # (it swells and fades instead)


static func light(energy: float) -> float:
	return energy * LEFT if on else energy


static func beat(by: float) -> float:
	return 0.0 if on else by


# ---------------------------------------------------------------- the star in a hot puff

const STAR := "flash1"   # (effects.gd flash(): _quads("flash", 1, true))

static func _stars() -> void:
	if on and _star == null:
		_star = Effects._quads("flash", 1, true)
		var st := SurfaceTool.new()   # (the same kind of mesh, all of it in one point)
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 3:
			st.set_color(Color.WHITE)
			st.set_uv(Vector2(0.5, 0.5))
			st.add_vertex(Vector3.ZERO)
		Effects._cache[STAR] = st.commit()
	elif not on and _star != null:
		Effects._cache[STAR] = _star
		_star = null


# ---------------------------------------------------------------- neon

# Every frame (main.gd): a map may just have got a sign. The tubes' lights on the metal go by the same numbers.
static func tick() -> void:
	if not (on or _signs < 0):
		return
	var N: GDScript = load(SIGNS) if ResourceLoader.has_cached(SIGNS) else null
	var W: GDScript = load(WELL_DONE) if ResourceLoader.has_cached(WELL_DONE) else null
	var there: int = (0 if N == null else N._built.size()) + (0 if W == null or W._neon.is_empty() else 1) + Ahead.neon_made
	if there == _signs or N != null and not N._guard.try_lock():   # (a thread is drawing one: the next frame)
		return
	var all := []
	if N != null:
		for parts: Array in N._built.values():
			all.append_array(parts.slice(1))
		N._guard.unlock()
	Ahead._names.lock()
	Ahead.neon = Ahead.neon.filter(func(w): return w.get_ref() != null)
	for w: WeakRef in Ahead.neon:
		all.append(w.get_ref())
	Ahead._names.unlock()
	if W != null and not W._neon.is_empty():
		all.append_array([W._neon["metal"], W._neon["glass"]])
	for m: ShaderMaterial in all:
		if not m.has_meta("moves"):
			m.set_meta("moves", m.get_shader_parameter("ganim"))
		m.set_shader_parameter("ganim", calm(m.get_meta("moves")) if on else m.get_meta("moves"))
	_signs = there


# How a sign's tubes move (neon_shaders.gd level()): what flickers stays lit, what goes on and off in turn or chases does so slower.
static func calm(moves: PackedVector4Array) -> PackedVector4Array:
	var out := moves.duplicate()
	for i in out.size():
		if is_equal_approx(out[i].x, 2.0):
			out[i] = Vector4.ZERO
		elif is_equal_approx(out[i].x, 1.0) or is_equal_approx(out[i].x, 4.0):
			out[i].y *= SLOWER
	return out
