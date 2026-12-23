# The ordinary men of the basics (RL #5, Dec 22): ONE men's head driven by options, so another man is a short file of
# numbers and colours (man_angel_1.gd, man_demon_1.gd, glow_angel.gd, ember_demon.gd). ORIGINAL faces, no one's likeness.
# The skull and face are man_face.gd's (MF, the shared men's face), the neck the figure's own, the paint after
# sysop_head.gd's; HEAD_C / HEAD_R are every man's, so crowns, halos and horns fit the same. What is new here:
#   - every feature is an option (BASE below lists them all with what they do): jaw, chin, nose, brow ridge, cheekbones,
#     age; the eyes' opening, tilt, iris, a demon's slit and glow; the brows; the mouth (gloat_face.gd's curves: closed,
#     smirking, or open on the upper teeth) and small fangs; the ears' points; stubble and beards; freckles;
#   - hair in STYLES: a shell over the scalp (its short sides painted as fine hair, a real taper if `fade` is low) and
#     over it many overlapping tapered locks that follow the way that cut grows (away from a whorl, swept back, off a
#     parting) or little coils, or real ropes (man_locs.gd), or none at all ("bald"), so it reads as hair from every side;
#   - the profile is his own too: forehead, bridge, tip, lips, chin and face length are pushed and warped (_shape, _warp);
#     the shader is told each point's warp (UV2) and paints as if there were none, so eyes, nostrils and lips stay on
#     their forms;
#   - one shader for all of them (the options are its uniforms), so ten men are one pipeline.
# Model space at rest, KayKit units, +Z his front, +X his left; skinned by tall_kit.gd's Bag.
#
#   add(sk, opts, skin_hex)   the head, ears, neck, hair on the skeleton. skin_hex "" = his own skin; another skin colour
#                             carries his lips, lids and blush with it
#   hull(opts)                head and hair points above y 1.97 in head-bone space (crowns and horns fit to it)
#   roots(opts, n, seed)      n points on his hair's outside, model space (motes.gd's particles rise from them)
#   surface(opts, dir)        the skin's surface point the way `dir` points from HEAD_C (model space)
# opts: any keys of BASE; "id" must be his own (the meshes are cached by it); "pal" any of PAL's colours; "hair" a STYLES
# name; "hair_o" a Dictionary laid over that style.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const MF = preload("res://scripts/tall/man_face.gd")
const L = preload("res://scripts/tall/basics/man_locs.gd")

const HEAD_C := Vector3(0.0, 2.093, 0.016)
const HEAD_R := Vector3(0.119, 0.17, 0.153)
const DC := HEAD_C
const MOUTH_Y := -0.0715
const NOSE_Y := MF.NOSE_Y
const CHIN_Y := MF.CHIN_Y

const P_SKIN := 0.0
const P_HAIR := 1.0      # the shell over the scalp
const P_LOCK := 2.0      # the locks (COLOR.r its tone, .g how much its tip glows, .b how light its tip is, .a under 1: less shade between them)
const P_COIL := 3.0      # little coils
const P_FANG := 4.0
# (5, 6, 7: man_locs.gd's ropes, metal cuffs and tie)

# Colours as seen (the shader turns them linear).
# (the skin alone is written lighter than it is seen, as the angels' and most women's sets write theirs: the shader gets it darker, and
# their bare hands and feet then match his face. "skin_seen": as seen, the way the demon men's sets have it)
const PAL := {
	"skin": "#dba680", "tan": "#cc8d66", "lids": "#ad7458", "lips": "#b56d5e", "lips_low": "#c37e6e", "blush": "#d98468",
	"hair": "#6a4327", "hair_dark": "#2a180d", "hair_light": "#c99763",
	"eyes": "#7d6a3c", "eyes_ring": "#33230f", "hazel": "#a5763a", "white": "#f0e8e0",
	"brows": "#3b2415", "lashes": "#1c110a", "mouth": "#4e221c", "stubble": "#5a4334", "beard": "#5e3b23",
	"teeth": "#efe8dc", "glow": "#ff8a2a", "metal": "#c79a4a", "tie": "#b9812f",
}

const BASE := {
	"id": "man", "pal": {}, "skin_seen": true,
	# the face's shape: jaw (a share wider at the angle, - narrower), chin (m, forward), nose (how far it stands out),
	# the rest pushes in metres: nose_w (its wings fuller), bump (on its bridge), ridge (the brow), cheek (the cheekbones),
	# hollow (under them), cleft (the chin); age 0..1 (the folds, the lines at the eyes and on the forehead)
	"jaw": 0.0, "chin": 0.0, "nose_out": 0.0, "nose": 1.05, "nose_w": 0.0, "bump": 0.0, "ridge": 0.0, "cheek": 0.0, "hollow": 0.0, "cleft": 0.0,
	"age": 0.1,
	# his profile (m): slope (the forehead leaning back; - upright and round), nasion (deeper between the eyes; - filled),
	# bump_y (where the bump sits, over the nose's tip + 0.035), scoop (the bridge dished), tip (the nose's tip fuller, forward), tip_up (it turns
	# up; - droops), nose_l / face_l (the nose, the whole lower face longer; - shorter), lips_out (the mouth stands forward), lip_lo_out (only
	# the lower one: an underbite), chin_out (the chin's boss), jaw_drop (the jaw's angle lower: squarer), jowl
	"slope": 0.0, "nasion": 0.0, "bump_y": 0.0, "scoop": 0.0, "tip": 0.0, "tip_up": 0.0, "nose_l": 0.0, "face_l": 0.0,
	"lips_out": 0.0, "lip_lo_out": 0.0, "chin_out": 0.0, "jaw_drop": 0.0, "jowl": 0.0,
	# ...and from the front (m): nose_x (the nose's wings further out, their paint with them), cheek_x (broader
	# cheekbones), dome (the skull's front fuller, over the forehead), crook (the bridge knocked to his left), neck (m, thicker where it meets the jaw), knobs (a bare skull's own forms)
	"nose_x": 0.0, "cheek_x": 0.0, "dome": 0.0, "crook": 0.0, "neck": 0.0, "knobs": 0.0,
	# the eyes: moved (m), half width, the upper lid's height and the lower's drop, the outer corner's lift, how round
	# the upper lid is (lower = squarer), the iris; slit 0..1 (a cat's pupil), eye_glow, socket (dark round them)
	"eye_x": 0.0, "eye_y": 0.0, "eye_w": 0.0236, "eye_up": 0.0091, "eye_lo": 0.0044, "eye_tilt": 0.0, "eye_round": 0.62,
	"iris": 0.0108, "slit": 0.0, "eye_glow": 0.0, "socket": 0.0, "lash": 1.0,
	"crease": 1.0,   # the fold over the upper lid (0 none)
	# the brows: height over the eye, tilt (+ the outer end up: fierce; - worried), arch, thickness inside and outside,
	# half length, cock (+ his left one raised, - his right)
	"brow_y": 0.0212, "brow_tilt": 0.0, "brow_arch": 0.0009, "brow_w": 0.006, "brow_w2": 0.0026, "brow_l": 0.0285, "brow_cock": 0.0,
	# the mouth: its corners' x and lift (right, left), the line's drop at the middle, how far it opens, the lips'
	# thickness; how far the smile bunches each cheek and folds beside it; fangs 0..1 (their length)
	"m_xr": -0.0315, "m_yr": 0.0036, "m_xl": 0.0315, "m_yl": 0.0042, "m_y0": -0.0022, "gap": 0.0, "g0": 0.1, "g1": 0.9, "ge": 0.9,
	"lip_up": 0.0052, "lip_low": 0.0074, "cheek_l": 0.0018, "cheek_r": 0.0016, "fold_l": 0.3, "fold_r": 0.3, "fang": 0.0,
	"tusk": 0.0,     # small tusks up out of the lower lip (their length, 1 = 15 mm; the right one is chipped)
	"scar": 0.0,     # an old scar through his left brow
	# the ears' points, freckles, how sunned the nose and cheeks are, contour (the cheeks' and temples' shade)
	# (ear_k: their size, ear_out how far they stand off, ear_y their height, ear_lean how far their points lean back)
	"ear": 0.0, "ear_k": 1.0, "ear_out": 0.0, "ear_y": 0.0, "ear_lean": 1.0, "freckles": 0.0, "sun": 0.22, "contour": 0.3,
	# stubble 0..1; the beard: how thick (m, 0 none), full 0 (a strap along the jaw) .. 1 (the whole cheek), strap and
	# ring 0 or 1 (which parts there are: the ring is moustache and goatee)
	# beard_soft 0..1: its edges thin out hair by hair (0 a barber's line), beard_salt its lighter chin
	"beard_soft": 0.0, "beard_salt": 0.0,
	"stubble": 0.0, "beard": 0.0, "beard_full": 0.0, "beard_strap": 1.0, "beard_ring": 1.0,
	"hair": "crop", "hair_o": {},
}

# The hairline by the angle round the head (0 the front, PI the back), from HEAD_C. (Behind the ear it runs down to the nape
# in ONE stretch: the curve lies level at every row of the table, so rows in between made a stair of it there.)
const LINE_SOFT := [[0.0, 0.083], [0.2, 0.084], [0.4, 0.091], [0.55, 0.093], [0.68, 0.086], [0.8, 0.067],
		[0.92, 0.05], [1.05, 0.038], [1.15, 0.006], [1.25, -0.01], [1.36, -0.012], [1.46, 0.012], [1.56, 0.032],
		[1.82, 0.03], [2.78, -0.088], [3.1416, -0.09]]
const LINE_PEAK := [[0.0, 0.077], [0.12, 0.081], [0.3, 0.095], [0.46, 0.104], [0.6, 0.1], [0.76, 0.076],
		[0.9, 0.054], [1.05, 0.04], [1.15, 0.004], [1.25, -0.016], [1.36, -0.018], [1.46, 0.012], [1.56, 0.032],
		[1.82, 0.03], [2.78, -0.088], [3.1416, -0.09]]
const LINE_CRISP := [[0.0, 0.085], [0.4, 0.084], [0.62, 0.081], [0.72, 0.075], [0.8, 0.06], [0.95, 0.052], [1.07, 0.046],
		[1.17, -0.006], [1.3, -0.016], [1.42, -0.014], [1.5, 0.03], [1.62, 0.036], [1.82, 0.03], [2.78, -0.088], [3.1416, -0.09]]
const LINE_HIGH := [[0.0, 0.087], [0.2, 0.09], [0.36, 0.1], [0.5, 0.11], [0.64, 0.106], [0.78, 0.082],
		[0.9, 0.058], [1.05, 0.042], [1.15, 0.01], [1.25, -0.006], [1.36, -0.008], [1.46, 0.014], [1.56, 0.032],
		[1.82, 0.03], [2.78, -0.088], [3.1416, -0.09]]
const LINE_ROUND := [[0.0, 0.08], [0.25, 0.082], [0.45, 0.085], [0.6, 0.082], [0.72, 0.072], [0.84, 0.058], [0.96, 0.048],
		[1.08, 0.036], [1.18, 0.004], [1.3, -0.008], [1.42, -0.004], [1.52, 0.026], [1.62, 0.034], [1.82, 0.03], [2.78, -0.088], [3.1416, -0.09]]
const LINE_NONE := [[0.0, 9.0], [3.1416, 9.0]]
# Where the short sides reach their full density.
const FADE := [[0.0, 0.081], [0.4, 0.093], [0.55, 0.096], [0.72, 0.09], [0.9, 0.075], [1.2, 0.07],
		[1.7, 0.072], [2.2, 0.056], [2.7, 0.026], [3.1416, 0.014]]

# The cuts. line (LINE_*), fade (how dense the sides are at the hairline: 0.9 no taper, 0.3 a skin fade), side ([depth at
# the line, higher up]), top ([front, crown, back] depth of the long hair), top_y (where the long hair begins, as the
# direction's height), flow ("whorl" away from `whorl`, "back", "part" off `part` x, "coil", "buzz" none), shell (how dark the shell is
# under the locks), sets (the locks, each a Dictionary for _roots / _lock).
#   a set: row [n, half angle, radians over the hairline] or fib [points over the upper head, metres over the hairline,
#   the direction's height from, to]; len (radians), w, h (half width, thickness), lift [root, middle, tip], wander
#   (radians, each its own), turn (it bends as it goes), rise / fall (m, its free end), pull (a direction added to the flow),
#   blunt (0 a long point .. 1 chopped), front (only az under this), behind (only az over this), against (brushed the other
#   way: up off the forehead), flow (its own instead of the cut's; "comb" the sides combed back), stop (it ends this far over
#   the hairline), seg ([pieces along, sides round]: fewer for slim ones), soft (0..1 less shade between them), temple (m over the hairline in front of the ears), ears (none right on top of them)
const STYLES := {
	"crop": {"line": "soft", "fade": 0.6, "side": [0.002, 0.0125], "top": [0.024, 0.021, 0.015], "top_y": 0.4, "flow": "whorl",
		"whorl": Vector3(0.12, 0.72, -0.68), "shell": 0.7, "shell_n": [16, 76], "sets": [
			{"fib": [400, 0.032, 0.2, 0.66], "seg": [6, 4], "soft": 0.35, "stop": 0.012, "len": 0.7, "w": 0.0064, "h": 0.0038, "lift": [-0.003, 0.0022, 0.0012], "wander": 0.14, "turn": 0.25, "blunt": 0.6, "behind": 0.5, "temple": 0.056},
			{"fib": [250, 0.036, 0.62, 0.99], "seg": [6, 5], "len": 0.64, "w": 0.0088, "h": 0.0052, "lift": [-0.004, 0.003, 0.0034], "wander": 0.24, "turn": 0.4, "blunt": 0.5, "stop": 0.006, "behind": 0.5, "temple": 0.062},
			{"row": [13, 0.72, 0.5], "len": 0.5, "w": 0.0118, "h": 0.0075, "lift": [-0.004, 0.008, 0.007], "wander": 0.35, "turn": 0.7, "blunt": 0.45, "rise": 0.004, "against": true, "pull": Vector3(-0.6, 0.0, 0.0)},
			{"row": [14, 0.72, 0.26], "len": 0.46, "w": 0.0115, "h": 0.0078, "lift": [-0.003, 0.01, 0.01], "wander": 0.35, "turn": 0.7, "blunt": 0.45, "rise": 0.007, "against": true, "pull": Vector3(-0.6, 0.1, 0.0)},
			{"row": [15, 0.7, 0.05], "len": 0.5, "w": 0.0112, "h": 0.008, "lift": [-0.003, 0.011, 0.01], "wander": 0.25, "turn": 0.6, "blunt": 0.4, "rise": 0.008, "against": true, "pull": Vector3(-0.5, 0.0, 0.0)},
		]},
	"swept": {"line": "peak", "fade": 0.85, "side": [0.005, 0.014], "top": [0.026, 0.02, 0.016], "top_y": 0.34, "flow": "back",
		"shell": 0.72, "sets": [
			{"fib": [190, 0.014, 0.02, 0.97], "len": 0.62, "w": 0.0125, "h": 0.007, "lift": [-0.004, 0.004, 0.006], "wander": 0.16, "turn": 0.25, "blunt": 0.1, "behind": 0.75, "ears": true},
			{"row": [11, 0.66, 0.05], "len": 1.05, "w": 0.0135, "h": 0.0095, "lift": [-0.004, 0.011, 0.005], "wander": 0.1, "turn": 0.22, "blunt": 0.05},
			{"row": [10, 0.7, 0.3], "len": 1.0, "w": 0.013, "h": 0.009, "lift": [-0.004, 0.008, 0.006], "wander": 0.14, "turn": 0.25, "blunt": 0.05},
		]},
	"tousled": {"line": "soft", "fade": 0.9, "side": [0.004, 0.018], "top": [0.028, 0.026, 0.022], "top_y": 0.3, "flow": "whorl",
		"whorl": Vector3(-0.2, 0.86, -0.47), "shell": 0.66, "sets": [
			{"fib": [175, 0.004, -0.2, 0.99], "ears": true, "len": 0.52, "w": 0.0125, "h": 0.0085, "lift": [-0.004, 0.007, 0.02], "wander": 0.75, "turn": 0.9, "blunt": 0.15, "behind": 0.5, "rise": 0.012},
			{"row": [9, 0.7, 0.34], "len": 0.56, "w": 0.013, "h": 0.009, "lift": [-0.004, 0.014, 0.022], "wander": 0.6, "turn": 0.9, "blunt": 0.12, "rise": 0.012},
			{"row": [9, 0.75, 0.14], "len": 0.46, "w": 0.0115, "h": 0.0075, "lift": [-0.003, 0.012, 0.013], "wander": 0.5, "turn": 0.8, "blunt": 0.1, "fall": 0.01, "pull": Vector3(0.55, 0.0, 0.1)},
		]},
	"part": {"line": "soft", "fade": 0.55, "side": [0.0042, 0.0115], "top": [0.027, 0.021, 0.015], "top_y": 0.42, "flow": "part",
		"part": 0.36, "shell": 0.72, "sets": [
			{"fib": [210, 0.014, 0.3, 0.99], "len": 0.55, "w": 0.0125, "h": 0.007, "lift": [-0.004, 0.004, 0.005], "wander": 0.18, "turn": 0.3, "blunt": 0.15, "behind": 0.6},
			{"row": [13, 0.74, 0.07], "len": 0.62, "w": 0.013, "h": 0.009, "lift": [-0.004, 0.012, 0.004], "wander": 0.15, "turn": 0.4, "blunt": 0.1, "pull": Vector3(0.0, 0.5, -0.5)},
			{"row": [10, 0.7, 0.3], "len": 0.6, "w": 0.013, "h": 0.009, "lift": [-0.004, 0.009, 0.005], "wander": 0.15, "turn": 0.3, "blunt": 0.1},
		]},
	"coils": {"line": "crisp", "fade": 0.4, "side": [0.0016, 0.011], "top": [0.021, 0.025, 0.018], "top_y": 0.4, "flow": "coil",
		"shell": 0.95, "sets": [
			{"fib": [303, 0.01, 0.35, 1.0], "coil": true, "r": 0.0072, "tube": 0.0043, "turns": 1.4, "h": 0.011},
		]},
	"silver": {"line": "high", "fade": 0.6, "side": [0.003, 0.0105], "top": [0.021, 0.017, 0.012], "top_y": 0.42, "flow": "part",
		"part": 0.4, "shell": 0.8, "shell_n": [15, 72], "sets": [
			{"fib": [350, 0.014, 0.68, 0.99], "seg": [6, 4], "flow": "over", "soft": 0.7, "len": 0.72, "w": 0.0082, "h": 0.0036, "lift": [-0.004, 0.0018, 0.0006], "wander": 0.12, "turn": 0.2, "blunt": 0.5, "behind": 0.6},
			{"fib": [300, 0.006, -0.5, 0.7], "seg": [6, 4], "flow": "comb", "soft": 0.8, "stop": 0.004, "len": 0.74, "w": 0.0068, "h": 0.003, "lift": [-0.003, 0.0014, 0.0002], "wander": 0.09, "turn": 0.16, "blunt": 0.6, "temple": 0.066},
			{"row": [15, 0.74, 0.06], "len": 0.58, "w": 0.0106, "h": 0.006, "lift": [-0.004, 0.009, 0.003], "wander": 0.2, "turn": 0.45, "blunt": 0.15, "pull": Vector3(0.0, 0.5, -0.5)},
			{"row": [12, 0.72, 0.28], "len": 0.52, "w": 0.0106, "h": 0.0056, "lift": [-0.004, 0.006, 0.003], "wander": 0.2, "turn": 0.35, "blunt": 0.15},
		]},
	# (the clippers' own: one even length all over, only a little closer at the edges, so no line where top and sides meet)
	"buzz": {"line": "round", "fade": 0.5, "side": [0.0012, 0.0044], "top": [0.0048, 0.0048, 0.0048], "top_y": 0.4, "flow": "buzz",
		"shell": 0.95, "sets": []},
	"locs": {"line": "round", "fade": 0.75, "side": [0.0012, 0.0024], "top": [0.0026, 0.0026, 0.0026], "top_y": 0.4, "flow": "buzz",
		"shell": 0.7, "sets": [], "locs": {}, "shell_n": [10, 48]},
	"bald": {"line": "none", "fade": 1.0, "side": [0.0, 0.0], "top": [0.0, 0.0, 0.0], "top_y": 9.0, "flow": "buzz",
		"shell": 1.0, "sets": [], "none": true},
}

static var _cache := {}
static var o := {}            # the options being built, filled in from BASE (set by every public entry)
static var st := {}           # their hair style
static var _face := {}        # and MF's options


# ---------------- the contract ----------------

static func _use(opts: Dictionary) -> void:
	var id := str(opts.get("id", "man"))
	if not _cache.has(id):
		var full := BASE.duplicate(true)
		for k in opts:
			full[k] = opts[k]
		var s: Dictionary = (STYLES[full["hair"]] as Dictionary).duplicate(true)
		for k in full["hair_o"]:
			s[k] = full["hair_o"][k]
		s["table"] = {"soft": LINE_SOFT, "peak": LINE_PEAK, "crisp": LINE_CRISP, "high": LINE_HIGH, "round": LINE_ROUND,
				"none": LINE_NONE}[s["line"]] if s["line"] is String else s["line"]
		s["whorl"] = (s.get("whorl", Vector3(0.12, 0.72, -0.68)) as Vector3).normalized()
		var f := MF.opts({"eye": MF.EYE + Vector2(full["eye_x"], full["eye_y"]), "eye_w": full["eye_w"], "lips": 0.0,
				"mouth_w": (float(full["m_xl"]) - float(full["m_xr"])) * 0.5, "jaw": 0.03 + float(full["jaw"]), "nose": full["nose"], "chin": full["chin"]})
		_cache[id] = {"o": full, "st": s, "face": f}
	o = _cache[id]["o"]
	st = _cache[id]["st"]
	_face = _cache[id]["face"]


static func _mine() -> Dictionary:
	return _cache[str(o["id"])]


static func add(sk: Skeleton3D, opts: Dictionary, skin_hex := "") -> void:
	_use(opts)
	var mat := material(skin_hex)
	K.put(sk, "Man_Skin", _skin_mesh(), mat)
	if not st.get("none", false):
		K.put(sk, "Man_Hair", _hair_mesh(), mat)


static func hull(opts: Dictionary) -> PackedVector3Array:
	_use(opts)
	_skin_mesh()
	if not st.get("none", false):
		_hair_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for k in ["skin_pts", "hair_pts"]:
		for p: Vector3 in (_mine().get(k, PackedVector3Array()) as PackedVector3Array):
			if p.y > 1.97:
				out.append(to_bone * p)
	return out


static func surface(opts: Dictionary, dir: Vector3) -> Vector3:
	_use(opts)
	return DC + _head_r(dir.normalized())


# n points spread over his hair (its top and sides, from ear to ear round the back; none over the forehead).
static func roots(opts: Dictionary, n: int, seed := 0.0) -> PackedVector3Array:
	_use(opts)
	var out := PackedVector3Array()
	var i := 0
	while out.size() < n and i < n * 6:
		var y := lerpf(0.97, 0.12, (i + 0.5) / (n * 1.6)) if i < n * 1.6 else 0.5
		var a := 2.39996 * i + seed
		i += 1
		var r := sqrt(1.0 - y * y)
		var d := Vector3(sin(a) * r, y, cos(a) * r)
		if d.z > 0.62 and y < 0.72:
			continue
		out.append(DC + _cap_r(d))
	return out


# ---------------- small tools ----------------

static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


static func _f(k: String) -> float:
	return float(o[k])


static func _spread(n: int, lo: float, hi: float, dens: Callable) -> Array:
	var steps := 800
	var cum := [0.0]
	for k in steps:
		cum.append(float(cum[k]) + float(dens.call(lerpf(lo, hi, (k + 0.5) / steps))))
	var total: float = cum[steps]
	var out := []
	var kk := 0
	for i in n + 1:
		var want := total * i / n
		while kk < steps - 1 and float(cum[kk + 1]) < want:
			kk += 1
		var f := clampf((want - float(cum[kk])) / maxf(float(cum[kk + 1]) - float(cum[kk]), 1e-9), 0.0, 1.0)
		out.append(lerpf(lo, hi, (kk + f) / steps))
	return out


# ---------------- the mouth (gloat_face.gd's curves; the same are in SHADER) ----------------

static func _bc() -> Vector2:
	var xr := _f("m_xr")
	var xl := _f("m_xl")
	var a := _f("m_yr") - _f("m_y0")
	var d := _f("m_yl") - _f("m_y0")
	var c := (a / xr - d / xl) / (xr - xl)
	return Vector2(a / xr - c * xr, c)


static func _t(x: float) -> float:
	return clampf((x - _f("m_xr")) / (_f("m_xl") - _f("m_xr")), 0.0, 1.0)


static func mline(x: float) -> float:
	var bc := _bc()
	var xx := clampf(x, _f("m_xr"), _f("m_xl"))
	return MOUTH_Y + _f("m_y0") + bc.x * xx + bc.y * xx * xx


# The four edges at x: the upper lip's top and bottom, the lower lip's top and bottom.
static func edges(x: float) -> Vector4:
	var t := _t(x)
	var y := mline(x)
	var u := clampf((t - _f("g0")) / (_f("g1") - _f("g0")), 0.0, 1.0)
	var g := _f("gap") * pow(4.0 * u * (1.0 - u), _f("ge"))
	var full := pow(maxf(4.0 * t * (1.0 - t), 0.0), 0.6)
	var bow := 0.0009 * exp(-pow((absf(x) - 0.0056) / 0.0034, 2.0)) - 0.0007 * exp(-pow(x / 0.0024, 2.0))
	var iu := y + g * 0.4
	var il := y - g * 0.6
	return Vector4(iu + (_f("lip_up") + bow) * full, iu, il, il - _f("lip_low") * full)


static func off_lips(x: float, y: float) -> float:
	var e := edges(x)
	return maxf(maxf(y - e.x, e.w - y), maxf(x - _f("m_xl"), _f("m_xr") - x))


# The fold from the nose's wing round a corner of the mouth, as three points (|x|).
static func fold(left: bool) -> Array:
	var cx := _f("m_xl") if left else -_f("m_xr")
	var cy := MOUTH_Y + (_f("m_yl") if left else _f("m_yr"))
	return [Vector2(0.0175, NOSE_Y - 0.002), Vector2(cx + 0.004, NOSE_Y - 0.0085), Vector2(cx + 0.0105, cy - 0.0075)]


static func _fold_d(p: Vector2, f: Array) -> Vector2:
	var best := Vector2(1.0, 0.0)
	var a: Vector2 = f[0]
	for i in 6:
		var t := (i + 1) / 6.0
		var b: Vector2 = (f[0] as Vector2) * (1.0 - t) * (1.0 - t) + (f[1] as Vector2) * 2.0 * t * (1.0 - t) + (f[2] as Vector2) * t * t
		var h := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		var d := p.distance_to(a + (b - a) * h)
		if d < best.x:
			best = Vector2(d, (i + h) / 6.0)
		a = b
	return best


# ---------------- the beard (the same mask is in SHADER) ----------------

static func beard_line(az: float) -> float:
	var strap := -0.118 + 0.016 * smoothstep(0.35, 0.9, az) + 0.024 * smoothstep(0.85, 1.2, az) + 0.084 * smoothstep(1.12, 1.36, az)
	var cheek := -0.07 + 0.018 * smoothstep(0.4, 0.85, az) + 0.026 * smoothstep(0.8, 1.15, az) + 0.026 * smoothstep(1.1, 1.32, az)
	return lerpf(strap, cheek, _f("beard_full"))


static func beard_sd(q: Vector3) -> float:
	var y := q.y
	var az := atan2(absf(q.x), q.z)
	var sd := beard_line(az) - y if _f("beard_strap") > 0.5 else -1.0
	if _f("beard_ring") > 0.5:
		var low := smoothstep(-0.075, -0.108, y)
		var cx := (_f("m_xl") + _f("m_xr")) * 0.5 * (1.0 - low)
		var ex := (q.x - cx) / lerpf((_f("m_xl") - _f("m_xr")) * 0.5 + 0.0075, 0.036, low)
		var ey := (y - MOUTH_Y + 0.006) / 0.052
		sd = maxf(sd, minf(minf(NOSE_Y - 0.0115, edges(q.x).x + 0.0095) - y, (1.0 - sqrt(ex * ex + ey * ey)) * 0.035))
	sd = minf(sd, off_lips(q.x, y) - 0.0016)
	var nz := q.z + DC.z - M.neck_zc(y + DC.y)
	sd = minf(sd, Vector2(q.x, nz / 1.05).length() - 0.085)
	return minf(sd, (1.45 + 0.1 * smoothstep(-0.03, -0.09, y) - az) * 0.1)


static func beard_th(q: Vector3) -> float:
	var th := _f("beard")
	if th <= 0.0:
		return 0.0
	var sd := beard_sd(q)
	if sd <= 0.0:
		return 0.0
	var ax := absf(q.x)
	th *= 1.0 + 0.75 * g2(q.x, q.y - CHIN_Y + 0.004, 0.03, 0.03) - 0.25 * smoothstep(-0.04, 0.0, q.y)
	th *= 1.0 - 0.33 * smoothstep(MOUTH_Y - 0.006, MOUTH_Y + 0.004, q.y) * (1.0 - smoothstep(0.036, 0.05, ax))
	th *= 1.0 + 0.24 * (K.noise2(atan2(ax, q.z) * 9.0 + (1.7 if q.x < 0.0 else 0.0), q.y * 70.0) - 0.5)
	return maxf(th, 0.0008) * smoothstep(0.0, lerpf(0.003, lerpf(0.02, 0.0055, smoothstep(MOUTH_Y - 0.014, MOUTH_Y - 0.004, q.y) * smoothstep(0.05, 0.042, ax)), _f("beard_soft")), sd)


# ---------------- the face ----------------

# The skin's surface the way `d` points (from HEAD_C): MF's skull and face with his own features pushed out of it.
static func _head_r(d: Vector3, fast := false) -> Vector3:
	return _to_neck(_bare_r(d, fast))


# The jaw's underside and the skull's run down into the neck: the head and the neck's tube (M.NECK, with his own `neck`) are
# melted into one surface, which lies on the tube below the jaw and slips inside it near y 1.95, where both have the same
# slope, normal and paint. (Two shapes stuck through each other showed a hard line from the chin under the ear to the nape.)
const MELT_F := 0.024        # how wide the melt is under the jaw
const MELT_B := 0.036        # ...and under the back of the skull
static var _melt := 0.0      # (how far the last point was melted, 0..1: the soft shade under the jaw is painted by it)
static func _to_neck(p: Vector3) -> Vector3:
	_melt = 0.0
	var l := p.length()
	var d := p / l
	if d.y > -0.12:
		return p
	var s := maxf(sqrt(1.0 - d.y * d.y), 0.02)
	var k := lerpf(MELT_B, MELT_F, smoothstep(-0.45, 0.25, d.z / s)) * smoothstep(-0.12, -0.4, d.y) + 1e-4
	if l > 0.105 / s + k:
		return p
	# (where the ray leaves the tube, an ellipse round a line leaning a little forward: a few times over, as the radius changes with height)
	var c0 := (DC.z - M.neck_zc(DC.y)) / 1.05
	var vz := (d.z - 0.06 * d.y) / 1.05
	var qa := d.x * d.x + vz * vz
	var y := -0.1
	var t := 0.0
	for i in 4:
		var r := _neck_r(y)
		t = (-c0 * vz + sqrt(maxf(c0 * c0 * vz * vz - qa * (c0 * c0 - r * r), 0.0))) / maxf(qa, 1e-6)
		t = minf(t, -0.152 / d.y)
		y = d.y * t
	var h := maxf(k - absf(l - t), 0.0) / k
	_melt = h * h
	var out := maxf(l, t) + h * h * k * 0.25
	return d * (out - 0.008 * smoothstep(-0.135, -0.15, d.y * out) / maxf(s, 0.3))


# The neck's radius `y` over HEAD_C as the head's skin lies on it: a hair outside the tube.
static func _neck_r(y: float) -> float:
	var yy := y + DC.y
	return K.curve(M.NECK, minf(yy, 2.04)) + _f("neck") * smoothstep(1.945, 2.01, yy) + 0.0008


# The head alone, without the neck.
static func _bare_r(d: Vector3, fast := false) -> Vector3:
	var p := MF.surface_fast(d, _face) if fast else MF.surface(d, _face)
	# (the skin's lowest rows stop inside the figure's neck instead of running on down it)
	if p.y < -0.15:
		p *= -0.15 / p.y
	if d.z > 0.0:
		p.z += _shape(p) * smoothstep(0.1, 0.6, d.z)
		if not (fast and p.y > 0.05):
			p.z += _push(p) * smoothstep(0.25, 0.75, d.z)
	if _f("dome") != 0.0:
		p += d * _f("dome") * exp(-pow(d.angle_to(Vector3(0.0, 0.8, 0.6)) / 0.42, 2.0))
	if _f("knobs") > 0.0:
		p += p.normalized() * _knobs(p) * _f("knobs")
	p += p.normalized() * beard_th(p)
	return p + _warp(p)


# His profile, pushed forward (z): the big forms, before the features.
static func _shape(p: Vector3) -> float:
	var x := p.x
	var y := p.y
	var ax := absf(x)
	var z := -_f("slope") * smoothstep(0.03, 0.12, y)
	z -= _f("nasion") * g2(x, y - 0.013, 0.016, 0.009)
	z -= _f("scoop") * g2(x, y + 0.011, 0.01, 0.012)
	z += _f("tip") * g2(x, y - NOSE_Y - 0.0005, 0.0105, 0.0085)
	# (how far the whole nose stands out: its tip most, its bridge half as far)
	z += _f("nose_out") * (g2(x, y - NOSE_Y - 0.002, 0.0135, 0.0125) + 0.45 * g2(x, y - NOSE_Y - 0.021, 0.0105, 0.0115))
	# (a round end to every nose, not a wedge's point: less at the very tip, more just under it)
	z += 0.0036 * g2(x, y - NOSE_Y + 0.0068, 0.0092, 0.0046) - 0.0018 * g2(x, y - NOSE_Y - 0.0008, 0.006, 0.0046)
	z += _f("lips_out") * g2(x, y - MOUTH_Y - 0.001, 0.034, 0.021)
	z += _f("lip_lo_out") * g2(x, y - MOUTH_Y + 0.012, 0.03, 0.012)
	z += _f("chin_out") * g2(x, y - CHIN_Y - 0.001, 0.03, 0.017)
	z += _f("jowl") * g2(ax - 0.05, y + 0.088, 0.018, 0.018)
	var old := maxf(_f("age") - 0.4, 0.0)
	if old > 0.0:
		# (what the years do: the bags under the eyes, the cheeks a little flatter over them)
		z += 0.0022 * old * g2(ax - 0.041, y + 0.0095, 0.014, 0.0042) - 0.002 * old * g2(ax - 0.044, y + 0.019, 0.016, 0.0045)
	return z


# A bare skull's own forms, small and soft: the ridges the temples' muscle runs from, the two bosses of the forehead, the
# back's bump over the neck.
static func _knobs(p: Vector3) -> float:
	var d := p.normalized()
	var ax := absf(d.x)
	var over := smoothstep(0.03, 0.06, p.y)
	var ridge := (ax - 0.60 + 0.1 * d.y) / 0.05
	var v := 0.0022 * exp(-ridge * ridge) * over * smoothstep(-0.6, 0.0, d.z)
	v -= 0.0016 * exp(-pow((ax - 0.74 + 0.1 * d.y) / 0.08, 2.0)) * over * smoothstep(-0.3, 0.2, d.z)
	v += 0.0018 * g2(absf(p.x) - 0.036, p.y - 0.075, 0.022, 0.02) * smoothstep(0.0, 0.05, p.z)
	v += 0.0016 * g2(p.x, p.y - 0.004, 0.06, 0.04) * smoothstep(-0.03, -0.1, p.z)
	v += 0.0012 * sin(p.x * 31.0 + 1.0) * sin(p.z * 27.0) * smoothstep(0.08, 0.13, p.y)
	return v


# Where a point of the face goes for his own proportions: longer, broader, crooked. (UV2 carries the x and y of it to
# SHADER, which paints the face as if nothing had moved.)
static func _warp(p: Vector3) -> Vector3:
	var w := Vector3.ZERO
	var x := p.x
	var y := p.y
	var ax := absf(x)
	if y > 0.06 or p.z < -0.08:
		return w
	var s := 1.0 if x >= 0.0 else -1.0
	var wz := smoothstep(-0.03, 0.065, p.z)
	var nl := _f("nose_l")
	w.y -= (nl * smoothstep(0.014, NOSE_Y, y) + (_f("face_l") - nl) * smoothstep(NOSE_Y - 0.004, CHIN_Y + 0.006, y)) * wz
	var nose := smoothstep(0.075, 0.105, p.z)
	w.y += _f("tip_up") * g2(x, y - NOSE_Y - 0.001, 0.013, 0.0095) * nose
	w.x += s * _f("nose_x") * smoothstep(0.0, 0.012, ax) * smoothstep(0.034, 0.018, ax) * exp(-pow((y - NOSE_Y + 0.002) / 0.014, 2.0)) * nose
	w.x += _f("crook") * exp(-pow((y + 0.009) / 0.0115, 2.0)) * smoothstep(0.03, 0.01, ax) * nose
	w.x += s * _f("cheek_x") * smoothstep(0.04, 0.07, ax) * exp(-pow((y + 0.012) / 0.027, 2.0)) * smoothstep(-0.05, 0.02, p.z)
	var jd := exp(-pow((p.z + 0.008) / 0.042, 2.0)) * smoothstep(-0.04, -0.085, y) * smoothstep(-0.16, -0.125, y) * smoothstep(0.045, 0.065, ax)
	w.y -= _f("jaw_drop") * jd
	return w


# The skin's point over (x, y) of the unwarped face (what edges() and the paint speak of).
static func _at(x: float, y: float) -> Vector3:
	var d := Vector3(x, y, 0.14)
	for k in 4:
		var p := _head_r(d.normalized())
		p -= _warp(p - _warp(p))
		d.x += x - p.x
		d.y += y - p.y
	return _head_r(d.normalized())


static func _push(p: Vector3) -> float:
	var x := p.x
	var y := p.y
	var ax := absf(x)
	var z := 0.0
	# the features that make him himself
	z += _f("ridge") * g2(ax - 0.03, y - 0.0275, 0.026, 0.0085)
	z += _f("bump") * g2(x, y - 0.002 - _f("bump_y"), 0.0085, 0.013)
	z += _f("nose_w") * g2(ax - 0.0135, y - NOSE_Y + 0.0035, 0.0062, 0.0068)
	z += _f("cheek") * g2(ax - 0.062, y + 0.008, 0.02, 0.013)
	z -= _f("hollow") * g2(ax - 0.06, y + 0.045, 0.017, 0.02)
	z -= _f("cleft") * g2(x, y - CHIN_Y - 0.004, 0.003, 0.009)
	if y > 0.02 or y < -0.13:
		return z
	# the philtrum
	var e := edges(x)
	var ph := smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.013, y) * smoothstep(e.x, e.x + 0.004, y)
	z += 0.0008 * exp(-pow((ax - 0.0042) / 0.0018, 2.0)) * ph - 0.0005 * exp(-pow(x / 0.002, 2.0)) * ph
	# the lips, rolling in at their inner edges, thinning to nothing toward the corners
	var t := _t(x)
	var inm := smoothstep(0.0, 0.1, t) * smoothstep(1.0, 0.9, t) * smoothstep(0.0, 0.75, pow(maxf(4.0 * t * (1.0 - t), 0.0), 0.6))
	var hu := maxf((e.x - e.y) * 0.5, 0.0008)
	var hl := maxf((e.z - e.w) * 0.5, 0.0008)
	z += (0.0008 + 0.29 * _f("lip_up")) * exp(-pow((y - e.y - hu) / (hu + 0.0016), 2.0)) * inm
	z += (0.0008 + 0.33 * _f("lip_low")) * exp(-pow((y - e.z + hl) / (hl + 0.002), 2.0)) * inm
	var g := e.y - e.z
	if g > 0.0004:
		z -= 0.0011 * smoothstep(0.0, 0.003, g) * (1.0 - smoothstep(0.0, g * 0.5 + 0.0014, absf(y - (e.y + e.z) * 0.5))) * inm
	else:
		z -= 0.0008 * exp(-pow((y - e.y) / 0.001, 2.0)) * inm
	# the corners tucked in, softly; the hollow under the lower lip
	z -= 0.0018 * g2(x - _f("m_xl") - 0.001, y - mline(_f("m_xl")), 0.005, 0.0046)
	z -= 0.0018 * g2(x - _f("m_xr") + 0.001, y - mline(_f("m_xr")), 0.005, 0.0046)
	z -= 0.0014 * g2(x, y - edges(0.0).w + 0.005, 0.016, 0.0036)
	# the cheeks bunched by the smile, and the folds beside it
	z += _f("cheek_l") * g2(x - 0.049, y + 0.034, 0.019, 0.016)
	z += _f("cheek_r") * g2(x + 0.049, y + 0.034, 0.019, 0.016)
	var left := x > 0.0
	var k := _f("fold_l") if left else _f("fold_r")
	if k > 0.0:
		var fd := _fold_d(Vector2(ax, y), fold(left))
		z -= 0.0019 * k * exp(-pow(fd.x / 0.0042, 2.0)) * sin(PI * clampf(fd.y * 0.86 + 0.1, 0.0, 1.0))
	return z


# ---------------- the hair's shell ----------------

static func _line(az: float) -> float:
	return K.profile(st["table"], az)


# How much of the long top a direction is (1 the top and the front's long hair, 0 the short sides). Also in SHADER.
static func _top_w(d: Vector3, y: float, line: float) -> float:
	var az := atan2(absf(d.x), d.z)
	var ty := float(st["top_y"])
	if str(st["flow"]) == "buzz":   # (one length all over: the front's long hair would meet the sides in a seam)
		return smoothstep(ty - 0.2, ty + 0.4, d.y)
	return maxf(smoothstep(ty, ty + 0.26, d.y), smoothstep(0.95, 0.6, az) * smoothstep(line - 0.002, line + 0.009, y))


# The shell over the scalp: under the skin below the hairline, crossing it just over that line.
static func _cap_r(d: Vector3, fast := true) -> Vector3:
	var p := _head_r(d, fast)
	var az := atan2(absf(p.x), p.z)
	var line := _line(az)
	var clip := str(st["flow"]) == "buzz"      # (clippered: it grows out of the skin over a finger's width, no step)
	var mm := smoothstep(line - 0.004, line + (0.013 if clip else lerpf(0.003, 0.016, smoothstep(1.55, 1.95, az))), p.y)   # (behind the ears it thins out to its edge)
	if mm <= 0.0:
		return p - d * 0.005
	var sd: Array = st["side"]
	var tp: Array = st["top"]
	var side_v := lerpf(sd[0], sd[1], smoothstep(line, maxf(K.profile(FADE, az), line + 0.004) + 0.02, p.y))
	var top_v := lerpf(lerpf(tp[2], tp[1], smoothstep(-0.9, -0.1, d.z)), tp[0], smoothstep(0.0, 0.75, d.z))
	top_v *= smoothstep(line - 0.004, line + 0.03, p.y) * 0.45 + 0.55
	var vol := lerpf(side_v, top_v, _top_w(d, p.y, line))
	if not clip:
		vol *= 0.9 + 0.2 * K.noise2(az * 4.2 + (3.1 if d.x < 0.0 else 0.0), d.y * 5.5)
	return p + d * lerpf(-0.005, vol, mm)


# Where the hairline crosses the head going up the way `dir` (level) points: its elevation.
static func _line_e(dir: Vector3, drop := 0.0) -> float:
	var want := _line(atan2(absf(dir.x), dir.z)) - drop
	var lo := -PI * 0.5
	var hi := PI * 0.5
	for k in 20:
		var mid := (lo + hi) * 0.5
		if _head_r(dir * cos(mid) + Vector3.UP * sin(mid), true).y < want:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


static func _hair_mesh() -> ArrayMesh:
	if _mine().has("hair_mesh"):
		return _mine()["hair_mesh"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_HAIR)
	var pts := PackedVector3Array()
	var lat := int(st.get("shell_n", [18, 80])[0])
	var lon := int(st.get("shell_n", [18, 80])[1])
	var rows := []
	for i in lat + 1:
		rows.append([])
	for j in lon:
		var ph := TAU * j / lon
		var dir := Vector3(sin(ph), 0, cos(ph))
		var e0 := _line_e(dir, 0.007)
		for i in lat + 1:
			var e := lerpf(e0, PI * 0.5, pow(float(i) / lat, 1.45))
			var p: Vector3 = DC + _cap_r(dir * cos(e) + Vector3.UP * sin(e), false)
			rows[i].append(p)
			pts.append(p)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true)
	var n := 0
	for s: Dictionary in st["sets"]:
		for d: Vector3 in _roots(s):
			b.group()
			if s.get("coil", false):
				_coil(b, d, s, n, pts)
			else:
				_lock(b, d, s, n, pts)
			n += 1
	if st.has("locs"):
		L.build(b, func(d: Vector3) -> Vector3: return _head_r(d, true), func(d: Vector3) -> float:
			var p := _head_r(d, true)
			return p.y - _line(atan2(absf(p.x), p.z)), DC, st["locs"], pts)
	_mine()["hair_pts"] = pts
	_mine()["hair_mesh"] = b.commit()
	return _mine()["hair_mesh"]


# ---------------- the locks ----------------

static func _h(i: int, k: float) -> float:
	return K.hash1(i * 1.37 + k * 11.3 + 0.7)


static func _roots(s: Dictionary) -> Array:
	var out := []
	if s.has("row"):
		var r: Array = s["row"]
		var n: int = r[0]
		for i in n:
			var a := lerpf(-float(r[1]), float(r[1]), (i + 0.5 + 0.5 * (_h(i, 3.0 + float(r[2]) * 7.0) - 0.5)) / n)
			var dir := Vector3(sin(a), 0, cos(a))
			var e := _line_e(dir) + float(r[2]) * (0.9 + 0.25 * _h(i, 4.0))
			out.append(dir * cos(e) + Vector3.UP * sin(e))
		return out
	var f: Array = s["fib"]
	for i in int(f[0]):
		var y := 1.0 - (i + 0.5) / float(f[0]) * 1.25
		var a := 2.39996 * i
		var r := sqrt(maxf(1.0 - y * y, 0.0))
		var d := (Vector3(sin(a) * r, y, cos(a) * r) + Vector3(_h(i, 1.0) - 0.5, _h(i, 2.0) - 0.5, _h(i, 5.0) - 0.5) * 0.06).normalized()
		if d.y < float(f[2]) or d.y > float(f[3]):
			continue
		var p := _head_r(d, true)
		var az := atan2(absf(p.x), p.z)
		if az < float(s.get("behind", -1.0)) and d.y < 0.86:
			continue
		if az > float(s.get("front", 9.0)):
			continue
		var over := float(f[1])
		if s.has("temple"):   # (short at the temples: nothing long hanging in front of the ears)
			over = maxf(over, float(s["temple"]) * smoothstep(1.45, 1.1, az))
		if s.get("ears", false) and az < 1.95:
			over = maxf(over, 0.046 * smoothstep(0.85, 1.1, az))   # (nothing springing out right on top of an ear)
		if p.y > _line(az) + over:
			out.append(d)
	return out


# The way the hair grows at `d` (along the skin).
static func _flow(d: Vector3, s: Dictionary) -> Vector3:
	var v := Vector3.ZERO
	match str(s.get("flow", st["flow"])):
		"comb":     # (the sides combed back, and down behind)
			v = Vector3(0.0, -0.3 - 1.5 * smoothstep(0.0, -0.75, d.z), -1.0)
		"over":     # (off the parting on top, combed back lower down)
			var side := smoothstep(-0.12, 0.12, d.x - float(st["part"])) * 2.0 - 1.0
			v = Vector3(side, -0.2, -0.6).lerp(Vector3(0.0, -0.3 - 1.5 * smoothstep(0.0, -0.75, d.z), -1.0), smoothstep(0.93, 0.74, d.y))
		"back":
			v = Vector3(0.0, d.z, -d.y) + Vector3(0.0, -0.35, -1.0) * absf(d.x)
			v += Vector3(0.0, -0.8, 0.0) * smoothstep(-0.2, -0.8, d.z)
		"part":
			var side := smoothstep(-0.12, 0.12, d.x - float(st["part"])) * 2.0 - 1.0
			var behind := smoothstep(0.1, -0.7, d.z)
			v = Vector3(side * (1.0 - 0.8 * behind), -0.25 * absf(d.x) - 1.3 * behind, -0.5)
		_:
			var w: Vector3 = st["whorl"]
			v = d * d.dot(w) - w
			v = v.normalized() if v.length() > 0.02 else Vector3(0, 0, 1)
	if s.get("against", false):
		v = -v   # (brushed up off the forehead, against the way it grows)
	v = v + (s.get("pull", Vector3.ZERO) as Vector3)
	v -= d * v.dot(d)
	return v.normalized() if v.length() > 1e-4 else d.cross(Vector3.RIGHT).normalized()


static func _lock(b, d0: Vector3, s: Dictionary, i: int, pts: PackedVector3Array) -> void:
	var n: int = s.get("seg", [7, 6])[0]
	var sides: int = s.get("seg", [7, 6])[1]
	var len_ := float(s["len"]) * (0.75 + 0.5 * _h(i, 6.0))
	var w0 := float(s["w"]) * (0.8 + 0.45 * _h(i, 7.0))
	var h0 := float(s["h"]) * (0.8 + 0.4 * _h(i, 8.0))
	var lift: Array = s["lift"]
	var wander := float(s.get("wander", 0.0)) * (_h(i, 9.0) * 2.0 - 1.0)
	var turn := float(s.get("turn", 0.0)) * (_h(i, 10.0) * 2.0 - 1.0)
	var blunt := float(s.get("blunt", 0.0))
	var up_k := 0.55 + 0.9 * _h(i, 11.0)
	if str(st["flow"]) == "whorl":
		up_k *= 1.0 - 0.75 * smoothstep(0.86, 0.96, d0.dot(st["whorl"]))   # (lying flat round the whorl, no spikes)
	var rise := float(s.get("rise", 0.0)) * up_k
	var fall := float(s.get("fall", 0.0)) * up_k
	var glow := 0.0
	if float(st.get("glow", 0.0)) > 0.0 and _h(i, 12.0) < float(st["glow"]):
		glow = 0.6 + 0.4 * _h(i, 13.0)
	b.paint(Color(_h(i, 14.0), glow, _h(i, 15.0), 1.0 - float(s.get("soft", 0.0))), P_LOCK)
	var path := []
	var nor := []
	var d := d0
	if s.has("stop"):
		# (short hair: a lock ends at the hairline, this far over it, and none runs on over an ear or down the neck)
		for k in 9:
			d = (d + _flow(d, s).rotated(d, wander + turn * k / 8.0) * len_ / 8.0).normalized()
			var p := _head_r(d, true)
			if p.y < _line(atan2(absf(p.x), p.z)) + float(s["stop"]):
				if k < 3:
					return
				len_ *= k / 8.0
				break
		d = d0
	for k in n + 1:
		var t := float(k) / n
		var cap := _cap_r(d)
		var skin := _head_r(d, true)
		if cap.length() < skin.length() + 0.0015:
			cap = skin + d * 0.0015
		var l := float(lift[0]) * (1.0 - smoothstep(0.0, 0.35, t)) + float(lift[1]) * sin(PI * minf(t, 1.0) * 0.75) * up_k + float(lift[2]) * t * t * up_k
		path.append(DC + cap + d * l + Vector3.UP * (rise * pow(t, 1.6) - fall * t * t))
		nor.append(d)
		var v := _flow(d, s).rotated(d, wander + turn * t)
		d = (d + v * len_ / n).normalized()
	var rings := []
	for k in n + 1:
		var t := float(k) / n
		var tg: Vector3 = ((path[mini(k + 1, n)] as Vector3) - (path[maxi(k - 1, 0)] as Vector3)).normalized()
		var side: Vector3 = tg.cross(nor[k]).normalized()
		var up := side.cross(tg).normalized()
		var tail := smoothstep(lerpf(0.3, 0.72, blunt), 1.0, t)
		var w := w0 * (0.6 + 0.4 * smoothstep(0.0, 0.25, t)) * (1.0 - lerpf(0.94, 0.8, blunt) * tail)
		var h := h0 * (0.45 + 0.55 * smoothstep(0.0, 0.3, t)) * (1.0 - 0.82 * tail)
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			var sn := sin(a)
			ring.append((path[k] as Vector3) + side * cos(a) * w + up * (sn * h if sn > 0.0 else sn * h * 0.45))
		rings.append(ring)
		if t < 0.6:
			pts.append(path[k])
	b.tube(rings, false)


# A little coil standing on the shell.
static func _coil(b, d: Vector3, s: Dictionary, i: int, pts: PackedVector3Array) -> void:
	b.paint(Color(_h(i, 14.0), 0.0, _h(i, 15.0), 1.0), P_COIL)
	var c := DC + _cap_r(d)
	var ax := (d + Vector3(_h(i, 1.0) - 0.5, _h(i, 2.0) - 0.5, _h(i, 3.0) - 0.5) * 0.9).normalized()
	var u := ax.cross(Vector3(0.3, 0.2, 0.93)).normalized()
	var v := ax.cross(u)
	var k_ := lerpf(0.55, 1.0, smoothstep(0.33, 0.68, d.y))   # (smaller toward the short sides, so they run into them)
	var r := float(s["r"]) * (0.8 + 0.45 * _h(i, 4.0)) * k_
	var h := float(s["h"]) * (0.75 + 0.5 * _h(i, 5.0)) * k_
	var turns := float(s["turns"]) * (0.85 + 0.3 * _h(i, 6.0))
	var sp := 1.0 if _h(i, 7.0) < 0.5 else -1.0
	var a0 := TAU * _h(i, 8.0)
	var n := int(ceil(turns * 6.0))
	var path := []
	for k in n + 1:
		var t := float(k) / n
		var a := a0 + sp * TAU * turns * t
		path.append(c + ax * (h * t - 0.006) + (u * cos(a) + v * sin(a)) * r * (1.0 - 0.35 * t))
	var tube := float(s["tube"]) * lerpf(0.4, 1.0, k_)
	b.round_tube(path, ax, 4, func(t: float) -> float: return tube * (1.0 - 0.6 * smoothstep(0.7, 1.0, t)), false)
	pts.append(c + d * h * 0.5)


# ---------------- the head: skin, ears, neck, fangs ----------------

static func _skin_mesh() -> ArrayMesh:
	if _mine().has("skin_mesh"):
		return _mine()["skin_mesh"]
	var b := K.Bag.new()
	b.use(_skin_weights)
	b.paint(Color(1, 1, 1), P_SKIN)
	# rows closest through the mouth, the nose and the eyes, columns closest at the front
	var nc := 70
	var ths := _spread(71, 0.0, PI, func(th: float) -> float:
		return 3.0 * exp(-pow((th - 1.12) / 0.17, 2.0)) + 1.3 * exp(-pow((th - 0.72) / 0.2, 2.0)) + 1.0 + 2.4 * smoothstep(0.25, 0.5, th) * smoothstep(2.2, 1.9, th) + 1.4 * exp(-pow((th - 1.62) / 0.12, 2.0)))
	var phs := _spread(nc, -PI, PI, func(ph: float) -> float:
		return 0.9 * exp(-pow(ph / 0.42, 4.0)) + 1.0 + 2.6 * exp(-pow(ph / 0.85, 2.0)) + 1.4 * exp(-pow(ph / 0.35, 2.0)))
	var rows := []
	var pts := PackedVector3Array()
	for th: float in ths:
		var row := []
		for j in nc:
			var ph: float = phs[j]
			row.append(DC + _bare_r(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))))
		rows.append(row)
	_soften(rows, ths)
	var shade := PackedFloat32Array()
	for row: Array in rows:
		for j in nc:
			var q := _to_neck((row[j] as Vector3) - DC)
			row[j] = DC + q
			pts.append(row[j])
			shade.append(_melt * smoothstep(-0.138, -0.118, q.y) * smoothstep(-0.05, 0.03, q.z))
	# (UV2: how far each point was moved by _warp, which the paint undoes)
	var moved := []
	for r: Array in rows:
		var u := []
		for p: Vector3 in r:
			var q := p - DC
			var w := _warp(q)
			for k in 3:
				w = _warp(q - w)
			u.append(Vector2(w.x, w.y))
		moved.append(u)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true, [], moved)
	for i in shade.size():
		b.col[i].r = 1.0 - shade[i]     # (the shade where the jaw's underside runs into the neck)
	_mine()["skin_pts"] = pts
	b.use(K.HEAD)
	for s: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 0.85), P_SKIN)
		_ear(b, s)
	if _f("fang") > 0.0:
		for s: float in [-1.0, 1.0]:
			b.group()
			_fang(b, s)
	if _f("tusk") > 0.0:
		for s: float in [-1.0, 1.0]:
			b.group()
			_tusk(b, s)
	# the neck, down into the torso's sheath (M.NECK), skinned chest-to-head as the figure's neck is (COLOR.a 0.5: plain
	# skin in SHADER, so where the torso's sheath dives into it the two are one colour)
	b.group()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 0.5), P_SKIN)
	var nv0: int = b.v.size()
	M.neck(b, 1.985, 7, 48)     # (its top hidden inside the head's skin, which lies on it from there up: _to_neck)
	if _f("neck") > 0.0:
		# (a thick neck: it swells out of any collar up to the jaw)
		for i in range(nv0, b.v.size()):
			var p: Vector3 = b.v[i]
			var c := Vector3(0.0, p.y, M.neck_zc(p.y))
			b.v[i] = p + (p - c).normalized() * _f("neck") * smoothstep(1.945, 2.01, p.y)
	_mine()["skin_mesh"] = _neck_normals(M.true_normals(b, b.commit()))
	return _mine()["skin_mesh"]


# The head's skin moves with the head, and where it lies on the neck the way the neck does.
static func _skin_weights(p: Vector3) -> Dictionary:
	var q := p - DC
	var r := Vector2(p.x, (p.z - M.neck_zc(p.y)) / 1.05).length()
	var k := smoothstep(-0.095, -0.125, q.y) * smoothstep(0.03, 0.012, r - _neck_r(q.y))
	if k <= 0.0:
		return {"head": 1.0}
	var w := M.body_weights(p)
	var out := {"head": 1.0 - k}
	for n in w:
		out[n] = float(out.get(n, 0.0)) + float(w[n]) * k
	return out


# Where the head's skin slips into the neck's tube it has the tube's own normals, so no line shows there.
static func _neck_normals(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var part: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	for i in v.size():
		var y := v[i].y - DC.y
		if y > -0.115 or c[i].a < 0.97 or part[i * 4 + 3] > 0.5:
			continue
		var z := (v[i].z - M.neck_zc(v[i].y)) / 1.05
		var k := smoothstep(-0.115, -0.134, y) * smoothstep(0.012, 0.003, Vector2(v[i].x, z).length() - _neck_r(y))
		n[i] = n[i].lerp(M._neck_normal(v[i].y, atan2(z, v[i].x)), k).normalized()
	arr[Mesh.ARRAY_NORMAL] = n
	var out_m := ArrayMesh.new()
	out_m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out_m


# The jaw's side under the ear and the cheek in front of it eased (MF's lower face is clipped to its outline there, which
# leaves a level crease from the ear forward that catches the light): a few rounds of averaging over the grid; nothing in
# front of the mouth's corners, nothing at the jaw's lower edge, nothing behind the ears (_even_back).
static func _soften(rows: Array, ths: Array) -> void:
	var n: int = rows[0].size()
	for pass_ in 14:
		var next := []
		for r in rows:
			next.append(r.duplicate())
		for i in range(1, rows.size() - 1):
			for j in n:
				var p: Vector3 = (rows[i][j] as Vector3) - DC
				var k := smoothstep(0.62, 0.95, atan2(absf(p.x), p.z)) * smoothstep(2.0, 1.5, atan2(absf(p.x), p.z)) * smoothstep(-0.112, -0.085, p.y) * smoothstep(0.045, 0.01, p.y)
				if k > 0.0:
					next[i][j] = (rows[i][j] as Vector3).lerp(((rows[i - 1][j] as Vector3) + (rows[i + 1][j] as Vector3)
							+ (rows[i][(j + 1) % n] as Vector3) + (rows[i][(j + n - 1) % n] as Vector3)) * 0.25, 0.6 * k)
		for i in rows.size():
			rows[i] = next[i]
	_even_back(rows, ths)


# Under and behind the ears the same level crease runs on to the nape. There every column of the skin is evened with a
# curve fitted through the rows round each point (a parabola, so the round of the skull is kept: averaging dented it).
static func _even_back(rows: Array, ths: Array) -> void:
	var n: int = rows[0].size()
	for pass_ in 2:
		var next := []
		for r in rows:
			next.append(r.duplicate())
		for i in range(6, rows.size() - 6):
			for j in n:
				var p: Vector3 = (rows[i][j] as Vector3) - DC
				var k := smoothstep(1.25, 1.7, atan2(absf(p.x), p.z)) * smoothstep(-0.125, -0.095, p.y) * smoothstep(0.06, 0.03, p.y)
				if k <= 0.0:
					continue
				# least squares of the distance over the angle, about this row
				var m0 := 0.0
				var m1 := 0.0
				var m2 := 0.0
				var m3 := 0.0
				var m4 := 0.0
				var b0 := 0.0
				var b1 := 0.0
				var b2 := 0.0
				for q in range(-6, 7):
					var x := (float(ths[i + q]) - float(ths[i])) / 0.3
					if absf(x) >= 1.0:
						continue
					var w := (1.0 - x * x) * (1.0 - x * x)
					var y := ((rows[i + q][j] as Vector3) - DC).length()
					m0 += w
					m1 += w * x
					m2 += w * x * x
					m3 += w * x * x * x
					m4 += w * x * x * x * x
					b0 += w * y
					b1 += w * x * y
					b2 += w * x * x * y
				var det := m0 * (m2 * m4 - m3 * m3) - m1 * (m1 * m4 - m2 * m3) + m2 * (m1 * m3 - m2 * m2)
				if absf(det) < 1e-9:
					continue
				var fit := (b0 * (m2 * m4 - m3 * m3) - m1 * (b1 * m4 - m3 * b2) + m2 * (b1 * m3 - m2 * b2)) / det
				next[i][j] = DC + p.normalized() * lerpf(p.length(), fit, k)
		for i in rows.size():
			rows[i] = next[i]


# An ear: turned out and a little forward, the top leaning back; a rolled rim, a soft bowl, a lobe; `ear` draws its top
# out into a point, up and back.
static func _ear(b, s: float) -> void:
	var k := _f("ear_k")
	var c := DC + MF.EAR * Vector3(s, 1, 1) + Vector3(s * 0.4 * _f("ear_out"), _f("ear_y"), 0.0)
	var out := Vector3(s, 0.0, 0.3 + 40.0 * _f("ear_out")).normalized()
	var up := Vector3(0.0, 1.0, -0.22 * _f("ear_lean")).normalized()
	up = (up - out * up.dot(out)).normalized()
	var fwd := out.cross(up) * s
	var pt := _f("ear")
	b.blob(c, 10, 14, func(d: Vector3) -> Vector3:
		var u := d.x * s
		var v := d.y
		var w := d.z
		var lobe := lerpf(0.76, 1.0, smoothstep(-0.9, 0.1, v))
		if v > 0.0:
			lobe *= 1.0 - 0.5 * minf(pt, 1.0) * smoothstep(0.2, 1.0, v)
		var rr := v * v + w * w
		var bowl := 0.0062 * maxf(0.0, 1.0 - rr / 0.5) if u > 0.0 else 0.0
		var rim := 0.0016 * exp(-pow((rr - 0.75) / 0.12, 2.0)) if u > 0.0 else 0.0
		var tip := pt * pow(maxf(v, 0.0), 3.0)
		return (out * (u * 0.012 - bowl + rim + 0.003 + 0.004 * pt + 0.026 * tip) + up * (v * 0.03 + 0.022 * tip)
				+ fwd * (w * 0.0175 * lobe - 0.008 * _f("ear_lean") * tip)) * k)


# A small fang: a curved tooth from under the upper lip down over the lower one.
static func _fang(b, s: float) -> void:
	b.paint(Color(1, 1, 1), P_FANG)
	var x := s * 0.0145 + (_f("m_xl") + _f("m_xr")) * 0.35
	var e := edges(x)
	var len_ := 0.0105 * _f("fang")
	var y0 := e.y + 0.0016
	var up := _at(x, y0)
	var sh := up - Vector3(x, y0, up.z)      # (where his own proportions put it)
	var z0 := up.z
	var rings := []
	for k in 6:
		var t := k / 5.0
		var y := y0 - (len_ + 0.0016) * t
		var c := DC + Vector3(x - s * 0.0006 * t, y, maxf(z0, _at(x, y).z) + 0.0007) + sh
		var r := 0.0026 * pow(maxf(1.0 - pow(t, 1.7), 0.0), 0.8) + 0.00012
		var ring := []
		for j in 8:
			var a := TAU * j / 8
			ring.append(c + Vector3(cos(a) * r, 0.0, sin(a) * r * 0.8))
		rings.append(ring)
	b.tube(rings, false)


# A small tusk: thick at its root inside the lower lip, up and a little out over the upper one; his right one chipped.
static func _tusk(b, s: float) -> void:
	b.paint(Color(0.92, 0.86, 0.72), P_FANG)
	var x := s * 0.0205 + (_f("m_xl") + _f("m_xr")) * 0.5
	var y0 := edges(x).z - 0.0028
	var len_ := 0.015 * _f("tusk") * (1.0 if s > 0.0 else 0.74)
	var a := _at(x, y0)
	var lip := _at(x, edges(x).x)
	var base := a.z - 0.0012
	var z1 := maxf(lip.z + 0.0036, base + 0.001)
	var rings := []
	for k in 8:
		var t := k / 7.0
		var c := DC + Vector3(a.x + s * 0.0034 * t * t, a.y + (len_ + 0.0028) * t, lerpf(base, z1, smoothstep(0.0, 0.55, t)) - 0.0012 * t * t)
		var r := 0.0041 * pow(maxf(1.0 - pow(t, 2.2), 0.0), 0.75) + 0.0002
		if s < 0.0:
			r = 0.0041 * lerpf(1.0, 0.62, t) if k < 7 else 0.0004
			if k == 7:
				c.y -= 0.0022
		var ring := []
		for j in 9:
			var an := TAU * j / 9
			ring.append(c + Vector3(cos(an) * r, (0.0011 * sin(an * 2.0 + 1.0) if s < 0.0 and k == 6 else 0.0), sin(an) * r * 0.85))
		rings.append(ring)
	b.tube(rings, false)


# ---------------- the material ----------------

const NUMS := ["eye_w", "eye_up", "eye_lo", "eye_tilt", "eye_round", "iris", "slit", "eye_glow", "socket", "lash", "age", "brow_y",
		"brow_tilt", "brow_arch", "brow_w", "brow_w2", "brow_l", "brow_cock", "m_xr", "m_xl", "gap", "g0", "g1", "ge", "lip_up", "lip_low",
		"cheek_l", "cheek_r", "fold_l", "fold_r", "freckles", "sun", "contour", "stubble", "beard", "beard_full", "beard_strap", "beard_ring", "beard_soft", "beard_salt", "crease", "scar"]


# What the lips and so on are of the skin, when he wears another skin than his own.
const RESKIN := {"tan": Vector3(0.93, 0.87, 0.83), "lids": Vector3(0.78, 0.68, 0.67), "lips": Vector3(0.76, 0.52, 0.52),
		"lips_low": Vector3(0.83, 0.61, 0.61), "blush": Vector3(0.98, 0.76, 0.74)}
# (of a deep skin: rosier and as light as it or lighter, or the mouth and lids sink into the dark)
const RESKIN_DEEP := {"tan": Vector3(1.02, 0.94, 0.9), "lids": Vector3(0.84, 0.74, 0.72), "lips": Vector3(1.06, 0.74, 0.76),
		"lips_low": Vector3(1.34, 0.98, 0.98), "blush": Vector3(1.3, 0.92, 0.84)}


# How deep a skin is (0 light .. 1 deep). Also in SHADER.
static func deep(c: Color) -> float:
	return smoothstep(0.44, 0.27, c.r * 0.3 + c.g * 0.6 + c.b * 0.1)


static func material(skin_hex := "") -> ShaderMaterial:
	var params := {}
	var pal := PAL.duplicate()
	for k in o["pal"]:
		pal[k] = o["pal"][k]
	var cols := {}
	for k in pal:
		cols[k] = Color(pal[k])
	var seen: bool = o["skin_seen"]
	var worn := Color(pal["skin"])
	cols["skin"] = worn if seen else worn.srgb_to_linear()
	if skin_hex != "":
		# (another skin: his lips, lids and blush are that skin's own, warmer and darker; a demon's darker still)
		worn = Color(skin_hex)
		var c := worn if seen else worn.srgb_to_linear()
		var dim := 1.0 - 0.25 * _f("socket")
		for k in RESKIN:
			var m: Vector3 = (RESKIN[k] as Vector3).lerp(RESKIN_DEEP[k], deep(c))
			var by := dim if k != "tan" else 1.0
			cols[k] = Color(c.r * m.x * by, c.g * m.y * by, c.b * m.z * by)
		cols["skin"] = c
		# (dark brows would sink into a deep skin: deeper still; a grey man's stay light on it)
		var br: Color = cols["brows"]
		if br.get_luminance() < 0.2:
			for k in ["brows", "lashes"]:
				cols[k] = (cols[k] as Color).lerp(Color((cols[k] as Color).r * 0.35, (cols[k] as Color).g * 0.32, (cols[k] as Color).b * 0.32), deep(c))
	for k in cols:
		params[k + "_col"] = (cols[k] as Color).linear_to_srgb()
	if not seen:
		params["skin_col"] = worn   # (as it stands: skin_cycle.gd knows a moving skin by it)
	for k in NUMS:
		params[k] = _f(k)
	var bc := _bc()
	params["m_line"] = Vector3(MOUTH_Y + _f("m_y0"), bc.x, bc.y)
	params["eye_at"] = MF.EYE + Vector2(_f("eye_x"), _f("eye_y"))
	for left: bool in [true, false]:
		for i in 3:
			params["f%s%d" % ["l" if left else "r", i]] = fold(left)[i]
	var hl := PackedVector2Array()
	for i in 18:
		var r: Array = st["table"][mini(i, st["table"].size() - 1)]
		hl.append(Vector2(float(r[0]) + (0.001 * i if i >= st["table"].size() else 0.0), r[1]))
	params["hline"] = hl
	params["fade_lo"] = float(st["fade"])
	params["top_y"] = float(st["top_y"])
	params["shell"] = float(st["shell"])
	params["flow"] = {"back": 0.0, "whorl": 1.0, "part": 2.0, "coil": 3.0, "buzz": 4.0}[st["flow"]]
	params["whorl"] = st["whorl"]
	return K.material("man_head", _code(), params)


static func _table(name: String, t: Array) -> String:
	var a := []
	for r in t:
		a.append("vec2(%.4f, %.4f)" % [r[0], r[1]])
	return "const vec2 %s[%d] = vec2[%d](%s);\n" % [name, t.size(), t.size(), ", ".join(a)]


static func _code() -> String:
	if not _cache.has("@code"):
		var c := "const vec3 DC = vec3(%.5f, %.5f, %.5f);\nconst vec3 DRV = vec3(%.5f, %.5f, %.5f);\n" % [DC.x, DC.y, DC.z, HEAD_R.x, HEAD_R.y, HEAD_R.z]
		var e := DC + MF.EAR
		c += "const vec3 EAR = vec3(%.5f, %.5f, %.5f);\nconst float NOSE_Y = %.5f;\nconst float MOUTH_Y = %.5f;\nconst float CHIN_Y = %.5f;\n" \
				% [e.x, e.y, e.z, NOSE_Y, MOUTH_Y, CHIN_Y]
		var u := ""
		for k in PAL:
			u += "uniform vec3 %s_col;\n" % k
		for k in NUMS:
			u += "uniform float %s;\n" % k
		_cache["@code"] = SHADER.replace("$UNIFORMS", u).replace("$CONSTS", c + _table("FADE", FADE))
	return _cache["@code"]


const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
$UNIFORMS
uniform vec3 m_line; uniform vec2 eye_at;
uniform vec2 fl0; uniform vec2 fl1; uniform vec2 fl2; uniform vec2 fr0; uniform vec2 fr1; uniform vec2 fr2;
uniform vec2 hline[18];
uniform float fade_lo; uniform float top_y; uniform float shell; uniform float flow; uniform vec3 whorl;
varying vec3 rp;
varying float part;
varying vec4 vcol;
varying float along_m;

$CONSTS

vec3 unit(vec3 v, vec3 fb) { float l2 = dot(v, v); return l2 > 1e-20 ? v * inversesqrt(l2) : fb; }
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }

void vertex() {
	part = CUSTOM0.w;
	rp = CUSTOM0.xyz;
	vcol = COLOR;
	along_m = UV2.x;
	// (the face is painted where it was before his own proportions moved it: man_head.gd's _warp)
	if (part < 0.5 && COLOR.a > 0.97) { rp.xy -= UV2; }
}

float pw(float x, float y) { return pow(abs(x), y); }
uint hu(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v.x ^= v.x >> 16u; v.y ^= v.y >> 16u; v.z ^= v.z >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v.x ^ v.y ^ v.z;
}
// (an integer hash: lattice corners are whole numbers; other callers' fractions are told apart at 1/64)
float h3(vec3 p) { return float(hu(uvec3(ivec3(floor(p * 64.0 + 0.5)))) & 16777215u) / 16777215.0; }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float soft_in(float d, float s) { float fw = max(fwidth(d), 1e-5) + s; return 1.0 - smoothstep(-fw, fw, d); }
float seg_d(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }

vec3 strand_dir(vec3 pos, vec3 n, float v) {
	vec3 dp1 = dFdx(pos);
	vec3 dp2 = dFdy(pos);
	vec3 t = cross(dp2, n) * dFdx(v) + cross(n, dp1) * dFdy(v);
	float l = length(t);
	return l > 1e-14 ? t / l : unit(cross(n, vec3(1.0, 0.0, 0.0)), vec3(0.0, 1.0, 0.0));
}

// Kajiya-Kay along the strands: a soft band of sheen across them, never a hot spot
float kk(vec3 t, vec3 n, vec3 v, vec3 l, float shift, float ex) {
	vec3 ts = unit(t + n * shift, t);
	vec3 h = unit(l + v, n);
	float th = dot(ts, h);
	return pw(sqrt(max(1.0 - th * th, 0.0)), ex) * smoothstep(-0.1, 0.35, dot(n, l));
}
// ---- the mouth (gloat_face.gd's curves)
float mt(float x) { return clamp((x - m_xr) / (m_xl - m_xr), 0.0, 1.0); }
float mline(float x) { float xx = clamp(x, m_xr, m_xl); return m_line.x + m_line.y * xx + m_line.z * xx * xx; }
vec4 edges(float x) {
	float t = mt(x);
	float y = mline(x);
	float u = clamp((t - g0) / (g1 - g0), 0.0, 1.0);
	float g = gap * pw(4.0 * u * (1.0 - u), ge);
	float full = pw(max(4.0 * t * (1.0 - t), 0.0), 0.6);
	float bow = 0.0009 * exp(-pw((abs(x) - 0.0056) / 0.0034, 2.0)) - 0.0007 * exp(-pw(x / 0.0024, 2.0));
	float iu = y + g * 0.4;
	float il = y - g * 0.6;
	return vec4(iu + (lip_up + bow) * full, iu, il, il - lip_low * full);
}
float off_lips(float x, float y) { vec4 e = edges(x); return max(max(y - e.x, e.w - y), max(x - m_xl, m_xr - x)); }
// the fold beside the mouth: (distance from it, how far along)
vec2 fold_d(vec2 p, vec2 a, vec2 b, vec2 c) {
	vec2 best = vec2(1.0, 0.0);
	vec2 q0 = a;
	for (int i = 1; i <= 6; i++) {
		float t = float(i) / 6.0;
		vec2 q1 = a * (1.0 - t) * (1.0 - t) + b * 2.0 * t * (1.0 - t) + c * t * t;
		vec2 d = q1 - q0;
		float h = clamp(dot(p - q0, d) / dot(d, d), 0.0, 1.0);
		float l = length(p - q0 - d * h);
		if (l < best.x) { best = vec2(l, (float(i) - 1.0 + h) / 6.0); }
		q0 = q1;
	}
	return best;
}

// how deep his skin is (0 light .. 1 deep): on a deep skin the forms are drawn with warm light, not with more dark
float deep_k() { return smoothstep(0.44, 0.27, dot(skin_col, vec3(0.3, 0.6, 0.1))); }
vec3 lift(vec3 c, float k) { return c * (1.0 + 0.34 * k) + vec3(0.05, 0.026, 0.014) * k; }
vec3 skin_base(vec3 p) { return skin_col * (0.985 + 0.03 * n3(p * 140.0)); }

// ---- the beard's mask (man_head.gd's beard_sd); full: with the whole cheek (for the stubble)
float beard_line(float az, float full) {
	float strap = -0.118 + 0.016 * smoothstep(0.35, 0.9, az) + 0.024 * smoothstep(0.85, 1.2, az) + 0.084 * smoothstep(1.12, 1.36, az);
	float cheek = -0.07 + 0.018 * smoothstep(0.4, 0.85, az) + 0.026 * smoothstep(0.8, 1.15, az) + 0.026 * smoothstep(1.1, 1.32, az);
	return mix(strap, cheek, full);
}
float beard_sd(vec3 q, float full, float strap, float ring) {
	float y = q.y;
	float az = at2(abs(q.x), q.z);
	float sd = strap > 0.5 ? beard_line(az, full) - y : -1.0;
	if (ring > 0.5) {
		float low = smoothstep(-0.075, -0.108, y);
		float cx = (m_xl + m_xr) * 0.5 * (1.0 - low);
		float ex = (q.x - cx) / mix((m_xl - m_xr) * 0.5 + 0.0075, 0.036, low);
		float ey = (y - MOUTH_Y + 0.006) / 0.052;
		sd = max(sd, min(min(NOSE_Y - 0.0115, edges(q.x).x + 0.0095) - y, (1.0 - sqrt(ex * ex + ey * ey)) * 0.035));
	}
	sd = min(sd, off_lips(q.x, y) - 0.0016);
	float nz = q.z + DC.z - (-0.006 + 0.012 * (y + DC.y - 1.84) / 0.2);
	sd = min(sd, length(vec2(q.x, nz / 1.05)) - 0.085);
	return min(sd, (1.45 + 0.1 * smoothstep(-0.03, -0.09, y) - az) * 0.1);
}

// the beard's hair: coarse, clumped, falling down and a little out; ragged at its edge
vec4 beard_hair(vec3 p, vec3 q) {
	float bsd = beard_sd(q, beard_full, beard_strap, beard_ring);
	float az = at2(abs(q.x), q.z);
	float rag = 0.0048 * (n3(vec3(az * 34.0, q.y * 110.0, 3.0)) - 0.5) + 0.0028 * (n3(p * 1300.0) - 0.5);
	float cov = smoothstep(-0.0008, 0.0008, bsd + rag * 0.45);
	if (beard_soft > 0.0) {
		// (hair by hair: single hairs at the edge, thicker and thicker inward)
		float hr = 0.65 * n3(vec3(az * 330.0, q.y * 90.0, 11.0)) + 0.35 * n3(p * 1100.0);
		hr = mix(hr, 0.5, smoothstep(0.4, 1.2, length(fwidth(p)) * 900.0));
		float lipz = smoothstep(MOUTH_Y - 0.014, MOUTH_Y - 0.004, q.y) * smoothstep(0.05, 0.042, abs(q.x));   // (the moustache is narrow: it fills in at once)
		float dn = clamp((bsd + 0.003) / mix(0.019, 0.0072, lipz), 0.0, 1.0);
		cov = mix(cov, smoothstep(0.0, 0.42, dn - (1.0 - hr) * 0.62 + 0.1 * dn) * smoothstep(-0.004, 0.0, bsd), beard_soft);
	}
	if (cov <= 0.0) { return vec4(0.0); }
	float sa = az * 70.0 + q.y * 30.0 * sign(q.x);
	float wob = 0.35 * n3(vec3(q.y * 160.0, az * 9.0, 1.0));
	float cl = fract(sa + wob);
	float tone = 0.8 + 0.26 * n3(vec3(az * 26.0, q.y * 80.0, 5.0)) + 0.08 * h3(vec3(floor(sa + wob), 5.0, 2.0));
	float fine = n3(vec3(az * 900.0, q.y * 220.0, 7.0));
	tone = mix(tone, 0.92, smoothstep(0.3, 1.0, fwidth(sa)));
	fine = mix(fine, 0.5, smoothstep(0.3, 1.0, length(fwidth(p)) * 900.0));
	vec3 col = mix(hair_dark_col, beard_col, 0.66 + 0.34 * fine) * tone * (0.95 + 0.05 * sin(cl * 3.1416));
	col = mix(col, col * 1.12, smoothstep(0.004, 0.0, bsd) * 0.6);
	col = mix(col, hair_light_col * (0.72 + 0.28 * fine), beard_salt * smoothstep(-0.078, -0.1, q.y) * smoothstep(0.052, 0.012, abs(q.x)) * (0.55 + 0.45 * n3(vec3(az * 60.0, q.y * 30.0, 8.0))));
	return vec4(col, cov * (0.75 + 0.25 * smoothstep(0.0, 0.004, bsd)));
}

// ---- the hair's shell
float hl_tab(float az) {
	float y = hline[0].y;
	for (int i = 0; i < 17; i++) { if (az > hline[i].x) { float k = clamp((az - hline[i].x) / (hline[i + 1].x - hline[i].x), 0.0, 1.0); y = mix(hline[i].y, hline[i + 1].y, k * k * (3.0 - 2.0 * k)); } }
	return y;
}
float fade_tab(float az) {
	float y = FADE[0].y;
	for (int i = 0; i < 9; i++) { if (az > FADE[i].x) { float k = clamp((az - FADE[i].x) / (FADE[i + 1].x - FADE[i].x), 0.0, 1.0); y = mix(FADE[i].y, FADE[i + 1].y, k * k * (3.0 - 2.0 * k)); } }
	return y;
}
float top_w(vec3 q, float line) {
	vec3 dn = unit(q / DRV, vec3(0.0, 1.0, 0.0));
	float az = at2(abs(dn.x), dn.z);
	if (flow > 3.5) { return smoothstep(top_y - 0.2, top_y + 0.4, dn.y); }
	return max(smoothstep(top_y, top_y + 0.26, dn.y), smoothstep(0.95, 0.6, az) * smoothstep(line - 0.002, line + 0.009, q.y));
}
// the long hair between the locks: strands `sa` across, `al` along, the way this cut grows
vec3 top_hair(vec3 q, out float al, out float fine) {
	float sa;
	float yb = q.y + 0.06;
	if (flow < 0.5) {
		sa = at2(q.x, yb);
		al = at2(length(vec2(q.x, yb)), q.z);
	} else if (flow < 1.5) {
		vec3 u = unit(cross(whorl, vec3(1.0, 0.0, 0.0)), vec3(0.0, 0.0, 1.0));
		vec3 v = cross(whorl, u);
		sa = at2(dot(q, v), dot(q, u));
		al = acos(clamp(dot(unit(q, whorl), whorl), -1.0, 1.0));
	} else if (flow < 2.5) {
		sa = at2(q.z, yb);
		al = at2(length(vec2(q.z, yb)), q.x);
	} else if (flow > 3.5) {
		// clipped short all over: fine grain, no strands
		float gr = n3(q * 1700.0);
		gr = mix(gr, 0.5, smoothstep(0.4, 1.2, length(fwidth(q)) * 1700.0));
		al = q.y * 40.0;
		// (and a coarser grain of short strokes, for as far off as a face is looked at: without it the head wears a smooth cap)
		vec3 sq = q * vec3(560.0, 250.0, 560.0);
		float st = mix(n3(sq), 0.5, smoothstep(0.7, 1.7, length(fwidth(sq))));
		st = clamp(0.5 + (st - 0.5) * 1.7, 0.0, 1.0);
		fine = 0.5 * (gr + st);
		return mix(hair_dark_col, hair_col, 0.1 + 0.3 * gr + 0.6 * st);
	} else {
		// coils packed together: each cell a little ring, dark in its middle and between
		vec3 g = q * mix(190.0, 125.0, smoothstep(0.0, 0.08, q.y));
		vec3 gi = floor(g - 0.5);
		float d1 = 9.0;
		float id = 0.0;
		for (int i = 0; i < 8; i++) {
			vec3 cc = gi + vec3(float(i & 1), float((i >> 1) & 1), float(i >> 2));
			float hh = h3(cc);
			float dd = length(cc + 0.5 + (vec3(hh, fract(hh * 37.0), fract(hh * 91.0)) - 0.5) * 0.7 - g);
			if (dd < d1) { d1 = dd; id = hh; }
		}
		float far_c = smoothstep(0.25, 0.9, length(fwidth(g)));
		float ring = mix(exp(-pw((d1 - 0.36) / 0.17, 2.0)), 0.45, far_c);
		al = q.y * 40.0 + d1 * 3.0;
		fine = ring;
		return mix(hair_dark_col, hair_col, 0.3 + 0.5 * ring) * (0.72 + 0.24 * ring + 0.12 * id);
	}
	float wob = 0.05 * (n3(vec3(al * 7.0, sa * 3.0, 2.0)) - 0.5);
	float lk = (sa + wob) * 12.0;
	float tone = mix(0.8 + 0.3 * h3(vec3(floor(lk), 3.0, 7.0)), 0.95, smoothstep(0.25, 0.8, fwidth(lk)));
	if (flow > 1.5) { tone = mix(tone, 0.96, 0.65); }   // (fine combed hair: no broad stripes)
	float s1 = (sa + wob * 0.6) * 160.0;
	float g1_ = mix(h3(vec3(floor(s1), 2.0, 5.0)) * (0.8 + 0.2 * sin(fract(s1) * 3.1416)), 0.5, smoothstep(0.3, 0.9, fwidth(s1)));
	fine = g1_;
	return mix(hair_dark_col, hair_col, 0.55 + 0.45 * fine) * tone;
}
// the short sides: fine hairs lying down and back
vec3 side_hair(vec3 p, out float fine) {
	float k = 1500.0;
	float a = p.y + 0.45 * p.z;
	float sn = n3(vec3(p.x * k, a * k * 0.9, (p.z - 0.45 * p.y) * 300.0));
	sn = mix(sn, 0.5, smoothstep(0.4, 1.2, length(fwidth(p)) * k));
	float big = n3(vec3(p.x * 200.0, a * 260.0, (p.z - 0.45 * p.y) * 60.0));
	fine = sn;
	return mix(hair_dark_col, hair_col, 0.3 + 0.35 * sn + 0.3 * big);
}
// its colour and cover, on the skin and on the shell alike (so where the two cross nothing changes)
vec4 scalp(vec3 p, vec3 q, out float wt, out float al, out float fine) {
	float az = at2(abs(q.x), q.z);
	float line = hl_tab(az);
	float top = max(fade_tab(az), line + 0.004);
	if (flow > 3.5) { top = line + mix(0.014, 0.075, smoothstep(0.75, 1.25, az)); }
	wt = top_w(q, line);
	float jit = 0.0018 * (n3(vec3(az * 26.0, 1.0, 2.0)) - 0.5) + 0.0012 * (n3(vec3(az * 90.0, 5.0, 1.0)) - 0.5);
	float dl = q.y - line - jit + 0.0012 * (n3(p * 2600.0) - 0.5);
	float fw = max(fwidth(dl), 1e-5);
	float hl = smoothstep(-0.002 - fw, 0.002 + fw, dl);
	float fade = mix(fade_lo, 1.0, smoothstep(line, top, q.y));
	float grain = 0.75 + 0.5 * n3(p * 1600.0);
	float a = clamp(fade * mix(grain, 1.0, fade * fade), 0.0, 1.0);
	if (flow > 3.5) {
		// (clipped: the hairline itself is loose, single hairs, and a little scalp shows all over)
		float hr = n3(p * 1500.0);
		hr = mix(hr, 0.5, smoothstep(0.4, 1.2, length(fwidth(p)) * 1500.0));
		hl = smoothstep(-0.003, 0.009, dl + 0.007 * (hr - 0.5));
		vec3 sp = p * vec3(620.0, 280.0, 620.0);
		float st = mix(n3(sp + 7.0), 0.5, smoothstep(0.7, 1.7, length(fwidth(sp))));
		a = clamp(fade * (0.5 + 0.36 * hr + 0.5 * st), 0.0, 0.96);
	} else {
		a = mix(a, 1.0, wt);
	}
	float f1;
	float f2;
	vec3 t = top_hair(q, al, f1) * shell;
	vec3 s = side_hair(p, f2);
	if (flow > 2.5) { s = mix(s, t, flow > 3.5 ? 1.0 : 0.65); }
	fine = mix(f2, f1, wt);
	return vec4(mix(s, t, wt), hl * a);
}

// ---- the eyes: t -1 at the inner corner .. 1 the outer
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return eye_up * pw(k, eye_round) + (0.0007 + eye_tilt) * t - 0.0004; }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return -eye_lo * pw(k, 0.85) + (0.0012 + eye_tilt) * t + 0.0008; }

vec4 eye(vec2 q, float side, out float wet, out float lit) {
	wet = 0.0;
	lit = 0.0;
	float W = eye_w;
	float t = clamp(q.x / W, -1.0, 1.0);
	float up = lid_up(t);
	float lo = lid_lo(t);
	float din = max(max(q.y - up, lo - q.y), abs(q.x) - W);
	vec3 col = vec3(0.0);
	float cov = 0.0;
	if (din < 0.004) {
		vec3 white = white_col * (1.0 - 0.14 * smoothstep(0.4, 1.0, abs(t)));
		white = mix(white, white * vec3(0.72, 0.66, 0.64), smoothstep(-0.0065, 0.0, q.y - up));
		vec2 ic = vec2(0.0004 * side, 0.0008);
		vec2 iq = (q - ic) / vec2(iris, iris * 1.037);
		float r = length(iq);
		float ang = at2(iq.y, iq.x);
		// the iris: darker at its rim, warmer round the pupil, fine streaks, lit from below
		vec3 ir = mix(eyes_col * 1.25, eyes_col * 0.72, smoothstep(-0.9, 0.9, iq.y) * 0.75);
		float streak = 0.5 + 0.5 * sin(ang * 29.0 + sin(ang * 5.0) * 2.0);
		ir *= 0.82 + 0.3 * streak * smoothstep(0.3, 0.85, r);
		ir = mix(ir, hazel_col, (1.0 - smoothstep(0.3, 0.62, r)) * 0.8);
		ir = mix(ir, eyes_ring_col, smoothstep(0.78, 0.98, r));
		float pr = mix(r, length(vec2(iq.x * 2.7, iq.y * 0.52)), slit);
		float pupil = 1.0 - smoothstep(0.29, 0.34, pr);
		ir = mix(ir, vec3(0.02, 0.018, 0.016), pupil);
		// (the upper lid's shade over it)
		ir *= 1.0 - 0.3 * smoothstep(-0.0045, 0.0, q.y - up);
		float in_iris = inside(r - 1.0);
		col = mix(white, ir, in_iris);
		lit = in_iris * (1.0 - pupil) * (1.0 - smoothstep(0.7, 1.0, r)) * inside(din);
		vec2 h1 = ic + vec2(-0.0032 * side, 0.0035);
		vec2 h2 = ic + vec2(0.0029 * side, -0.003);
		float glint = inside(length(q - h1) - 0.0019);
		glint = max(glint, inside(length(q - h2) - 0.0008) * 0.7);
		col = mix(col, vec3(1.0), glint * in_iris);
		wet = 1.0;
		cov = inside(din);
	}
	// the lash line: a firm dark upper line, thickening to the outer corner; a soft lower one; the lid's crease
	float lw = mix(0.0014, 0.0024, smoothstep(-0.5, 1.0, t)) * lash;
	float ln = band(q.y - up - lw * 0.42, lw * 0.58) * (1.0 - smoothstep(W * 0.97, W * 1.05, abs(q.x)));
	float low_line = band(q.y - lo + 0.0003, 0.0004) * smoothstep(-0.6, 0.3, t) * (1.0 - smoothstep(W * 0.9, W, abs(q.x))) * 0.5;
	float crease_l = band(q.y - up - 0.0036 + 0.0014 * t * t, 0.0005) * (1.0 - smoothstep(0.5, 0.95, abs(t + 0.05))) * 0.34 * crease;
	col = mix(col, lashes_col, ln);
	cov = max(cov, ln);
	col = mix(col, lashes_col * 1.5 + 0.05, low_line * (1.0 - cov));
	cov = max(cov, low_line);
	col = mix(col, skin_col * mix(vec3(0.7, 0.6, 0.56), vec3(0.62, 0.48, 0.46), deep_k()), crease_l * (1.0 - cov));
	cov = max(cov, crease_l);
	return vec4(col, cov);
}

vec3 face(vec3 base, vec3 p, inout float rough, inout float spec, inout float lit) {
	vec2 f = p.xy - DC.xy;
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec3 c = base;
	float dk = deep_k();
	// a deep skin's own light: warm over the middle of the face, the planes that look up and forward, richer round the edge
	if (dk > 0.0) {
		float mid = exp(-pw(f.x / 0.062, 2.0) - pw((f.y - 0.05) / 0.034, 2.0)) * 0.55
				+ exp(-pw((ax - 0.05) / 0.03, 2.0) - pw((f.y + 0.018) / 0.024, 2.0)) * 0.75
				+ exp(-pw(f.x / 0.012, 2.0) - pw((f.y + 0.012) / 0.034, 2.0)) * 0.5
				+ exp(-pw(f.x / 0.03, 2.0) - pw((f.y - CHIN_Y - 0.004) / 0.016, 2.0)) * 0.5
				+ exp(-pw(f.x / 0.03, 2.0) - pw((f.y - MOUTH_Y - 0.018) / 0.008, 2.0)) * 0.3;
		c = mix(c, lift(c, 1.0), min(mid, 1.0) * dk * 0.62);
		c = mix(c, c * vec3(0.94, 0.84, 0.82), dk * 0.5 * smoothstep(0.075, 0.11, ax));
	}
	// a touch more sun across the nose and the cheekbones, the forehead
	float sn = exp(-pw(f.x / 0.07, 2.0) - pw((f.y + 0.012) / 0.03, 2.0)) * 0.7 + exp(-pw(f.x / 0.05, 2.0) - pw((f.y - 0.06) / 0.025, 2.0)) * 0.3;
	c = mix(c, tan_col, sn * sun);
	// freckles over the nose and the cheeks
	if (freckles > 0.0) {
		float fz = exp(-pw(f.x / 0.062, 4.0) - pw((f.y + 0.014) / 0.02, 2.0));
		float fr = smoothstep(0.66, 0.78, n3(p * 330.0)) * 0.8 + smoothstep(0.7, 0.8, n3(p * 610.0 + 7.0)) * 0.6;
		c = mix(c, c * vec3(0.74, 0.58, 0.48), clamp(fr, 0.0, 1.0) * fz * freckles * 0.7);
	}
	// contour: the sides of the face and the temples turn away, a soft shade under the cheekbones
	c *= 1.0 - 0.1 * contour * smoothstep(0.08, 0.115, ax) * smoothstep(0.02, -0.08, f.y);
	c *= 1.0 - 0.12 * contour * smoothstep(0.08, 0.105, ax) * smoothstep(0.02, 0.06, f.y);
	float cb = f.y + 0.008 - 0.22 * (ax - 0.062);
	c = mix(c, c * vec3(0.86, 0.78, 0.76), contour * exp(-pw((ax - 0.07) / 0.026, 2.0) - pw((cb + 0.03) / 0.016, 2.0)) * 0.45);
	// light on the forehead, the bridge and tip of the nose, the cheekbones, the chin
	vec3 glow_s = mix(c * vec3(1.07, 1.05, 1.03), lift(c, 0.85), dk);
	c = mix(c, glow_s, exp(-pw(f.x / 0.034, 2.0) - pw((f.y - 0.058) / 0.022, 2.0)) * 0.4);
	c = mix(c, glow_s, exp(-pw(f.x / 0.0048, 2.0) - pw((f.y + 0.006) / 0.026, 2.0)) * 0.55);
	c = mix(c, glow_s * 1.02, exp(-pw(f.x / 0.006, 2.0) - pw((f.y - NOSE_Y - 0.003) / 0.005, 2.0)) * 0.5);
	c = mix(c, glow_s * 1.02, exp(-pw((ax - 0.07) / 0.024, 2.0) - pw(cb / 0.009, 2.0)) * 0.5);
	c = mix(c, glow_s, exp(-pw(f.x / 0.014, 2.0) - pw((f.y - CHIN_Y - 0.004) / 0.008, 2.0)) * 0.35);
	// (and its sheen: a deep skin shows its forms in what it shines back)
	float sheen = dk * max(max(exp(-pw(f.x / 0.045, 2.0) - pw((f.y - 0.056) / 0.024, 2.0)), exp(-pw(f.x / 0.006, 2.0) - pw((f.y + 0.012) / 0.03, 2.0))),
			exp(-pw((ax - 0.064) / 0.022, 2.0) - pw(cb / 0.012, 2.0)));
	rough = mix(rough, 0.47, sheen);
	spec = mix(spec, 0.47, sheen);
	// warmth in the cheeks and the nose's tip
	float bl = exp(-pw((ax - 0.056) / 0.022, 2.0) - pw((f.y + 0.026) / 0.018, 2.0));
	c = mix(c, blush_col, bl * 0.14);
	c = mix(c, blush_col, exp(-pw(f.x / 0.008, 2.0) - pw((f.y - NOSE_Y - 0.001) / 0.006, 2.0)) * 0.12);
	// the nose: a shade under its tip, the nostrils, the soft creases round its wings
	c *= 1.0 - 0.06 * exp(-pw(f.x / 0.0095, 2.0) - pw((f.y - NOSE_Y + 0.0104) / 0.0026, 2.0));
	c = mix(c, c * vec3(1.22, 1.08, 1.0), exp(-pw(f.x / 0.009, 2.0) - pw((f.y - NOSE_Y + 0.0055) / 0.0045, 2.0)) * 0.6);
	vec2 nq = vec2(ax, f.y) - vec2(0.0082, NOSE_Y - 0.0074);
	nq = vec2(nq.x * 0.94 + nq.y * 0.34, -nq.x * 0.34 + nq.y * 0.94);
	float nd = length(nq / vec2(0.0036, 0.0016)) - 1.0;
	c = mix(c, c * vec3(0.55, 0.43, 0.4), inside(nd) * 0.5);
	c *= 1.0 - 0.14 * exp(-pw(max(nd, 0.0) / 0.5, 2.0)) * (1.0 - inside(nd));
	float wing = length((vec2(ax, f.y) - vec2(0.013, NOSE_Y - 0.003)) / vec2(0.0066, 0.006));
	c = mix(c, lift(c, 0.6), dk * 0.5 * exp(-pw((wing - 0.5) / 0.35, 2.0)));
	c *= 1.0 - (0.12 + 0.1 * dk) * exp(-pw((wing - 1.05) / 0.16, 2.0)) * smoothstep(0.014, 0.018, ax) * smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.004, f.y);
	c = mix(c, c * 1.06, exp(-pw((ax - 0.0126) / 0.0035, 2.0) - pw((f.y - NOSE_Y + 0.0005) / 0.003, 2.0)) * 0.5);
	c *= 1.0 - 0.05 * exp(-pw((ax - 0.012) / 0.005, 2.0) - pw((f.y + 0.004) / 0.016, 2.0));
	// round the eyes: the lids, a demon's dark sockets, the shade under the brow
	vec2 q = vec2(ax, f.y) - eye_at;
	float lt = clamp(q.x / eye_w, -1.0, 1.0);
	float ly = q.y - lid_up(lt);
	c = mix(c, lids_col, socket * 0.75 * exp(-pw(q.x / 0.03, 4.0) - pw((q.y - 0.002) / 0.0145, 2.0)));
	c = mix(c, lids_col, smoothstep(0.008, 0.0, ly) * step(0.0, ly) * smoothstep(1.25, 0.6, abs(q.x / eye_w - 0.1)) * 0.36);
	c *= 1.0 - 0.06 * exp(-pw((q.x - 0.004) / 0.016, 2.0) - pw((q.y - 0.011) / 0.005, 2.0));
	// (a deep skin's upper lid catches the light, and the rim of the lower one)
	c = mix(c, lift(c, 1.0), dk * 0.42 * exp(-pw(q.x / 0.019, 2.0) - pw((ly - 0.0058) / 0.0026, 2.0)));
	c = mix(c, lift(c, 0.8), dk * 0.4 * exp(-pw(q.x / 0.02, 2.0) - pw((q.y + 0.0075) / 0.002, 2.0)));
	// age: crinkles at the eyes' outer corners, lines on the forehead, a soft hollow under the eyes
	if (age > 0.0) {
		vec2 oc = vec2(eye_w + 0.0028, 0.0012);
		float crk = exp(-pw(seg_d(q, oc + vec2(0.0006, 0.0012), oc + vec2(0.0072, 0.0034)) / 0.0006, 2.0)) * 0.6;
		crk = max(crk, exp(-pw(seg_d(q, oc + vec2(0.0009, -0.0004), oc + vec2(0.0084, -0.0012)) / 0.00065, 2.0)));
		crk = max(crk, exp(-pw(seg_d(q, oc + vec2(0.0004, -0.0022), oc + vec2(0.0066, -0.0054)) / 0.0006, 2.0)) * 0.6);
		c = mix(c, c * vec3(0.8, 0.72, 0.68), crk * min(age * 1.2, 0.7));
		float fh = 0.0;
		for (int i = 0; i < 3; i++) {
			float yy = 0.05 + 0.0095 * float(i) + 0.0016 * sin(f.x * 70.0 + float(i) * 2.0) - 0.9 * f.x * f.x;
			fh = max(fh, exp(-pw((f.y - yy) / 0.0009, 2.0)) * (1.0 - smoothstep(0.018, 0.04, ax)));
		}
		c = mix(c, c * vec3(0.82, 0.72, 0.68), fh * max(age - 0.35, 0.0) * 1.5);
		// (long lived in: more crinkles fanning from the corners, a soft bag under each eye with light on it)
		float old = max(age - 0.5, 0.0) * 2.0;
		if (old > 0.0) {
			float k2 = exp(-pw(seg_d(q, oc + vec2(0.001, 0.0034), oc + vec2(0.0084, 0.0082)) / 0.0006, 2.0)) * 0.7;
			k2 = max(k2, exp(-pw(seg_d(q, oc + vec2(0.0002, -0.0042), oc + vec2(0.0072, -0.0096)) / 0.0006, 2.0)) * 0.7);
			k2 = max(k2, exp(-pw(seg_d(q, oc + vec2(0.0095, -0.001), oc + vec2(0.0135, -0.0018)) / 0.0006, 2.0)) * 0.6);
			c = mix(c, c * vec3(0.8, 0.7, 0.66), k2 * min(old, 0.6));
			float bag = q.y + 0.0165 - 7.0 * q.x * q.x;
			c = mix(c, c * vec3(0.84, 0.72, 0.7), exp(-pw(bag / 0.0013, 2.0)) * smoothstep(0.024, 0.012, abs(q.x)) * old * 0.55);
			c = mix(c, c * 1.07, exp(-pw((bag - 0.0042) / 0.0026, 2.0)) * smoothstep(0.022, 0.01, abs(q.x)) * old * 0.6);
			// the cheeks' fine warm bloom
			c = mix(c, blush_col, 0.16 * old * exp(-pw((ax - 0.05) / 0.02, 2.0) - pw((f.y + 0.022) / 0.014, 2.0)) * smoothstep(0.3, 0.75, n3(p * 230.0)));
		}
		c = mix(c, c * vec3(0.86, 0.78, 0.78), exp(-pw(q.x / 0.018, 2.0) - pw((q.y + 0.0125 - 0.06 * abs(q.x)) / 0.0022, 2.0)) * age * 0.6);
	}
	// brows: drawn as fine hairs along the brow ridge; a clean gap between them
	float cock = max(brow_cock * side, 0.0);
	vec2 bq = vec2(q.x + 0.0012, q.y - brow_y - 0.0045 * cock);
	float bt = bq.x / brow_l;
	float arch = (brow_arch + 0.0035 * cock) * exp(-pw((bt - 0.3) / 0.6, 2.0)) - 0.0014 * smoothstep(0.6, 1.1, bt) + (0.0003 + brow_tilt) * bt;
	float by = bq.y - arch;
	float bw = mix(brow_w, brow_w2, smoothstep(-0.1, 1.05, bt)) * (0.72 + 0.28 * smoothstep(-1.1, -0.6, bt));
	float ang = mix(1.15, -0.06, smoothstep(-0.95, -0.35, bt));
	vec2 hd2 = vec2(cos(ang), sin(ang));
	float across = dot(vec2(bq.x, by), vec2(-hd2.y, hd2.x));
	float alongb = dot(vec2(bq.x, by), hd2);
	float hs = across * 5200.0 + 2.2 * n3(vec3(alongb * 900.0, across * 300.0, 4.0));
	float hairs = smoothstep(0.15, 0.85, 0.5 + 0.5 * sin(hs)) * (0.55 + 0.45 * n3(vec3(alongb * 1500.0, floor(hs / 6.2832), 7.0)));
	float far_b = smoothstep(0.6, 2.0, fwidth(hs));
	hairs = mix(hairs, 0.55, far_b);
	float edge = abs(by) / bw + 0.3 * (hairs - 0.5) * (1.0 - far_b);
	float brow = (1.0 - smoothstep(0.62, 1.06, edge)) * smoothstep(-1.1, -0.8, bt + 0.12 * (hairs - 0.5)) * (1.0 - smoothstep(0.92, 1.08, bt));
	brow *= (0.66 + 0.34 * hairs) * mix(0.78, 1.0, smoothstep(-1.0, -0.45, bt));
	float sc_d = 1.0;
	float sc_w = 0.0;
	if (scar > 0.0 && f.x > 0.0) {
		vec2 s0 = vec2(0.0515, 0.0545);
		vec2 s1 = vec2(0.0535, 0.0345);
		vec2 s2 = vec2(0.0548, 0.0205);
		vec2 s3 = vec2(0.0568, -0.0065);
		vec2 s4 = vec2(0.0576, -0.0195);
		vec2 sp = f + vec2(0.0005 * n3(vec3(f.y * 300.0, 1.0, 1.0)), 0.0);
		sc_d = min(min(seg_d(sp, s0, s1), seg_d(sp, s1, s2)), seg_d(sp, s3, s4));
		sc_w = 0.0012 * smoothstep(0.0565, 0.042, f.y) * smoothstep(-0.0215, -0.009, f.y) * (0.8 + 0.4 * n3(vec3(f.y * 500.0, 3.0, 1.0)));
		brow *= smoothstep(0.0011, 0.0024, sc_d);
	}
	c = mix(c, mix(brows_col * 1.7, brows_col, hairs), clamp(brow, 0.0, 1.0) * 0.95);
	if (sc_w > 0.0) {
		// (long healed: smooth and paler, a soft shade along one side)
		c *= 1.0 - 0.13 * scar * exp(-pw((sc_d - sc_w - 0.0007) / 0.0011, 2.0));
		c = mix(c, mix(skin_col, vec3(1.0, 0.78, 0.7), 0.34), soft_in(sc_d - sc_w, 0.0004) * scar * 0.8);
	}
	// the eyes
	float wet;
	float il;
	vec4 e = eye(q, side, wet, il);
	c = mix(c, e.rgb, e.a);
	lit = il * eye_glow;
	if (e.a > 0.5 && wet > 0.5) { rough = 0.18; spec = 0.3; }
	// the mouth
	vec4 le = edges(f.x);
	float mtt = mt(f.x);
	float in_m = smoothstep(0.0, 0.03, mtt) * smoothstep(1.0, 0.97, mtt) * step(m_xr, f.x) * step(f.x, m_xl);
	float g = le.y - le.z;
	float inn = soft_in(f.y - le.y, 0.0002) * soft_in(le.z - f.y, 0.0002) * in_m * smoothstep(0.0002, 0.0012, g);
	if (inn > 0.0) {
		// his upper teeth, whiter in the middle, falling into shade toward the corners and under the upper lip
		float tx = abs(f.x - (m_xl + m_xr) * 0.35);
		float n0 = 0.0;
		float n1 = 0.0094;
		float len = 0.0112;
		float tone = 1.0;
		if (tx > 0.0094) { n0 = 0.0094; n1 = 0.0167; len = 0.0109; tone = 0.98; }
		if (tx > 0.0167) { n0 = 0.0167; n1 = 0.0240; len = 0.0116; tone = 0.95; }
		if (tx > 0.0240) { n0 = 0.0240; n1 = 0.0305; len = 0.0098; tone = 0.9; }
		if (tx > 0.0305) { n0 = 0.0305; n1 = 0.0425; len = 0.0092; tone = 0.84; }
		float tu = (tx - n0) / (n1 - n0);
		vec3 tooth = teeth_col * tone * (1.0 - 0.07 * pw(abs(tu * 2.0 - 1.0), 3.0));
		tooth *= 1.0 - 0.16 * exp(-pw(min(tx - n0, n1 - tx) / 0.0004, 2.0));
		float yb = le.y + 0.0012 - len + 0.0012 * pw(abs(tu * 2.0 - 1.0), 2.5);
		vec3 dark = mouth_col * 0.35;
		vec3 ic = mix(dark, tooth, smoothstep(-0.0003, 0.0003, f.y - yb));
		ic *= 1.0 - 0.36 * smoothstep(0.0024, 0.0, le.y - f.y);
		ic *= 1.0 - 0.18 * smoothstep(0.0014, 0.0, f.y - le.z);
		ic = mix(ic, dark, smoothstep(0.84, 0.97, mtt) * 0.7 + smoothstep(0.16, 0.03, mtt) * 0.7);
		c = mix(c, ic, inn);
		if (inn > 0.5) { rough = 0.3; spec = 0.4; }
	}
	float up_l = soft_in(f.y - le.x, 0.0004) * inside(le.y - f.y) * in_m;
	float lo_l = soft_in(le.w - f.y, 0.0006) * inside(f.y - le.z) * in_m;
	c = mix(c, lips_col * (0.84 + 0.14 * smoothstep(le.y, le.x, f.y)), up_l * 0.88);
	vec3 ll = mix(lips_low_col, lips_col, smoothstep(le.z - 0.002, le.z, f.y) * 0.5);
	ll = mix(ll, ll * 1.12, exp(-pw(f.x / 0.011, 2.0) - pw((f.y - (le.z + le.w) * 0.5 - 0.0004) / 0.0017, 2.0)) * 0.5);
	c = mix(c, ll, lo_l * 0.88);
	rough = mix(rough, 0.52, max(up_l, lo_l));
	spec = mix(spec, 0.26, max(up_l, lo_l));
	c = mix(c, c * 1.04, exp(-pw((f.y - le.x - 0.0007) / 0.0008, 2.0)) * in_m * 0.5);
	c = mix(c, mouth_col, band(f.y - mline(f.x), 0.0004) * in_m * (1.0 - smoothstep(0.0004, 0.0014, g)) * 0.75);
	// the corners: a soft shade, no hard dot
	vec2 cl = vec2(f.x - m_xl, f.y - mline(m_xl));
	vec2 cr = vec2(f.x - m_xr, f.y - mline(m_xr));
	c *= 1.0 - 0.3 * exp(-pw(length(cl) / 0.0024, 2.0)) - 0.16 * exp(-pw(length(cl - vec2(0.002, 0.0)) / 0.005, 2.0));
	c *= 1.0 - 0.3 * exp(-pw(length(cr) / 0.0024, 2.0)) - 0.16 * exp(-pw(length(cr + vec2(0.002, 0.0)) / 0.005, 2.0));
	// the folds from the nose round the corners, the bunched cheeks catching the light
	vec2 fd = f.x > 0.0 ? fold_d(vec2(ax, f.y), fl0, fl1, fl2) : fold_d(vec2(ax, f.y), fr0, fr1, fr2);
	float fk = 0.28 * (f.x > 0.0 ? fold_l : fold_r) * sin(3.1416 * clamp(fd.y * 0.86 + 0.1, 0.0, 1.0));
	c = mix(c, lift(c, 1.0), dk * min(fk * 2.0, 0.6) * exp(-pw((fd.x - 0.0052) / 0.0034, 2.0)));   // (light beside the fold)
	c = mix(c, c * mix(vec3(0.62, 0.46, 0.44), vec3(0.6, 0.4, 0.36), dk), exp(-pw(fd.x / 0.0021, 2.0)) * fk * (1.0 + 0.5 * dk));
	float ck = f.x > 0.0 ? cheek_l : cheek_r;
	c = mix(c, c * vec3(1.1, 1.06, 1.04), exp(-pw((ax - 0.05) / 0.013, 2.0) - pw((f.y + 0.027) / 0.009, 2.0)) * min(ck * 140.0, 0.7));
	rough = mix(rough, 0.8, exp(-pw((ax - 0.055) / 0.022, 2.0) - pw((f.y + 0.012) / 0.013, 2.0)) * (1.0 - e.a) * 0.6);
	c *= 1.0 - 0.09 * exp(-pw(f.x / 0.015, 2.0) - pw((f.y - le.w + 0.0035) / 0.0025, 2.0));
	return c;
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.5;
	float spec = 0.42;
	vec3 back = skin_col * vec3(0.9, 0.42, 0.3) * 0.28;
	float rim = 0.2;
	vec3 emit = vec3(0.0);
	vec3 nv = unit(NORMAL, vec3(0.0, 0.0, 1.0));
	NORMAL = nv;
	vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
	vec3 lv = unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
	float fuzz = pw(1.0 - clamp(dot(nv, vv), 0.0, 1.0), 2.5);
	vec3 q = rp - DC;
	bool neck = vcol.a < 0.75;
	bool ear_skin = vcol.a > 0.75 && vcol.a < 0.95;
	float hair_a = 0.0;
	vec3 hair_c = vec3(0.0);
	float shine = 0.0;
	float metal = 0.0;
	if (part < 1.5) {
		// (the skin, and the hair's shell painted as the skin under it is, so where the two cross nothing changes)
		c = skin_base(rp);
		if (!neck && !ear_skin && q.y > -0.18 && q.z > 0.02 && abs(q.x) < 0.14) {
			float lit = 0.0;
			vec3 c0 = c;
			c = face(c, rp, rough, spec, lit);
			c = mix(c0, c, smoothstep(0.02, 0.055, q.z));   // (the face's own shading runs out over the temples, no edge)
			emit = eyes_col * lit;
		}
		if (hline[0].y > 5.0 && !neck && !ear_skin) {
			// a bare skull: skin all the way over, its tone a little uneven, a soft shine on top; two folds at the nape
			float up_k = smoothstep(0.05, 0.12, q.y);
			float mot = n3(rp * 26.0) * 0.6 + n3(rp * 61.0 + 4.0) * 0.4;
			c *= 1.0 + 0.12 * (mot - 0.5) * smoothstep(0.03, 0.08, max(q.y, -q.z - 0.02));
			c = mix(c, blush_col, 0.16 * up_k * smoothstep(0.35, 0.8, n3(rp * 17.0 + 9.0)));
			rough = mix(rough, 0.4, up_k);
			spec = mix(spec, 0.5, up_k);
		}
		if (hline[0].y > 5.0 && !ear_skin) {
			float bk = smoothstep(-0.03, -0.07, q.z) * smoothstep(0.075, 0.035, abs(q.x));
			float r1 = q.y + 0.05 - 3.0 * q.x * q.x;
			float r2 = q.y + 0.079 - 4.0 * q.x * q.x;
			c = mix(c, c * vec3(0.68, 0.54, 0.52), bk * 0.4 * max(exp(-pw(r1 / 0.0022, 2.0)), exp(-pw(r2 / 0.0022, 2.0))));
			c = mix(c, c * 1.1, bk * 0.6 * max(exp(-pw((r1 - 0.008) / 0.005, 2.0)), exp(-pw((r2 - 0.008) / 0.005, 2.0))));
		}
		vec3 eq = vec3(abs(rp.x), rp.y, rp.z) - EAR;
		if (abs(rp.x) > 0.09) {
			float er = exp(-dot(eq.yz / vec2(0.036, 0.024), eq.yz / vec2(0.036, 0.024)));
			c = mix(c, blush_col, er * 0.2);
			c *= 1.0 - 0.26 * exp(-dot(eq.yz / vec2(0.014, 0.009), eq.yz / vec2(0.014, 0.009))) * smoothstep(0.11, 0.116, abs(rp.x));
		}
		if (!neck && !ear_skin) {   // (a soft shade under the jaw, where it runs into the neck)
			float under = 1.0 - vcol.r;
			c *= 1.0 - under * vec3(0.2, 0.27, 0.29);
			back *= 1.0 - 0.8 * under;
		}
		if (!ear_skin && q.y < 0.03 && q.y > -0.2) {
			// the shave: a cool shadow in the skin that reads at a distance, fine dark hairs up close
			float st = 0.0;
			if (stubble > 0.0) { st = smoothstep(-0.014, 0.016, beard_sd(q, 1.0, 1.0, 1.0)) * smoothstep(0.0, 0.002, off_lips(q.x, q.y)) * stubble; }
			if (beard > 0.0) { st = max(st, smoothstep(-0.007, 0.0, beard_sd(q, beard_full, beard_strap, beard_ring)) * 0.5); }
			if (st > 0.0) {
				c = mix(c, mix(c * vec3(0.85, 0.85, 0.9), stubble_col, 0.24), st * 0.72);
				float k = 4200.0;
				float dots = smoothstep(0.56, 0.78, n3(rp * k));
				dots = mix(dots, 0.2, smoothstep(0.35, 1.1, length(fwidth(rp)) * k));
				c = mix(c, stubble_col, dots * st * 0.5);
				rough = mix(rough, 0.62, st);
				spec = mix(spec, 0.3, st);
			}
			if (beard > 0.0) {
				vec4 bd = beard_hair(rp, q);
				c = mix(c, bd.rgb, bd.a);
				rough = mix(rough, 0.7, bd.a);
				spec = mix(spec, 0.2, bd.a);
				rim = mix(rim, 0.35, bd.a);
			}
		}
	}
	if (part < 1.5 && !neck && !ear_skin && q.y > -0.15) {
		float wt;
		float al;
		float fine;
		vec4 h = scalp(rp, q, wt, al, fine);
		if (h.a > 0.0) {
			hair_c = h.rgb;
			hair_a = h.a;
			vec3 t_top = strand_dir(VERTEX, nv, al);
			vec3 t_side = strand_dir(VERTEX, nv, q.y);
			t_side *= sign(dot(t_side, t_top) + 1e-4);
			vec3 tf = unit(mix(t_side, t_top, wt), t_top);
			shine = (kk(tf, nv, vv, lv, -0.05, 120.0) * 0.7 + kk(tf, nv, vv, lv, 0.08, 18.0) * 0.3) * (0.7 + 0.5 * fine) * (0.35 + 0.35 * wt);
			if (flow > 3.5) { shine = 0.3 * pw(max(dot(nv, unit(lv + vv, nv)), 0.0), 14.0) * (0.5 + fine); }   // (stubble: no strands to run along)
		}
	} else if (part > 4.5 && part < 5.5) {
		// a loc: hair wound round and round it, matted, fuzzy; shade between them, light on their backs
		float seed = vcol.r;
		float m = along_m;
		float ang = UV.x * 6.2832;
		float fz = n3(rp * 420.0);
		float w = m * 120.0 + UV.x + 1.9 * n3(vec3(m * 75.0, seed * 31.0, 2.0)) + 0.7 * (fz - 0.5);
		float far_w = smoothstep(0.25, 0.8, fwidth(m) * 135.0 + 0.3 * fwidth(fz));
		far_w = max(far_w, 0.55 * n3(vec3(m * 40.0, UV.x * 2.0, seed * 17.0)));   // (matted smooth in places)
		float rid = mix(0.5 + 0.5 * cos(w * 6.2832), 0.55, far_w);
		float w2 = m * 430.0 - UV.x * 3.0 + 1.6 * n3(rp * 300.0);
		float fib = mix(0.5 + 0.5 * cos(w2 * 6.2832), 0.5, smoothstep(0.2, 0.6, fwidth(m) * 430.0));
		vec3 tn = strand_dir(VERTEX, nv, m);
		NORMAL = unit(nv + tn * 0.42 * sin(w * 6.2832) * (1.0 - far_w), nv);
		float occ = mix(1.0, 0.42 + 0.58 * smoothstep(-0.35, 0.7, sin(ang)), vcol.g);
		float tone = 0.8 + 0.4 * h3(vec3(seed * 19.0, 2.0, 6.0));
		hair_c = mix(hair_dark_col, hair_col, 0.3 + 0.5 * rid + 0.2 * fib) * tone * occ;
		hair_c = mix(hair_c, hair_light_col, (0.1 + 0.3 * vcol.b * smoothstep(0.5, 1.0, UV.y)) * rid * occ * (0.5 + 0.5 * fib));
		hair_a = 1.0;
		shine = (kk(unit(cross(nv, tn), tn), nv, vv, lv, 0.0, 14.0) * 0.5 + 0.25) * rid * occ * 0.6;
	} else if (part > 5.5 && part < 6.5) {
		// a small metal cuff, worn and warm
		float hb = 0.5 + 0.5 * n3(rp * 260.0);
		vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-vv, nv), 0.0)).xyz;
		c = metal_col * (0.5 + 0.65 * smoothstep(-0.4, 0.8, rv.y)) * (0.86 + 0.2 * hb);
		metal = 0.55;
		rough = 0.34;
		spec = 0.6;
		back = vec3(0.0);
	} else if (part > 6.5) {
		// the tie: a waxed cord wound round, its strands twisted
		float tw = fract(UV.x * 26.0 + UV.y * 9.0);
		float str = mix(0.5 + 0.5 * sin(tw * 6.2832), 0.5, smoothstep(0.3, 0.9, fwidth(UV.x * 26.0)));
		float lay = abs(sin(UV.y * 3.1416 * 4.0));
		c = tie_col * (0.5 + 0.5 * smoothstep(0.0, 0.7, lay)) * (0.78 + 0.3 * str);
		rough = 0.7;
		spec = 0.25;
		back = tie_col * 0.1;
	} else if (part > 3.5) {
		c = teeth_col * vcol.rgb;
		rough = 0.25;
		spec = 0.5;
		back = vec3(0.0);
	} else if (part > 1.5) {
		// a lock or a coil: strands along it, its own tone, dark where it lies into the hair under it, lighter tips
		bool coil = part > 2.5;
		float seed = vcol.r;
		float along = UV.y;
		float s = UV.x * (coil ? 22.0 : 60.0);
		float wob = 0.12 * sin(along * 5.0 + seed * 9.0);
		float sw = s + wob;
		float s1 = h3(vec3(floor(sw), seed * 23.0, 1.0)) * (0.82 + 0.18 * sin(fract(sw) * 3.1416));
		s1 = mix(s1, 0.5, smoothstep(0.3, 0.9, fwidth(sw)));
		float sw2 = s * 2.3 - wob;
		float s2 = mix(h3(vec3(floor(sw2), seed * 7.0, 4.0)), 0.5, smoothstep(0.2, 0.6, fwidth(sw2)));
		float fine = 0.6 * s1 + 0.4 * s2;
		float tone = 0.82 + 0.34 * h3(vec3(seed * 17.0, 3.0, 1.0));
		float up = sin(UV.x * 6.2832);
		float occ = coil ? 0.75 + 0.25 * smoothstep(0.0, 0.5, along) : mix(0.62, 0.86, 1.0 - vcol.a) + (0.38 - 0.24 * (1.0 - vcol.a)) * smoothstep(-0.2, 0.75, up);
		occ *= coil ? 1.0 : mix(0.6, 0.86, 1.0 - vcol.a) + (0.4 - 0.26 * (1.0 - vcol.a)) * smoothstep(0.0, 0.4, along);
		hair_c = mix(hair_dark_col, hair_col, 0.42 + 0.58 * fine) * tone;
		hair_c = mix(hair_c, hair_light_col, (coil ? 0.12 : 0.26) * smoothstep(0.35, 1.0, along) * vcol.b * (0.5 + 0.5 * fine));
		hair_c *= occ;
		hair_a = 1.0;
		vec3 tn = strand_dir(VERTEX, nv, along);
		shine = (kk(tn, nv, vv, lv, -0.05, 80.0) * 0.7 + kk(tn, nv, vv, lv, 0.08, 20.0) * 0.3) * (0.6 + 0.6 * fine) * occ;
		if (vcol.g > 0.0) {
			// a tip alight: red low, orange, near white at its very end, breathing slowly
			float br = 0.82 + 0.18 * sin(TIME * (1.6 + seed * 1.4) + seed * 40.0);
			float k = smoothstep(0.45, 1.0, along + 0.16 * (fine - 0.5)) * vcol.g * br;
			emit = mix(glow_col * vec3(1.0, 0.45, 0.3), mix(glow_col, vec3(1.0, 0.92, 0.66), 0.45), smoothstep(0.35, 0.95, k)) * k * 1.5;
			hair_c = mix(hair_c, glow_col * 0.6, k * 0.6);
		}
	}
	if (hair_a > 0.0) {
		vec3 hc = hair_c + hair_light_col * (shine * 0.3 + fuzz * 0.07);
		c = mix(c, hc * min(1.0, 0.86 / max(max(hc.r, hc.g), max(hc.b, 1e-3))), hair_a);
		rough = mix(rough, 0.55, hair_a);
		spec = mix(spec, 0.18, hair_a);
		rim = mix(rim, flow > 3.5 && part < 1.5 ? 0.12 : 0.3, hair_a);
		back = mix(back, hair_col * 0.25, hair_a);
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	METALLIC = metal;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
