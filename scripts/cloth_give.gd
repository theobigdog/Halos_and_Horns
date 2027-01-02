# Hanging cloth you run through, and that gives way as you do (Ted, Jan 1 2027: the banners of The Undercroft "act like a solid object... It should be more
# like fabric"). A banner's cloth has no solid body in a game (finish_banners.gd; choir_pieces.gd's side drapes and the yard sale's street banner too): angels,
# demons, props, decoys, throws and the camera all go through. Only Creative feels it, to click on ("pick_only": plants.gd pickable).
#
# What moves: the cloth lies over the front of whoever pushes through it, and hangs straight again behind them.
# ONLY FOR YOURSELF, on your own screen. Nobody else's body, no prop, no decoy and no throw ever stirs it, whatever they are: on an angel's screen cloth that
# bulged would say where a disguise or somebody invisible is. Nothing is sent, and nothing here ever asks where anybody else is. Keep it that way.
#
#   give(material, top, foot)   a cloth's own material, made to give: its top edge and its foot, in the model's own metres
#   feel(...)                   the player's own body, once a step (player.gd)
# No pattern moves with it: those are painted by where a thread is at rest.
extends RefCounted

const WIDE := 1.7        # how far to the side the cloth is taken along, in half widths of a body (first guess)
const EASE_IN := 9.0     # a second: how fast it starts to give (first guess)
const EASE_OUT := 5.0    # ...and hangs straight again once nobody is there to push it (first guess)
const TURNS := 12.0      # a second: how fast it follows a change of direction (first guess)
const LATE := 0.12       # s: it falls back this much after them...
const LATEST := 0.9      # m: ...and never follows further than this (first guesses, both)
const FASTEST := 1.5     # m in one step: more than that was a portal or a teleport
const ROUND := 0.6       # m: nobody is taken for wider than this, half across

const GIVE := """
global uniform vec4 cloth_who;     // the feet of whose game this is, and half their width
global uniform vec4 cloth_way;     // where they are going (x, z), how tall they are, how much of it all
global uniform float cloth_late;   // m: how far behind them the cloth still follows
uniform float cloth_top = 2.0;
uniform float cloth_foot = 0.0;
vec3 give(vec3 v, mat4 m) {
	vec3 p = (m * vec4(v, 1.0)).xyz;
	vec2 q = p.xz - cloth_who.xz;
	vec2 d = cloth_way.xy;
	float r = cloth_who.w;
	float s = (q.x * d.y - q.y * d.x) / (r * %.3f);
	float top = (m * vec4(v.x, cloth_top, v.z, 1.0)).y;
	float foot = (m * vec4(v.x, cloth_foot, v.z, 1.0)).y;
	float head = cloth_who.y + cloth_way.z;
	if (abs(s) >= 1.0 || head <= foot || cloth_who.y >= top) return v;
	float side = (1.0 - s * s) * (1.0 - s * s);
	float a = dot(q, d);
	// onto the front of them (never further: with a wall behind it, it is pressed to that and not through), and off their back
	float behind = clamp(-a, 0.0, cloth_late);   // (past the middle of them it stays drawn out, less and less, and then falls back)
	a += behind;
	float push = max(r * side - a, 0.0) * smoothstep(-r, r * 0.1, a) * (1.0 - 0.55 * behind / max(cloth_late, 0.01)) * cloth_way.w;
	push *= clamp((top - p.y) / max(top - head, 0.25), 0.0, 1.0) * smoothstep(0.0, 0.3, head - foot) * smoothstep(0.0, 0.3, top - cloth_who.y);
	// it swings out more than it slides along itself
	vec2 o = normalize((m * vec4(0.0, 0.0, 1.0, 0.0)).xz);
	vec2 by = d * push;
	float out_by = dot(by, o);
	by = o * out_by + (by - o * out_by) * 0.25;
	float hangs = max(top - p.y, 0.001);
	float len = min(length(by), hangs * 0.95);
	p.xz += by * (len / max(length(by), 0.0001));
	p.y += hangs - sqrt(hangs * hangs - len * len);   // (it is no longer than it was)
	return (inverse(m) * vec4(p, 1.0)).xyz;
}
""" % WIDE
const BEND := """
	if (cloth_way.w > 0.01 && distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz, cloth_who.xz) < cloth_who.w * 2.5 + cloth_late) {
		vec3 t1 = normalize(abs(NORMAL.y) < 0.9 ? cross(NORMAL, vec3(0.0, 1.0, 0.0)) : cross(NORMAL, vec3(1.0, 0.0, 0.0)));
		vec3 t2 = cross(NORMAL, t1);
		vec3 g = give(VERTEX, MODEL_MATRIX);
		NORMAL = normalize(cross(give(VERTEX + t1 * 0.01, MODEL_MATRIX) - g, give(VERTEX + t2 * 0.01, MODEL_MATRIX) - g));
		VERTEX = g;
	}
}"""

static var _given := {}      # "material's id|top|foot" -> the one that gives
static var _all: Array[ShaderMaterial] = []
static var _ready := false
static var who := Vector4(0, -999, 0, 0.4)   # (the three values as last told)
static var way := Vector4(0, 1, 1.8, 0)
static var late := 0.0
static var _last := Vector3(0, -999, 0)
static var _way := Vector2(0, 1)
static var _much := 0.0
static var _late := 0.0


# Values for the whole game (once; main.gd as it starts), not each material's own: a banner off the disk (finished_pieces.gd) wears copies nobody here knows.
static func globals() -> void:
	if _ready:
		return
	_ready = true
	RenderingServer.global_shader_parameter_add("cloth_who", RenderingServer.GLOBAL_VAR_TYPE_VEC4, who)
	RenderingServer.global_shader_parameter_add("cloth_way", RenderingServer.GLOBAL_VAR_TYPE_VEC4, way)
	RenderingServer.global_shader_parameter_add("cloth_late", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, late)


static func give(m: ShaderMaterial, top: float, foot: float) -> ShaderMaterial:
	globals()
	var key := "%d|%.3f|%.3f" % [m.get_instance_id(), top, foot]
	if not _given.has(key):
		var out: ShaderMaterial = m.duplicate()
		out.shader = load("res://scripts/shader_ahead.gd").of(bent(m.shader.code))
		out.set_shader_parameter("cloth_top", top)
		out.set_shader_parameter("cloth_foot", foot)
		_given[key] = out
		_all.append(out)
	return _given[key]


# A cloth's shader with the above at the end of its vertex(), whatever else is in there.
static func bent(code: String) -> String:
	code = code.replace("\r", "")
	var was := RegEx.create_from_string("(?m)^void vertex\\(\\) ?\\{(.*\\}$|[\\s\\S]*?^\\})").search(code)
	if was == null:
		push_error("cloth_give: no vertex() in this cloth: it would stand still")
		return code
	return code.left(was.get_start()) + GIVE.strip_edges() + "\n" + was.get_string().left(-1) + BEND + code.substr(was.get_end())


# The player whose game this is, each step: their feet, half their width, their height. `there`: in a body that can push cloth at all.
static func feel(feet: Vector3, half: float, tall: float, there: bool, delta: float) -> void:
	if not _ready:
		return
	var went := feet - _last
	_last = feet
	var far := went.length() > FASTEST
	if far:
		_much = 0.0
	elif there:
		var to := Vector2(went.x, went.z)
		if to.length() > 0.3 * delta:
			_way = Vector2.from_angle(lerp_angle(_way.angle(), to.angle(), 1.0 - exp(-TURNS * delta)))   # (by the angle: a plain mix of two opposite ways never gets anywhere)
			if _way.dot(to) < 0.0 and _much < 0.3:
				_way = to.normalized()
	_late = lerpf(_late, minf(Vector2(went.x, went.z).length() / maxf(delta, 0.001) * LATE, LATEST) if there and not far else 0.0, 1.0 - exp(-TURNS * delta))
	_much = move_toward(_much, 1.0 if there and not far else 0.0, delta * (EASE_IN if there else EASE_OUT))
	if _much <= 0.0 and way.w <= 0.0:
		return   # (it all hangs straight, and knows)
	who = Vector4(feet.x, feet.y, feet.z, clampf(half, 0.05, ROUND))
	way = Vector4(_way.x, _way.y, tall, _much)
	late = _late
	RenderingServer.global_shader_parameter_set("cloth_who", who)
	RenderingServer.global_shader_parameter_set("cloth_way", way)
	RenderingServer.global_shader_parameter_set("cloth_late", late)


# What Creative clicks a cloth by: a box that is on no layer in a game.
static func pick(size: Vector3, mid: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Cloth"
	body.collision_layer = 0
	body.collision_mask = 0
	body.set_meta("pick_only", true)
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = size
	cs.position = mid
	body.add_child(cs)
	return body
