# The Master Crafter's head (theo_angel.gd): the shared men's face (basics/man_head.gd, MH) with his own numbers: calm and serious, level
# brows with a clear gap between them, blue eyes, a full beard and moustache going silver, brown hair combed back, gray over the ears
# and a few silver strands on top. MH has no option for that much silver, so his material is MH's with a few lines of its shader
# changed (PAINT, GRAY). The skull under his hair and the locks' undersides are left out: nobody ever sees them.
#
#   add(sk, role, skin_hex)   the head, ears, neck and hair on the skeleton ("" his own skin)
#   hull()                    head and hair points above y 1.97 in head-bone space (crowns, halos, horns fit to it)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const MH = preload("res://scripts/tall/basics/man_head.gd")
const TrimHidden = preload("res://scripts/tall/trim_hidden.gd")

const MAN := {
	"id": "theo_angel", "skin_seen": true,
	"pal": {
		"skin": "#d6a17e", "tan": "#b97a55", "lids": "#97654a", "lips": "#99594b", "lips_low": "#a86a59", "blush": "#c4714f",
		"hair": "#3a291e", "hair_dark": "#150e0a", "hair_light": "#8d8075", "eyes": "#3b8fdc", "eyes_ring": "#12386b", "hazel": "#8fd0f6",
		"white": "#ece6df", "brows": "#33231a", "lashes": "#17100b", "stubble": "#4c3b30", "beard": "#463a31",
	},
	"slope": 0.005, "ridge": 0.0062, "nasion": 0.002, "nose": 1.08, "bump": 0.0012, "nose_w": 0.0012, "tip": 0.0008,
	"jaw": -0.1, "cheek_x": -0.0055, "jaw_drop": 0.001, "face_l": 0.005, "chin": 0.002, "chin_out": 0.003, "cheek": 0.003, "hollow": 0.0038, "age": 0.6, "sun": 0.3, "contour": 0.75,
	"eye_w": 0.0232, "eye_up": 0.0068, "eye_lo": 0.0043, "eye_tilt": 0.0006, "eye_round": 0.56, "iris": 0.0112, "socket": 0.3, "lash": 0.9,
	"brow_y": 0.0168, "brow_tilt": 0.0028, "brow_arch": 0.0012, "brow_w": 0.0086, "brow_w2": 0.0038, "brow_l": 0.0288,
	"m_xr": -0.0305, "m_yr": -0.0022, "m_xl": 0.0305, "m_yl": -0.0024, "m_y0": 0.0006, "lip_up": 0.0029, "lip_low": 0.0047,
	"cheek_l": 0.0, "cheek_r": 0.0, "fold_l": 0.7, "fold_r": 0.7,
	"beard": 0.0118, "beard_full": 0.88, "beard_soft": 0.8, "beard_salt": 1.0, "stubble": 0.35,
	"ear_k": 1.0, "hair": "silver",
	"hair_o": {"line": "soft", "side": [0.004, 0.012], "top": [0.027, 0.021, 0.014], "shell_n": [13, 56], "sets": [
		{"fib": [170, 0.014, 0.66, 0.99], "seg": [5, 4], "flow": "over", "soft": 0.6, "len": 0.74, "w": 0.0112, "h": 0.0052, "lift": [-0.004, 0.0026, 0.001], "wander": 0.12, "turn": 0.2, "blunt": 0.45, "behind": 0.6},
		{"fib": [150, 0.006, -0.5, 0.68], "seg": [4, 4], "flow": "comb", "soft": 0.75, "stop": 0.004, "len": 0.76, "w": 0.0092, "h": 0.0036, "lift": [-0.003, 0.0016, 0.0002], "wander": 0.09, "turn": 0.16, "blunt": 0.6, "temple": 0.066},
		{"row": [14, 0.74, 0.06], "len": 0.62, "w": 0.0118, "h": 0.0072, "lift": [-0.004, 0.013, 0.005], "wander": 0.2, "turn": 0.45, "blunt": 0.15, "pull": Vector3(0.0, 0.5, -0.5)},
		{"row": [11, 0.72, 0.28], "len": 0.56, "w": 0.0118, "h": 0.0068, "lift": [-0.004, 0.009, 0.004], "wander": 0.2, "turn": 0.35, "blunt": 0.15},
	]},
}

# [MH's line, his]: a fuller moustache that runs into the beard; the beard's silver (the chin nearly all, strands through the rest);
# his brows a touch further apart than brow_l alone sets them; one faint line each side over the nose, not a frown.
const PAINT := [
	["min(NOSE_Y - 0.0115, edges(q.x).x + 0.0095) - y", "min(NOSE_Y - 0.0085, edges(q.x).x + mix(0.0145, 0.0075, smoothstep(0.014, 0.04, abs(q.x)))) - y"],
	["(m_xl - m_xr) * 0.5 + 0.0075, 0.036, low)", "(m_xl - m_xr) * 0.5 + 0.0135, 0.04, low)"],
	["	col = mix(col, hair_light_col * (0.72 + 0.28 * fine), beard_salt * smoothstep(-0.078, -0.1, q.y) * smoothstep(0.052, 0.012, abs(q.x)) * (0.55 + 0.45 * n3(vec3(az * 60.0, q.y * 30.0, 8.0))));",
	"""	float sv_chin = smoothstep(-0.072, -0.095, q.y) * smoothstep(0.066, 0.02, abs(q.x));
	float sv_lip = smoothstep(-0.078, -0.066, q.y) * smoothstep(0.052, 0.016, abs(q.x));
	float sv_rest = 0.34 + 0.2 * smoothstep(-0.06, -0.09, q.y);
	float st_a = n3(vec3(az * 150.0 + q.y * 40.0 * sign(q.x), q.y * 34.0, 4.0 + sign(q.x)));
	float st_b = n3(vec3(az * 420.0 + q.y * 60.0 * sign(q.x), q.y * 70.0, 9.0));
	float sv = max(max(sv_chin, 0.72 * sv_lip), sv_rest);
	float silver = smoothstep(1.0 - 0.86 * sv, 1.24 - 0.8 * sv, 0.62 * st_a + 0.38 * st_b + 0.16 * sv);
	col = mix(col, vec3(0.66, 0.645, 0.62) * (0.66 + 0.4 * fine), beard_salt * silver * 0.9);"""],
	["	// brows: drawn as fine hairs along the brow ridge", """	float fr_d = seg_d(vec2(ax, q.y), vec2(eye_at.x * 0.0 + 0.0072, 0.004), vec2(0.0062, 0.0125));
	c = mix(c, c * vec3(0.86, 0.78, 0.75), exp(-pw(fr_d / 0.0011, 2.0)) * 0.35);
	// brows: drawn as fine hairs along the brow ridge"""],
	["vec2 bq = vec2(q.x + 0.0012,", "vec2 bq = vec2(q.x - 0.0006,"],
]
# Before the hair is laid over the skin: gray over the ears, a few silver strands through the top.
const GRAY_AT := "	if (hair_a > 0.0) {"
const GRAY := """	if (part > 0.5 && part < 2.5) {
		float side_g = smoothstep(0.062, 0.1, abs(q.x)) * smoothstep(0.135, 0.05, q.y);
		float gy = side_g * (0.6 + 0.7 * n3(vec3(rp.x * 60.0, rp.y * 160.0, rp.z * 30.0)));
		// (strands lying the way the top is combed: back, and out from the parting)
		float s1 = n3(vec3(rp.x * 150.0, rp.y * 90.0, rp.z * 13.0 + abs(rp.x) * 20.0));
		float s2 = n3(vec3(rp.x * 420.0, rp.y * 240.0, rp.z * 26.0 + abs(rp.x) * 40.0));
		float top_g = smoothstep(0.05, 0.1, q.y);
		gy = max(gy, top_g * (0.95 * smoothstep(0.66, 0.8, s1) * smoothstep(0.3, 0.62, s2) + 0.5 * smoothstep(0.74, 0.86, s2)));
		gy = clamp(gy, 0.0, 1.0);
		float lum = dot(hair_c, vec3(0.33)) / max(dot(hair_col, vec3(0.33)), 0.01);
		hair_c = mix(hair_c, vec3(0.63, 0.61, 0.585) * clamp(lum, 0.4, 1.25), gy * 0.8);
	}
"""

static var _cache := {}


static func add(sk: Skeleton3D, _role: String, skin_hex := "") -> void:
	var m := material(skin_hex)
	K.put(sk, "Man_Skin", _skin_mesh(), m)
	K.put(sk, "Man_Hair", _hair_mesh(), m)


static func hull() -> PackedVector3Array:
	return MH.hull(MAN)


static func material(skin_hex := "") -> ShaderMaterial:
	MH._use(MAN)
	var from := MH.material(skin_hex)
	if not _cache.has("code"):
		var code := from.shader.code.replace("\r", "")
		for q: Array in PAINT + [[GRAY_AT, GRAY + GRAY_AT]]:
			if code.count(q[0]) != 1:
				push_error("theo_angel_head.gd: man_head.gd's shader has no single \"%s\"" % (q[0] as String).strip_edges())
			code = code.replace(q[0], q[1])
		_cache["code"] = code
	var params := {}
	for u: Dictionary in from.shader.get_shader_uniform_list():
		var v = from.get_shader_parameter(u["name"])
		if v != null:
			params[u["name"]] = v
	return K.material("theo_angel_head", _cache["code"], params)


# (the skull well up under the shell of his hair)
static func _skin_mesh() -> ArrayMesh:
	if not _cache.has("skin"):
		MH._use(MAN)
		_cache["skin"] = TrimHidden.cull(MH._skin_mesh(), func(_c: Vector3, _part: float, cs: Array) -> bool:
			for p: Vector3 in cs:
				var q := p - MH.DC
				if q.y < MH._line(atan2(absf(q.x), q.z)) + 0.016 or q.y < 0.02 and absf(q.x) > 0.1:
					return false
			return true)
	return _cache["skin"]


# (a lock's faces that look in at the skull)
static func _hair_mesh() -> ArrayMesh:
	if not _cache.has("hair"):
		MH._use(MAN)
		_cache["hair"] = TrimHidden.cull(MH._hair_mesh(), func(c: Vector3, part: float, cs: Array) -> bool:
			if part < 1.5:
				return false
			var n: Vector3 = ((cs[2] as Vector3) - (cs[0] as Vector3)).cross((cs[1] as Vector3) - (cs[0] as Vector3)).normalized()
			return n.dot((c - MH.DC).normalized()) < -0.35)
	return _cache["hair"]
