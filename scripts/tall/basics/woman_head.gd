# Ordinary women's heads for the Basics (Ted, Dec 22: "where we're lacking is ease of mixing outfit pieces"): ONE head
# builder, driven by a dictionary of options, so each new woman is a short file (woman_angel_1.gd, woman_demon_1.gd). Every
# head sits on the women's shared skull and face (woman_face.gd, WF: read its header); the structure (design space grown
# GROW about PIVOT, the jaw that casts no shadow, the shadowless neck, the painted eyes, one smooth hair surface whose
# strands the shader draws) is season_spring_head.gd's and jess_head.gd's, the hanging hair friskers_head.gd's bob made
# general. Original faces from general traits, no one's likeness. Model space at rest: KayKit units, +Z front, +X her left.
#
#   add(sk, name, opts, skin_hex)   skin, ears, neck, hair, fangs on the skeleton (skin_hex "" = her own skin)
#   hull(opts)                      head and hair points above y 1.97 in head-bone space (crowns and horns fit to it)
#   DEFAULTS                        every option of the face (each has its comment); STYLES every hair style
#
# How the variety works:
#   - the solid: WF.sdf looked at through a small smooth warp (`_warp`: the lower face's width and length, the jaw, the
#     nose's width), with the lips swapped for ones of her own fullness, smile, smirk and parting (`_mouth`). The shader
#     paints through the same warp, so eyes, nostrils and lips always sit on their forms;
#   - the paint: lids, irises, brows, lips, blush, freckles, age are uniforms: every woman shares ONE shader;
#   - the hair (`_hair_mesh`): one closed surface from her crown down, a column for every bearing round her head. A column
#     either tucks into the skin on the hairline ("line") or hangs free and rolls under at its own height ("bottom"), as
#     "free" says for that bearing: a fringe, a bob, waves tucked behind one ear and a crop are the same surface with
#     other tables. "long" hangs drape_hair.gd's sheet from under it; "bun" and "pony" gather it at `tie`;
#   - what comes out from under that surface (woman_hair.gd): "under" soft pointed locks (a layered nape, a broken hem),
#     "coils" real corkscrew curls all over it, the ponytail's own locks.
# Everything here rides the head bone (the long sheet eases to chest and spine); the short styles end above the shoulders
# (model y 1.9 or higher), clear of collars, tops and wings.
#
# Colours: a head's colours are passed as every other woman's are (a Color into a vec3), so they come out much deeper and
# stronger than written. A colour to be SEEN as (r, g, b) is written about pow(rgb / 1.25, 1 / 2.2): see the option files.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const WF = preload("res://scripts/tall/woman_face.gd")
const DH = preload("res://scripts/tall/drape_hair.gd")
const H = preload("res://scripts/tall/basics/woman_hair.gd")

const DC := Vector3(0.0, 2.1015, 0.014)
const GROW := 1.05
const PIVOT := Vector3(0.0, 2.4, 0.014)
const HEAD_C := PIVOT + (DC - PIVOT) * GROW
const NECK := [[1.84, 0.083], [1.9, 0.078], [1.918, 0.0665], [1.95, 0.0635], [2.04, 0.063]]   # (tall_figure.gd's)
const EAR := Vector3(0.0955, -0.008, -0.026)   # an ear's middle from DC (her left)

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0      # COLOR.a 1 the head, 0.9 an ear (both grown), 0.5 the neck (model space)
const P_HAIR := 1.0      # the hair's surface (COLOR.g how freely it hangs there, COLOR.a 0), a loose lock (COLOR.a 0.3)
const P_FALL := 2.0      # drape_hair.gd's long sheet (model space)
const P_TOOTH := 3.0     # fangs

const COLOURS := {   # as seen (the shader turns them linear)
	"skin": "#e8bf9f",
	"hair": "#5a3a26", "hair_dark": "#24140c", "hair_light": "#e8c49a", "hair_tip": "#7a5236",
	"eyes": "#6a4526", "eyes_ring": "#24140a", "amber": "#a8763c", "white": "#f1f5f2",
	"brows": "#3a2418", "lashes": "#1c100a", "lids": "#a8765c",
	"lips": "#c8766c", "lips_dark": "#8a4240", "blush": "#e88a7c", "freckle": "#a8704a", "tooth": "#fbf4e6",
	"tie": "#6a5a50", "burn_a": "#ff5a1c", "burn_b": "#ffd24a",
}

const DEFAULTS := {
	# the solid
	"eye": Vector2(0.0398, 0.0056),   # an eye's middle (x: how far apart they are)
	"eye_w": 0.0258,       # an eye's half width
	"nose": 0.85,          # how far the nose stands out (0.55 a button .. 1.15)
	"nose_w": 1.0,         # its width (0.85 .. 1.3)
	"chin": 0.0,           # the chin forward / back (+-0.004)
	# (her profile, each pushed out of the face in metres)
	"bridge": 0.0,         # the nose's bridge: + a soft arch (0.002), - a scoop (-0.0016)
	"ball": 1.0,           # how big and round its tip is (0.85 .. 1.2)
	"tip": 0.0,            # + its tip turned up, - drawn down (+-0.0016)
	"brow_r": 0.0,         # the brow's ridge (+-0.002)
	"fore": 0.0,           # the forehead fuller / flatter (+-0.003)
	"cheeks": 0.0,         # soft fullness by the lips' corners (0 .. 1)
	"soft": 0.6,           # the hollow under the cheekbones filled (0 a model's .. 1 a round young face)
	"face_w": 1.0,         # the face's width from the cheekbones down (0.94 .. 1.07)
	"jaw_w": 1.0,          # the jaw's own width on top of that (0.92 .. 1.1)
	"face_l": 1.0,         # the lower face's length (0.95 .. 1.06)
	"mouth_w": 0.0218,     # the lips' half width
	"smile": 0.0052,       # how far both corners lift
	"smirk": 0.0,          # her left corner's own lift on top (negative: her right's)
	"open": 0.0,           # the lips parted by this much in the middle (teeth show from ~0.002)
	"lip_up": 1.0, "lip_lo": 1.0,     # the upper and lower lip's fullness (0.7 .. 1.4)
	"age": 0.0,            # 0 a young woman .. 1 a grandmother: smile lines, crow's feet, softer lids
	"ears": 0,             # which ears are built: 0 none (under hair), 1 her left, 2 her right, 3 both
	"ear_tip": 0.0,        # 0 round .. 1 a demon's point
	"ear_out": 0.0,        # how far the tops stand off her head (radians; 0 close-set)
	"fangs": 0.0,          # the upper fangs' length below the lip line (0 none; ~0.006)
	# the painted eyes
	"lift": 0.0016,        # the outer corners higher than the inner (cat's eyes ~0.0045, sleepy -0.001)
	"lid_h": 0.0101, "lid_p": 0.7,    # the upper lid's height over the middle, its roundness (0.5 flat-topped .. 0.9)
	"lid_lo": 0.0059,      # the lower lid's depth
	"crease": 0.0030, "crease_k": 0.45,   # the fold's height over the lash line and its strength (0: a smooth lid)
	"iris": 0.0143,        # the iris's radius
	"pupil": 1.0,          # its width (1 round .. 0.3 a slit)
	"gaze": Vector2.ZERO,  # where she looks (+x her left)
	"eye_glow": 0.0,       # the irises' own light
	"liner": 0.25,         # 0 bare lashes .. 1 winged liner
	"shadow": 0.3,         # the lids' colour's strength
	# brows (y from the usual place)
	"brow_y": 0.0, "brow_arch": 0.0054, "brow_w": 0.0045, "brow_len": 0.0268,
	"brow_slant": 0.0,     # + the inner ends drawn down (sly), - up (gentle)
	"brow_cock": 0.0,      # her left brow raised by this much
	"brow_k": 0.9,         # how dark they are drawn
	# skin
	"lip_k": 0.6, "gloss": 0.25,      # the lips' colour's strength, their shine
	"blush_k": 0.14, "freckles": 0.0, "contour": 1.0,
	"back": Vector3(0.63, 0.55, 0.5),  # the light through her skin (the angels' bodies'; the demons' is (0.42, 0.3, 0.3))
	"mole": Vector3.ZERO,  # a beauty mark (x, y from DC; z its radius, 0 none)
	# hair
	"style": "waves",      # a key of STYLES
	"style_opts": {},      # ...and what this woman changes in it
}

# ---------------- hair styles ----------------
# Tables by the signed bearing round her head (0 front, + her left, +-PI back), y in design units from DC. Model y =
# 2.087 + 1.05 y: her chin is at y -0.12, her brows at 0.03, tops of shoulders at about -0.17.
#   line     where hair meets skin (K.curve); free (K.profile) 1 where a column hangs free, 0 where it tucks in on `line`
#   bottom   how low a free column hangs (K.curve)
const LINE_COVER := [[-4.08, -0.085], [-3.1416, -0.092], [-2.2, -0.085], [-1.75, -0.07], [-1.45, -0.052], [-1.25, -0.028],
		[-1.05, 0.0], [-0.88, 0.032], [-0.72, 0.06], [-0.5, 0.082], [-0.25, 0.093], [0.0, 0.097], [0.25, 0.093], [0.5, 0.082],
		[0.72, 0.06], [0.88, 0.032], [1.05, 0.0], [1.25, -0.028], [1.45, -0.052], [1.75, -0.07], [2.2, -0.085], [3.1416, -0.092],
		[4.08, -0.085]]
# (over the ears and down behind them, both sides: jess_head.gd's)
const LINE_EARS := [[-4.08, -0.086], [-3.1416, -0.092], [-2.7, -0.088], [-2.35, -0.072], [-2.12, -0.035], [-2.0, 0.012], [-1.85, 0.03],
		[-1.6, 0.014], [-1.4, 0.003], [-1.2, 0.008], [-0.95, 0.027], [-0.65, 0.062], [-0.35, 0.085], [0.0, 0.092],
		[0.35, 0.085], [0.65, 0.062], [0.95, 0.027], [1.2, 0.008], [1.4, 0.003], [1.6, 0.014], [1.85, 0.03],
		[2.0, 0.012], [2.12, -0.035], [2.35, -0.072], [2.7, -0.088], [3.1416, -0.092], [4.08, -0.086]]
# (drawn back: LINE_EARS with a slight widow's peak and the temples a little higher, so it never runs round in one even curve)
const LINE_BACK := [[-4.08, -0.086], [-3.1416, -0.092], [-2.7, -0.088], [-2.35, -0.072], [-2.12, -0.035], [-2.0, 0.012], [-1.85, 0.03],
		[-1.6, 0.014], [-1.4, 0.003], [-1.2, 0.007], [-0.95, 0.027], [-0.66, 0.07], [-0.48, 0.088], [-0.3, 0.0935], [-0.12, 0.0905], [0.0, 0.0865],
		[0.11, 0.0905], [0.3, 0.0945], [0.5, 0.087], [0.67, 0.068], [0.95, 0.027], [1.2, 0.007], [1.4, 0.003], [1.6, 0.014], [1.85, 0.03],
		[2.0, 0.012], [2.12, -0.035], [2.35, -0.072], [2.7, -0.088], [3.1416, -0.092], [4.08, -0.086]]
# (covering her right side, tucked behind her left ear)
const LINE_TUCK := [[-4.08, -0.085], [-3.1416, -0.092], [-2.2, -0.085], [-1.75, -0.07], [-1.45, -0.052], [-1.25, -0.028],
		[-1.05, 0.0], [-0.88, 0.028], [-0.7, 0.053], [-0.5, 0.071], [-0.25, 0.087], [0.0, 0.096], [0.25, 0.096], [0.45, 0.086],
		[0.65, 0.067], [0.85, 0.043], [1.05, 0.028], [1.25, 0.021], [1.45, 0.021], [1.62, 0.027], [1.85, 0.034],
		[2.02, 0.024], [2.16, 0.0], [2.3, -0.04], [2.5, -0.074], [2.75, -0.088], [3.1416, -0.092], [4.08, -0.086]]

const HAIR := {   # what a style leaves out
	"line": LINE_COVER, "free": [[-9.0, 0.0], [9.0, 0.0]], "bottom": [[-9.0, 0.0], [9.0, 0.0]],
	"part_x": 0.0, "part_k": 1.0,     # the parting's place across her forehead, and how clearly it is drawn (0 none)
	"flow": 0,             # the strands: 0 from the parting, 1 straight down from the crown, 2 back to `tie`
	"tie": Vector3(0.0, 0.5, -0.86),
	"vol": 1.0, "lift": 0.0, "side": 1.0,   # fullness: all over, off the forehead, at the sides
	"taper": 0.0,          # how much narrower the hanging hair gets on its way down (+ in, - out)
	"sweep": [[-9.0, 0.0], [9.0, 0.0]],     # how far round (radians, + her left) a free column drifts by the time it ends
	"hem": 0.0,            # the ends in soft points this deep (one to a lock)
	"turn": 0.012,         # its ends turned under (+) or out (-)
	"hug": 0.6,            # hair beside her face lies near her cheek
	"thick": 1.0,          # the rolled edge's thickness
	"wave": 0.0, "wave_l": 0.1, "wave_y": 0.05,   # big waves: depth, length, where they begin
	"locks": 0, "lock_d": 0.0,        # soft locks round her head, and their relief
	"lock_w": 0.35,        # how unevenly wide they are (0 all alike .. 1)
	"hem_front": 1.0,      # how much of `hem` a fringe has
	"twist": [],           # two twists drawn back over her long hair: [bearing, model height] ... from the parting round to the back
	"sweeps": [],          # soft locks over her hair's front edge, from the parting past her temples (_sweep)
	"under": [],           # locks coming out from under the hair (_under)
	"coils": {},           # corkscrew curls all over it (_coils)
	"tail_o": {},          # the ponytail: its length, fullness, how far it stands off, its locks
	"shave": 0.0,          # cut close under the hairline on one side (+1 her left, -1 her right)
	"burn": Vector2.ZERO,  # the hair takes fire from this height (y from DC) down to that
	"curl": 0.0, "curl_l": 0.05,      # curl clumps' relief and length (friskers_head.gd's)
	"tips": 0.0,           # how much `hair_tip` shows toward the ends
	"sheen": 0.55,         # the strands' shine
	"ring": 0.0,           # a soft band of light round the crown (sleek hair)
	"wisps": [],           # loose locks: [bearing, length, width] each
	"baby": 0,             # fine short hairs along the front hairline of hair drawn back: how many (_babies)
	"cleft": 0.0,          # how deep the partings between the locks are cut behind her head
	"hem_back": 1.0,       # how much of `hem` the hair behind her head has
	"long": {},            # drape_hair.gd options (style "long")
	"tail": "",            # "bun" or "pony" at `tie`
	"rows": 34, "cols": 132,
}

# Soft locks laid over the front of her hair: each [half width, [bearing, height, how far off her skin] ...] from root to end.
# CURTAIN: parted in the middle, falling either side of her face; SIDE_SWEEP: from a side parting, one long way, one short.
const CURTAIN := [
	[0.013, [-0.2, 0.136, 0.012], [0.1, 0.118, 0.016], [0.42, 0.092, 0.014], [0.72, 0.058, 0.011], [0.93, 0.01, 0.012], [1.03, -0.035, 0.016], [1.12, -0.07, 0.022]],
	[0.011, [-0.18, 0.126, 0.012], [0.02, 0.106, 0.013], [0.3, 0.088, 0.011], [0.58, 0.062, 0.009], [0.8, 0.026, 0.008], [0.9, -0.004, 0.008], [0.99, -0.024, 0.012]],
	[0.013, [-0.26, 0.136, 0.012], [-0.5, 0.114, 0.016], [-0.72, 0.084, 0.013], [-0.92, 0.036, 0.011], [-1.02, -0.012, 0.013], [-1.1, -0.052, 0.019], [-1.16, -0.082, 0.024]],
	[0.0105, [-0.24, 0.126, 0.012], [-0.42, 0.104, 0.012], [-0.62, 0.076, 0.009], [-0.82, 0.036, 0.008], [-0.94, 0.0, 0.009], [-1.02, -0.026, 0.014]],
]
const SIDE_SWEEP := [
	[0.014, [0.24, 0.136, 0.014], [-0.06, 0.118, 0.02], [-0.36, 0.093, 0.017], [-0.64, 0.06, 0.013], [-0.84, 0.014, 0.013], [-0.95, -0.034, 0.016], [-1.0, -0.076, 0.02]],
	[0.011, [0.22, 0.124, 0.013], [0.0, 0.104, 0.014], [-0.26, 0.088, 0.012], [-0.52, 0.064, 0.009], [-0.74, 0.028, 0.009], [-0.86, -0.008, 0.011]],
	[0.011, [0.36, 0.128, 0.012], [0.56, 0.104, 0.011], [0.8, 0.068, 0.009], [1.04, 0.045, 0.01], [1.35, 0.04, 0.012], [1.68, 0.045, 0.012]],
]

const STYLES := {
	# to just above her shoulders in soft waves, a side parting on her left, tucked behind her left ear
	"waves": {"line": LINE_TUCK, "part_x": 0.034,
		"free": [[-0.8, 1.0], [-0.68, 0.0], [2.03, 0.0], [2.17, 1.0]],
		"bottom": [[-3.1416, -0.146], [-2.3, -0.15], [-1.7, -0.158], [-1.35, -0.17], [-1.16, -0.168], [-1.03, -0.14], [-0.94, -0.09],
			[-0.86, -0.04], [-0.78, 0.012], [-0.7, 0.048], [-0.6, 0.06], [2.0, 0.02], [2.09, 0.0], [2.16, -0.05], [2.24, -0.105],
			[2.35, -0.146], [2.6, -0.152], [3.1416, -0.146]],
		"sweep": [[-1.6, 0.0], [-1.2, 0.05], [-0.8, 0.0], [2.05, -0.24], [2.45, -0.14], [2.9, 0.0]], "hem": 0.016,
		"sweeps": SIDE_SWEEP,
		"lift": 0.009, "taper": -0.006, "turn": 0.01, "wave": 0.011, "wave_l": 0.088, "wave_y": 0.045,
		"locks": 15, "lock_d": 0.006, "tips": 0.35},
	# a layered black bob: long at her jaw, cut up shorter round the back over a nape of soft pointed locks, a straight fringe
	# broken into wisps
	"bob": {"line": LINE_COVER, "flow": 1, "part_k": 0.0,
		"free": [[-9.0, 1.0], [9.0, 1.0]],
		"bottom": [[-3.1416, -0.05], [-2.6, -0.054], [-2.1, -0.072], [-1.7, -0.1], [-1.25, -0.126], [-1.06, -0.13], [-0.95, -0.108], [-0.88, -0.05],
			[-0.81, 0.005], [-0.72, 0.035], [-0.5, 0.043], [0.0, 0.046], [0.5, 0.043], [0.72, 0.035], [0.81, 0.005], [0.88, -0.05],
			[0.95, -0.108], [1.06, -0.13], [1.25, -0.126], [1.7, -0.1], [2.1, -0.072], [2.6, -0.054], [3.1416, -0.05]],
		"vol": 0.82, "side": 0.55, "turn": 0.012, "taper": 0.004, "sheen": 0.6, "ring": 0.42, "locks": 17, "lock_d": 0.009, "lock_w": 1.0,
		"hem": 0.016, "hem_front": 0.42, "hem_back": 1.7, "cleft": 0.0075, "wave_y": 0.12, "rows": 28, "cols": 140,
		"under": [   # (two loose layers down her nape, few and wide, no two alike)
			{"mode": "skin", "from": 1.72, "to": 4.56, "n": 9, "y0": -0.018, "y1": -0.1, "jit": 0.012, "off": [0.002, 0.005], "flick": 0.003, "shade0": 0.4,
				"w": 0.027, "t": 0.005, "from_t": 0.3, "tip": 2.3, "uneven": 1.0, "sides": 8},
			{"mode": "skin", "from": 1.86, "to": 4.36, "n": 7, "y0": -0.018, "y1": -0.083, "jit": 0.015, "off": [0.003, 0.0115], "flick": 0.004, "shade0": 0.25,
				"w": 0.024, "t": 0.006, "from_t": 0.3, "tip": 2.1, "uneven": 1.0, "sides": 8}]},
	# a sleek chin-length bob from a deep side parting, swept across her forehead
	"sidebob": {"line": LINE_TUCK, "part_x": 0.05,
		"free": [[-0.8, 1.0], [-0.68, 0.0], [2.03, 0.0], [2.17, 1.0]],
		"bottom": [[-3.1416, -0.1], [-2.3, -0.108], [-1.7, -0.124], [-1.3, -0.142], [-1.14, -0.144], [-1.02, -0.12], [-0.93, -0.07],
			[-0.85, -0.02], [-0.78, 0.018], [-0.7, 0.048], [-0.6, 0.06], [2.0, 0.02], [2.09, 0.0], [2.16, -0.045], [2.24, -0.085],
			[2.35, -0.105], [2.6, -0.104], [3.1416, -0.1]],
		"sweep": [[2.05, -0.24], [2.45, -0.14], [2.9, 0.0]], "lift": 0.007, "turn": 0.012, "sheen": 0.6, "ring": 0.35, "locks": 17, "lock_d": 0.0022, "hem": 0.006, "wave_y": 0.12},
	# natural curls: a full round shape of real ringlets to her jaw, over a small dark surface of the same hair
	"curls": {"line": LINE_COVER, "flow": 1, "part_k": 0.0,
		"free": [[-1.55, 1.0], [-1.32, 0.0], [1.32, 0.0], [1.55, 1.0]],
		"bottom": [[-3.1416, -0.1], [-1.9, -0.098], [-1.5, -0.085], [-1.25, -0.06], [-1.1, -0.02], [1.1, -0.02], [1.25, -0.06],
			[1.5, -0.085], [1.9, -0.098], [3.1416, -0.1]],
		"vol": 1.5, "side": 1.2, "turn": 0.016, "curl": 0.004, "locks": 18, "sheen": 0.45, "rows": 16, "cols": 56,
		"coils": {"n": 262, "c": Vector3(0.0, 0.03, -0.014), "e": Vector3(0.169, 0.156, 0.163), "root": 0.82, "len": 0.06, "droop": 0.95,
			"r": 0.0138, "w": 0.0104, "pitch": 0.0245, "segs": 7, "rope": 0, "taper": 0.75, "jit": 0.07, "low": -0.118, "seed": 3.0}},
	# wild curls: long loose spirals every way, past her jaw, some astray
	"wild": {"line": LINE_EARS, "flow": 1, "part_k": 0.0,
		"free": [[-2.12, 1.0], [-1.95, 0.0], [1.95, 0.0], [2.12, 1.0]],
		"bottom": [[-3.1416, -0.12], [-1.9, -0.115], [-1.5, -0.1], [-1.25, -0.07], [-1.1, -0.02], [1.1, -0.02], [1.25, -0.07],
			[1.5, -0.1], [1.9, -0.115], [3.1416, -0.12]],
		"vol": 1.7, "side": 1.3, "turn": 0.016, "curl": 0.004, "locks": 14, "sheen": 0.5, "rows": 16, "cols": 56,
		"coils": {"n": 204, "c": Vector3(0.0, 0.022, -0.024), "e": Vector3(0.192, 0.172, 0.172), "root": 0.74, "len": 0.14, "droop": 1.0,
			"r": 0.0185, "w": 0.0165, "pitch": 0.044, "segs": 8, "rope": 0, "taper": 0.9, "jit": 0.3, "low": -0.165, "seed": 11.0, "ears": true}},
	# cropped short, ears showing, a swept fringe
	"crop": {"line": LINE_EARS, "part_x": 0.045, "part_k": 0.4,
		"free": [[-0.72, 0.0], [-0.6, 1.0], [0.3, 1.0], [0.42, 0.0]],
		"bottom": [[-0.8, 0.03], [-0.6, 0.036], [-0.3, 0.05], [0.0, 0.066], [0.3, 0.086], [0.5, 0.09]],
		"vol": 0.85, "lift": 0.006, "side": 0.4, "locks": 13, "lock_d": 0.003, "wave_y": 0.2},
	"bun": {"line": LINE_EARS, "flow": 2, "part_k": 0.0, "tail": "bun", "vol": 0.8, "side": 0.35, "lift": 0.005,
		"tie": Vector3(0.0, 0.52, -0.85), "wisps": [[0.98, 0.075, 0.006], [-1.0, 0.085, 0.006]]},
	# drawn back into a ponytail high at the back of her head, its hair in sections toward the tie; wisps by her temples
	"pony": {"line": LINE_BACK, "cols": 124, "baby": 40, "flow": 2, "part_k": 0.0, "tail": "pony", "vol": 0.86, "side": 0.3, "lift": 0.008,
		"tie": Vector3(0.0, 0.56, -0.83), "locks": 19, "lock_d": 0.005, "sheen": 0.55, "tips": 0.4,
		"wisps": [[0.93, 0.105, 0.0036], [0.99, 0.08, 0.0026], [1.16, 0.06, 0.0022], [-0.95, 0.09, 0.0034], [-1.02, 0.068, 0.0025], [-1.18, 0.05, 0.002]],
		"tail_o": {"len": 0.27, "r": 0.036, "out": 0.095, "n": 11, "wave": 0.012}},
	# a high ponytail, her right side cut close over the ear
	"undercut": {"line": [[-4.08, -0.086], [-3.1416, -0.086], [-2.75, -0.05], [-2.45, 0.02], [-2.2, 0.054], [-1.9, 0.064], [-1.5, 0.066], [-1.15, 0.066],
			[-0.9, 0.071], [-0.66, 0.081], [-0.46, 0.09], [-0.3, 0.094], [-0.12, 0.0905], [0.0, 0.0865], [0.11, 0.09], [0.3, 0.094], [0.5, 0.0865], [0.67, 0.068],
			[0.95, 0.027], [1.2, 0.008], [1.4, 0.003],
			[1.6, 0.014], [1.85, 0.03], [2.0, 0.012], [2.12, -0.035], [2.35, -0.072], [2.7, -0.088], [3.1416, -0.086], [4.08, -0.086]],
		"flow": 2, "part_k": 0.0, "tail": "pony", "shave": -1.0, "cols": 124, "baby": 38, "vol": 1.0, "side": 0.3, "lift": 0.012,
		"tie": Vector3(0.0, 0.8, -0.6), "locks": 17, "lock_d": 0.005, "sheen": 0.55, "tips": 0.5,
		"wisps": [[0.93, 0.115, 0.0036], [0.99, 0.09, 0.0026]],
		"tail_o": {"len": 0.34, "r": 0.04, "out": 0.125, "n": 12, "wave": 0.018}},
	# to her shoulders, every lock ending in a point (the burning ends)
	"shag": {"line": LINE_COVER, "part_x": -0.026, "part_k": 0.9,
		"free": [[-0.98, 1.0], [-0.84, 0.0], [0.84, 0.0], [0.98, 1.0]],
		"bottom": [[-3.1416, -0.112], [-1.9, -0.112], [-1.35, -0.12], [-1.16, -0.112], [-1.04, -0.08], [-0.96, -0.04], [-0.86, 0.02], [0.86, 0.02], [0.96, -0.04],
			[1.04, -0.08], [1.16, -0.112], [1.35, -0.12], [1.9, -0.112], [3.1416, -0.112]],
		"lift": 0.01, "side": 0.9, "taper": -0.012, "turn": 0.0, "wave": 0.008, "wave_l": 0.1, "wave_y": 0.04, "locks": 15, "lock_d": 0.007, "hem": 0.02,
		"burn": Vector2(-0.042, -0.142), "sheen": 0.5, "cols": 104,
		"sweeps": CURTAIN,
		"under": [
			{"mode": "hem", "from": 1.12, "to": 5.163, "n": 23, "up": 0.066, "down": 0.012, "jit": 0.012, "in": 0.004, "flick": 0.014, "w": 0.0145, "t": 0.006},
			{"mode": "skin", "from": 1.7, "to": 4.58, "n": 10, "y0": -0.03, "y1": -0.122, "jit": 0.012, "off": [0.03, 0.03], "flick": 0.01, "w": 0.016, "t": 0.006}]},
	# long, over her shoulders and down her back (drape_hair.gd)
	"long": {"line": LINE_COVER, "part_x": 0.012, "long": {"on": true, "top": 2.21, "wave": 0.026, "wave_l": 0.17}, "tips": 0.3, "lift": 0.006, "cols": 92,
		"twist": [[0.2, 2.229], [0.5, 2.213], [0.87, 2.192], [1.2, 2.182], [1.8, 2.173], [3.1416, 2.166]]},
}

static var _cache := {}
static var _tabs := {}      # face key -> the 2-degree table of her surface


# ---------------- options ----------------

# An option file's dictionary filled in: the face's defaults, the style's tables, the keys the caches go by.
static func full(opts: Dictionary) -> Dictionary:
	if opts.has("_wf"):
		return opts
	var k := "o%d" % opts.hash()
	if _cache.has(k):
		return _cache[k]
	var o := DEFAULTS.duplicate()
	o.merge(opts, true)
	var h := HAIR.duplicate()
	h.merge(STYLES[o["style"]], true)
	h.merge(o["style_opts"], true)
	o["_h"] = h
	o["_wf"] = WF.opts({"mouth_w": o["mouth_w"], "smile": o["smile"], "eye_w": o["eye_w"], "eye": o["eye"],
			"cheeks": o["cheeks"], "nose": o["nose"], "chin": o["chin"]})
	var solid := []
	for s in ["eye", "eye_w", "nose", "nose_w", "chin", "cheeks", "soft", "face_w", "jaw_w", "face_l", "mouth_w", "smile", "smirk", "open",
			"lip_up", "lip_lo", "age", "bridge", "ball", "tip", "brow_r", "fore"]:
		solid.append(o[s])
	o["_face"] = "f%d" % str(solid).hash()
	if not _tabs.has(o["_face"]):
		_tabs[o["_face"]] = Table.new(91 * 181)
	o["_surf"] = _tabs[o["_face"]]
	o["_key"] = k
	_cache[k] = o
	return o


static func palette(o: Dictionary, skin_hex: String) -> Dictionary:
	var out := COLOURS.duplicate()
	for c in COLOURS:
		if o.has(c):
			out[c] = o[c]
	if skin_hex != "":
		out["skin"] = skin_hex
	return out


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, name: String, opts: Dictionary, skin_hex := "") -> void:
	var o := full(opts)
	var pal := palette(o, skin_hex)
	var one := material(o, pal)
	WF.put_skin(sk, name + "_Skin", _skin_mesh(o), one)
	K.put(sk, name + "_Neck", _neck_mesh(), material(o, pal, false, true))
	var two := material(o, pal, true)
	K.put(sk, name + "_Hair", _hair_mesh(o), two)
	if not (o["_h"]["long"] as Dictionary).is_empty():
		K.put(sk, name + "_Fall", _fall_mesh(o), two)
	if float(o["fangs"]) > 0.0:
		var t := K.put(sk, name + "_Fangs", _fang_mesh(o), one)
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# woman_face.gd's neck_mesh() for NECK (read its header: where it goes in under the body's skin), the same mesh. Built here
# because there each of its lower rings looks the body up 1440 times, each time with the search for the fold under her seat
# (woman_hair.gd's _body): 1.8 s for whichever woman's head was built first in a run.
static func _neck_mesh() -> ArrayMesh:
	if _cache.has("neck"):
		return _cache["neck"]
	const AROUND := 24
	var b := K.Bag.new()
	b.use(["chest", "head"])
	b.paint(Color(1, 1, 1, 0.5), P_SKIN)
	var ys := []
	for i in 6:
		ys.append(1.84 + 0.01 * i)
	for i in 24:
		ys.append(1.9 + 0.0025 * i)
	for i in 9:
		ys.append(1.96 + 0.01 * i)
	var rings := []
	for y: float in ys:
		var t := (y - 1.84) / 0.2
		var r: float = K.curve(NECK, y)
		var round := _torso_round(y, AROUND) if y < 1.975 else PackedFloat32Array()
		var ring := []
		for j in AROUND:
			var a := TAU * j / AROUND
			var rj := r
			if not round.is_empty():
				var tr := round[j]
				rj = maxf(r - 0.004, tr + 0.0016 - 3.0 * maxf(tr - r, 0.0))
			ring.append(Vector3(cos(a) * rj, y, sin(a) * rj * 1.05 - 0.006 + 0.012 * t))
		rings.append(ring)
	b.tube(rings, false)
	var arr := renormal(b.commit()).surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in v.size():
		var w := 1.0 - smoothstep(1.95, 1.975, v[i].y)
		if w > 0.0:
			n[i] = n[i].lerp(F._neck_normal(v[i].y, atan2((v[i].z - F.neck_zc(v[i].y)) / 1.05, v[i].x)), w).normalized()
	arr[Mesh.ARRAY_NORMAL] = n
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_cache["neck"] = out
	return out


# The body's radius round the neck at height y, in the neck's ellipse, at n bearings (woman_face.gd's torso_round).
static func _torso_round(y: float, n: int) -> PackedFloat32Array:
	var zc := F.neck_zc(y)
	var out := PackedFloat32Array()
	var at := func(a: float) -> Vector2:
		var p := H._body(y, a)
		return Vector2(p.x, (p.z - zc) / 1.05)
	for j in n:
		# (the torso's own angle isn't the bearing: closed in on from either side)
		var want := TAU * j / n
		var lo := want - 0.7
		var hi := want + 0.7
		var fl := angle_difference(want, (at.call(lo) as Vector2).angle())
		var fh := angle_difference(want, (at.call(hi) as Vector2).angle())
		var r := 0.0
		for k in 16:
			var m := lo + (hi - lo) * clampf(fl / (fl - fh), 0.02, 0.98)
			var q: Vector2 = at.call(m)
			var off := angle_difference(want, q.angle())
			r = q.length()
			if absf(off) < 0.0005:
				break
			if off < 0.0:
				lo = m
				fl = off
				fh *= 0.5
			else:
				hi = m
				fh = off
				fl *= 0.5
		out.append(r)
	return out


static func hull(opts: Dictionary) -> PackedVector3Array:
	var o := full(opts)
	var k: String = o["_key"] + "hull"
	if _cache.has(k):
		return _cache[k]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	_hair_mesh(o)
	# (nor by how far her curls stand out)
	var wide := 0.94 if (o["_h"]["coils"] as Dictionary).is_empty() else 0.8
	for m in [_skin_mesh(o), _cache[o["_key"] + "cap"]]:
		var arr := (m as ArrayMesh).surface_get_arrays(0)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var cs: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		for i in vs.size():
			# (not her ears: crowns are sized to the hull's width, and ears standing out made her horns too big and set them
			# off the hair; and a little narrower than she is, so a horn's cut root ends up inside)
			if vs[i].y > 1.97 and not (cs[i].a > 0.85 and cs[i].a < 0.95):
				out.append(to_bone * (vs[i] * Vector3(wide, 1.0, 1.0)))
	# (a halo clears the curls: their top, over the middle of her head only)
	var g: Dictionary = o["_h"]["coils"]
	if not g.is_empty():
		for i in 9:
			var a := (i - 4) * 0.09
			out.append(to_bone * grow(DC + (g["c"] as Vector3) + Vector3(0.0, cos(a), sin(a)) * (g["e"] as Vector3) * 0.98))
	_cache[k] = out
	return out


# (every part of a head rides one bone: the same weights as K.HEAD's, without measuring each point's way to it)
static func _on_head(_p: Vector3) -> Dictionary:
	return {"head": 1.0}


# drape_hair.gd's renormal(), the same normals out of it: it looked at 45 places of every triangle to see whether its blended
# normal shrinks away anywhere; where no two of a triangle's normals are far apart it can't, and nearly every triangle is so.
static func renormal(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var own := PackedVector3Array()
	own.resize(v.size())
	for t in range(0, idx.size(), 3):
		var a := idx[t]
		var b := idx[t + 1]
		var c := idx[t + 2]
		var fn := (v[c] - v[a]).cross(v[b] - v[a])
		own[a] += fn
		own[b] += fn
		own[c] += fn
	for i in v.size():
		var o := own[i]
		if o.length_squared() > 1e-24:
			o = o.normalized()
			if n[i].dot(o) < 0.3:
				n[i] = o
	for pass_i in 6:
		var fixed := 0
		for t in range(0, idx.size(), 3):
			var a := idx[t]
			var b := idx[t + 1]
			var c := idx[t + 2]
			var na := n[a]
			var nb := n[b]
			var nc := n[c]
			# (unit normals no two of which are more than ~111 degrees apart blend to 0.3 or more everywhere)
			if na.dot(nb) > -0.35 and nb.dot(nc) > -0.35 and nc.dot(na) > -0.35:
				continue
			if DH._hull_min(na, nb, nc) > 0.3:
				continue
			var fn := (v[c] - v[a]).cross(v[b] - v[a])
			if fn.length_squared() < 1e-24:
				continue
			fn = fn.normalized()
			n[a] = (na + fn * 2.0).normalized()
			n[b] = (nb + fn * 2.0).normalized()
			n[c] = (nc + fn * 2.0).normalized()
			fixed += 1
		if fixed == 0:
			break
	arr[Mesh.ARRAY_NORMAL] = n
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


static func grow(p: Vector3) -> Vector3:
	return PIVOT + (p - PIVOT) * GROW


static func _grow(b, from := 0) -> void:
	for i in range(from, b.v.size()):
		b.v[i] = grow(b.v[i])


# ---------------- her solid ----------------

# From a point of HER head (design units from DC) to the same place on the shared one (the shader's `warp` is the same).
static func _warp(q: Vector3, o: Dictionary) -> Vector3:
	var y := q.y
	var s := 1.0 + (float(o["face_w"]) - 1.0) * smoothstep(0.03, -0.02, y) + (float(o["jaw_w"]) - 1.0) * smoothstep(-0.025, -0.075, y)
	s = lerpf(1.0, s, smoothstep(-0.16, -0.125, y))
	var x := q.x / s
	var nw := float(o["nose_w"])
	if nw != 1.0:
		x *= 1.0 + (1.0 / nw - 1.0) * (1.0 - smoothstep(0.012, 0.03, absf(x))) * smoothstep(-0.052, -0.042, y) * smoothstep(0.0, -0.022, y)
	if y < -0.02:
		y = -0.02 + (y + 0.02) / lerpf(float(o["face_l"]), 1.0, smoothstep(-0.13, -0.19, y))
	return Vector3(x, y, q.z)


# The line between her lips (the shader's smile_y).
static func _smile_y(x: float, o: Dictionary) -> float:
	var m := clampf(x / float(o["mouth_w"]), -1.3, 1.3)
	var sm := float(o["smirk"])
	var ms := m * signf(sm)
	return WF.MOUTH_Y + float(o["smile"]) * m * m + absf(sm) * smoothstep(0.1, 1.15, ms) * absf(ms)


static func _gap(x: float, o: Dictionary) -> float:
	var m := x / (float(o["mouth_w"]) * 0.94)
	return float(o["open"]) * pow(maxf(1.0 - m * m, 0.0), 0.75)


# Her lips as a push outward: woman_face.gd's own forms with her fullness, her smirk and her parting.
static func _mouth(q: Vector3, o: Dictionary) -> float:
	var x := q.x
	var y := q.y
	var ax := absf(x)
	var mw := float(o["mouth_w"])
	var lu := float(o["lip_up"])
	var ll := float(o["lip_lo"])
	var z := 0.0
	var ph := smoothstep(WF.NOSE_Y - 0.009, WF.NOSE_Y - 0.013, y) * smoothstep(WF.MOUTH_Y + 0.004, WF.MOUTH_Y + 0.009, y)
	z += 0.0008 * exp(-pow((ax - 0.0038) / 0.0017, 2.0)) * ph - 0.0005 * exp(-pow(x / 0.002, 2.0)) * ph
	var my := _smile_y(x, o)
	var gap := _gap(x, o)
	var wide := 0.0188 * mw / WF.MOUTH_W
	z += 0.0046 * (0.6 + 0.4 * lu) * exp(-pow((y - my - 0.0036 * lu - WF.bow(x) * 0.7) / (0.0032 * lu), 2.0)) * exp(-pow(x / wide, 4.0))
	z += 0.0068 * (0.6 + 0.4 * ll) * exp(-pow((y - my + gap + 0.0068 * ll) / (0.0048 * ll), 2.0)) * exp(-pow(x / (wide * 0.92), 4.0))
	z -= 0.0011 * exp(-pow((y - my) / 0.0011, 2.0)) * (1.0 - smoothstep(0.85, 1.1, ax / mw))
	if gap > 0.0:
		var od := maxf(y - my, my - gap - y)
		z -= 0.0042 * (1.0 - smoothstep(-0.0016, 0.0009, od)) * smoothstep(0.0, 0.002, gap)
	var cy := _smile_y(mw * signf(x), o)
	z -= 0.0016 * WF._g(ax - mw - 0.001, y - cy, 0.0035, 0.004)
	z += 0.0012 * WF._g(ax - mw - 0.006, y - my - 0.006, 0.007, 0.008)
	z -= 0.0024 * WF._g(x, y - my + gap + 0.0107 + 0.0068 * ll, 0.015, 0.004)
	return z


static func _sdf(q0: Vector3, o: Dictionary) -> float:
	var q := _warp(q0, o)
	var wf: Dictionary = o["_wf"]
	var f := WF.sdf(q, wf)
	var soft := float(o["soft"])
	if soft > 0.0 and q.z > -0.07 and q.y < 0.02 and q.y > -0.13:
		f = WF._u(f, WF._el(Vector3(absf(q.x), q.y, q.z), Vector3(0.044, -0.042, 0.04), Vector3(0.0285, 0.036, 0.062)) - 0.006 * (1.0 - soft), 0.024)
	if q.z > 0.09 and q.y < -0.03 and q.y > -0.11:
		var ax := absf(q.x)
		if ax < 0.045:
			var w := smoothstep(0.09, 0.11, q.z)
			if q.y < -0.035:
				f -= WF._mouth(q, wf) * w
			f += _mouth(q, o) * w * smoothstep(-0.03, -0.035, q.y) * smoothstep(0.045, 0.04, ax)
		var age := float(o["age"])
		if age > 0.0:
			# (the smile lines, from the nose's wings to outside the lips' corners)
			f -= 0.0013 * age * exp(-pow(_fold_d(Vector2(ax, q.y), o) / 0.0026, 2.0))
	if q.z > 0.09 and absf(q.x) < 0.03 and q.y > -0.055 and q.y < -0.01:
		# (the tip of her nose rounded: the shared one comes to a small point that reads as a beak in profile)
		var k := float(o["ball"])
		f = WF._u(f, WF._el(Vector3(absf(q.x), q.y, q.z), Vector3(0.0, WF.NOSE_Y + 0.0024, 0.1268 + 0.016 * float(o["nose"])),
				Vector3(0.009, 0.0092, 0.009) * k), 0.006)
	if q.z > 0.07 and q.y > -0.05 and q.y < 0.11:
		var x2 := q.x * q.x
		var y := q.y
		var front := smoothstep(0.07, 0.09, q.z)
		f += float(o["bridge"]) * exp(-pow((y + 0.007) / 0.0115, 2.0) - x2 / 0.00006) * front
		f += float(o["tip"]) * (exp(-pow((y - WF.NOSE_Y - 0.0035) / 0.0055, 2.0)) - 0.8 * exp(-pow((y - WF.NOSE_Y + 0.0075) / 0.005, 2.0))) * exp(-x2 / 0.00009) * front
		f += float(o["brow_r"]) * exp(-pow((y - 0.027) / 0.012, 2.0) - pow(q.x / 0.05, 4.0)) * front
		f += float(o["fore"]) * exp(-pow((y - 0.07) / 0.03, 2.0) - x2 / 0.0025) * front
	return f


static func _fold_d(p: Vector2, o: Dictionary) -> float:
	var a := Vector2(0.0165, WF.NOSE_Y + 0.001)
	var b := Vector2(float(o["mouth_w"]) + 0.0075, WF.MOUTH_Y + 0.003)
	var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	return (p - a.lerp(b, t) - Vector2(0.0025, 0.001) * sin(t * PI)).length()


# The skin the way d points from DC (the outermost crossing: woman_face.gd's surface() on her solid). The crossing itself is
# found by false position (Illinois), a few looks at the solid instead of thirteen halvings.
static func _head_r(d: Vector3, o: Dictionary) -> Vector3:
	var dir := d.normalized()
	var t := 0.2
	var f := _sdf(dir * t, o)
	if f >= 0.0:
		return dir * t
	var hi := t
	var fh := f
	var n := 0
	while f < 0.0 and n < 80:
		hi = t
		fh = f
		t -= maxf(-f * 0.8, 0.0012)
		if t < 0.02:
			return dir * 0.02
		f = _sdf(dir * t, o)
		n += 1
	var lo := t
	var fl := f
	for i in 12:
		if hi - lo < 1e-6 or fl - fh < 1e-9:
			break
		var m := lo + (hi - lo) * fl / (fl - fh)
		var fm := _sdf(dir * m, o)
		if absf(fm) < 1e-6:
			return dir * m
		if fm >= 0.0:
			lo = m
			fl = fm
			fh *= 0.5
		else:
			hi = m
			fh = fm
			fl *= 0.5
	return dir * ((lo + hi) * 0.5)


# Her surface as a 2-degree table of distances from DC (rows by elevation, columns by bearing), filled as it is asked for:
# what the hair is built on. (One table a face, kept in her options: looked up tens of thousands of times a head.)
class Table:
	var a := PackedFloat32Array()
	var b := PackedFloat32Array()

	func _init(n: int) -> void:
		a.resize(n)
		a.fill(-1.0)
		b.resize(n)

	func keep(i: int, x: float, y := 0.0) -> void:
		a[i] = x
		b[i] = y


static func _node(s: Table, i: int, j: int, o: Dictionary) -> float:
	var at := i * 181 + j
	var x := s.a[at]
	if x > 0.0:
		return x
	var e2 := i * 2 - 90
	# (over the top and round the back, where the skull is one even egg, every other one is measured and the ones between are
	# halfway; near the crown, where the bearings crowd together, one in four)
	if e2 > 26 or (absi(j - 90) > 50 and e2 > -30):
		var gap := 3 if i >= 80 else 1
		if i & 1:
			x = (_node(s, i - 1, j, o) + _node(s, i + 1, j, o)) * 0.5
		elif j & gap:
			var j0 := j - (j & gap)
			x = lerpf(_node(s, i, j0, o), _node(s, i, j0 + gap + 1, o), float(j & gap) / (gap + 1))
	if x <= 0.0:
		var e := deg_to_rad(e2)
		var a := deg_to_rad(j * 2.0 - 180.0)
		x = _head_r(Vector3(cos(e) * sin(a), sin(e), cos(e) * cos(a)), o).length()
	s.keep(at, x)
	return x


# Her surface's distance from DC at bearing az (-PI .. PI) and elevation e, between the table's places.
static func _rad(az: float, e: float, o: Dictionary) -> float:
	var s: Table = o["_surf"]
	var el := (rad_to_deg(e) + 90.0) * 0.5
	var bz := (rad_to_deg(az) + 180.0) * 0.5
	var i := clampi(int(el), 0, 89)
	var j := clampi(int(bz), 0, 179)
	var fe := clampf(el - i, 0.0, 1.0)
	var fa := clampf(bz - j, 0.0, 1.0)
	return lerpf(lerpf(_node(s, i, j, o), _node(s, i, j + 1, o), fa), lerpf(_node(s, i + 1, j, o), _node(s, i + 1, j + 1, o), fa), fe)


static func _fast(d: Vector3, o: Dictionary) -> Vector3:
	var dir := d.normalized()
	return dir * _rad(atan2(dir.x, dir.z), asin(clampf(dir.y, -1.0, 1.0)), o)


# Her face's front at (x, y): the z where a ray from in front meets it.
static func _front_z(x: float, y: float, o: Dictionary) -> float:
	var z := 0.17
	while z > 0.03 and _sdf(Vector3(x, y, z), o) < 0.0:
		z -= 0.0012
	var lo := z
	var hi := z + 0.0012
	for i in 10:
		var mid := (lo + hi) * 0.5
		if _sdf(Vector3(x, y, mid), o) >= 0.0:
			lo = mid
		else:
			hi = mid
	return lo


# ---------------- skin, ears, fangs ----------------

static func _skin_mesh(o: Dictionary) -> ArrayMesh:
	var key: String = o["_face"] + "skin%s" % str([o["ears"], o["ear_tip"], o["ear_out"]])
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(_on_head)
	b.paint(Color(1, 1, 1), P_SKIN)
	_shell(b, 54, 58, o)
	b.paint(Color(1, 1, 1, 0.9), P_SKIN)
	for s: float in [1.0, -1.0]:
		if int(o["ears"]) & (1 if s > 0.0 else 2):
			b.group()
			_ear(b, s, float(o["ear_tip"]), float(o["ear_out"]))
	_grow(b)
	_cache[key] = renormal(b.commit())
	return _cache[key]


# woman_face.gd's shell() on her solid: rows packed between the chin and the brows, columns toward the front.
static func _shell(b, lat: int, lon: int, o: Dictionary) -> void:
	var dens := func(th: float) -> float:
		return 1.0 + 1.2 * smoothstep(0.3, 0.42, th) * smoothstep(0.85, 0.7, th) + 1.6 * smoothstep(0.3, 0.55, th) * smoothstep(2.2, 1.9, th) + 2.2 * smoothstep(0.75, 0.95, th) * smoothstep(1.85, 1.65, th)
	var cum := [0.0]
	var steps := 400
	for k in steps:
		cum.append(float(cum[k]) + float(dens.call(PI * (k + 0.5) / steps)))
	var total: float = cum[steps]
	var rows := []
	var kk := 0
	for i in lat + 1:
		var want := total * i / lat
		while kk < steps - 1 and float(cum[kk + 1]) < want:
			kk += 1
		var th := PI * (kk + clampf((want - float(cum[kk])) / (float(cum[kk + 1]) - float(cum[kk])), 0.0, 1.0)) / steps
		var row := []
		for j in lon:
			var u := -1.0 + 2.0 * j / lon
			var ph := PI * signf(u) * pow(absf(u), 1.7)
			row.append(DC + _head_r(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph)), o))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true)


# An ear (jess_head.gd's: a rolled rim, a soft bowl, a round lobe), its top round or drawn up and back to a point, standing
# off her head by `lean`.
static func _ear(b, s: float, tip_k: float, lean: float) -> void:
	var out := Vector3(s * cos(lean * 0.4), -0.1 - 0.5 * sin(lean), 0.3 - 0.12 * lean).normalized()
	var up := Vector3(s * sin(lean), cos(lean), -0.26 - 0.25 * lean).normalized()
	up = (up - out * up.dot(out)).normalized()
	var fwd := out.cross(up) * s
	var c := DC + EAR * Vector3(s, 1, 1) + (up * 0.02 - Vector3(0, 0.02, 0)) * minf(lean, 1.0)
	b.blob(c, 14, 18, func(d: Vector3) -> Vector3:
		var u := d.x * s
		var v := d.y
		var w := d.z
		var lobe := lerpf(0.72, 1.0, smoothstep(-0.9, 0.1, v))
		var rr := v * v + w * w
		var bowl := (0.0058 - 0.0036 * minf(lean, 1.0)) * maxf(0.0, 1.0 - rr / 0.52) if u > 0.0 else 0.0
		var rim := 0.0014 * exp(-pow((rr - 0.75) / 0.12, 2.0)) if u > 0.0 else 0.0
		var tip := pow(smoothstep(0.2, 1.0, v), 1.5) * tip_k
		return (out * (u * 0.0112 - bowl + rim + 0.003) + up * (v * 0.0265 + 0.021 * tip)
				+ fwd * (w * 0.0165 * lobe * (1.0 - 0.6 * minf(tip, 1.0)) - 0.007 * tip)))


# Two small upper fangs from the lip line down over the lower lip: slim, a little curved, sunk in at the root.
static func _fang_mesh(o: Dictionary) -> ArrayMesh:
	var key: String = o["_key"] + "fang"
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(_on_head)
	var L := float(o["fangs"])
	var sx := float(o["face_w"]) * float(o["jaw_w"])
	for s: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_TOOTH)
		var x := s * float(o["mouth_w"]) * 0.52
		var y0 := -0.02 + (_smile_y(x, o) + 0.02) * float(o["face_l"])
		var path := []
		for i in 6:
			var t := float(i) / 5.0
			var y := y0 + 0.0008 - (L + 0.0008) * t
			var xx := (x - s * 0.0004 * t) * lerpf(1.0, sx, 0.8)
			path.append(DC + Vector3(xx, y, _front_z(xx, y, o) + lerpf(-0.0014, 0.0004, smoothstep(0.0, 0.4, t))))
		b.round_tube(path, Vector3.BACK, 8, func(t: float) -> float: return 0.00185 * pow(1.0 - t, 0.62) + 0.00012)
	_grow(b)
	_cache[key] = renormal(b.commit())
	return _cache[key]


# ---------------- the hair ----------------

const E_W := 0.1          # the elevation where hair that hangs leaves the skull (its widest)


static func _dir(ph: float, e: float) -> Vector3:
	return Vector3(sin(ph) * cos(e), sin(e), cos(ph) * cos(e))


# The elevation where her skin is at height y, at bearing ph (read straight out of the table: the two rows it is between, then
# the place between them).
static func _elev_at(ph: float, y: float, o: Dictionary) -> float:
	var s: Table = o["_surf"]
	var bz := (rad_to_deg(wrapf(ph, -PI, PI)) + 180.0) * 0.5
	var j := clampi(int(bz), 0, 179)
	var fa := clampf(bz - j, 0.0, 1.0)
	var lo := 0
	var hi := 90
	var r0 := -1.0
	var r1 := -1.0
	while hi - lo > 1:
		var mid := (lo + hi) >> 1
		var r := lerpf(_node(s, mid, j, o), _node(s, mid, j + 1, o), fa)
		if sin(deg_to_rad(mid * 2.0 - 90.0)) * r < y:
			lo = mid
			r0 = r
		else:
			hi = mid
			r1 = r
	if r0 < 0.0:
		r0 = lerpf(_node(s, lo, j, o), _node(s, lo, j + 1, o), fa)
	if r1 < 0.0:
		r1 = lerpf(_node(s, hi, j, o), _node(s, hi, j + 1, o), fa)
	var e0 := deg_to_rad(lo * 2.0 - 90.0)
	var step := deg_to_rad(2.0)
	var y0 := sin(e0) * r0
	var f := clampf((y - y0) / maxf(sin(e0 + step) * r1 - y0, 1e-7), 0.0, 1.0)
	for k in 2:
		var r := lerpf(r0, r1, f)
		var e := e0 + step * f
		f = clampf(f + (y - sin(e) * r) / maxf(cos(e) * r * step + sin(e) * (r1 - r0), 1e-5), 0.0, 1.0)
	return e0 + step * f


static func _part_dir(h: Dictionary, f: float) -> Vector3:
	var a := Vector3(float(h["part_x"]) / 0.114, 0.5, 0.86).normalized()
	var c := Vector3(float(h["part_x"]) * 0.8, 0.9, -0.34).normalized()
	return a.slerp(c, f)


# (1 on the parting between its two ends, fading off it)
static func _on_part(d: Vector3, h: Dictionary) -> float:
	var a := _part_dir(h, 0.0)
	var c := _part_dir(h, 1.0)
	var n := a.cross(c).normalized()
	var along := smoothstep(-0.02, 0.06, a.cross(d).dot(n)) * smoothstep(-0.02, 0.06, d.cross(c).dot(n))
	return along * exp(-pow(d.dot(n) / 0.045, 2.0)) * float(h["part_k"])


# How far the hair stands off her skull the way d points (season_spring_head.gd's, with the style's fullness).
static func _vol(d: Vector3, h: Dictionary) -> float:
	var v := 0.007 + 0.008 * smoothstep(-0.3, 0.9, d.y)
	v += 0.006 * smoothstep(0.35, 0.95, d.y) * smoothstep(-0.6, 0.2, d.z)
	v += 0.013 * float(h["side"]) * smoothstep(0.35, 0.95, absf(d.x)) * smoothstep(-0.7, 0.1, d.y) * smoothstep(0.95, 0.35, d.y)
	v += 0.007 * smoothstep(0.2, -0.6, d.z) * smoothstep(-0.8, 0.0, d.y)
	v *= float(h["vol"])
	var front := smoothstep(0.05, 0.55, d.z) * smoothstep(-0.12, 0.3, d.y) * smoothstep(0.98, 0.6, d.y)
	v += float(h["lift"]) * front * lerpf(1.0, 0.55, smoothstep(-0.02, 0.1, d.x * signf(float(h["part_x"]) + 1e-6)))
	return v - 0.0035 * _on_part(d, h)


# A point of the hair over her skull.
static func _cap_pt(ph: float, e: float, fr: float, o: Dictionary) -> Vector3:
	var h: Dictionary = o["_h"]
	var d := _dir(ph, e)
	var s := _fast(d, o)
	var line := K.curve(h["line"], ph)
	var side := smoothstep(0.7, 1.05, absf(ph)) * smoothstep(1.75, 1.5, absf(ph) if ph < 0.0 or h["line"] != LINE_TUCK else absf(ph) + 0.25)
	var tap := lerpf(lerpf(0.07, 0.5, side), 1.0, smoothstep(line, line + lerpf(0.024, 0.032, side), s.y))
	if int(h["flow"]) == 2:
		# (drawn back: it comes out of her skin with no edge, lifts at once a little way off it, then swells slowly)
		tap = 0.03 + 0.3 * smoothstep(line + 0.001, line + 0.024, s.y) + 0.67 * smoothstep(line + 0.004, line + 0.08, s.y)
	return s + d * _vol(d, h) * lerpf(tap, 1.0, fr)


# One column of the hair at bearing ph, from her crown down: [points (from DC), how freely each hangs].
static func _column(ph: float, o: Dictionary) -> Array:
	var h: Dictionary = o["_h"]
	var fr: float = K.profile(h["free"], ph)
	var bot: float = K.curve(h["bottom"], ph)
	if float(h["hem"]) > 0.0:
		# (each lock ends in a soft point of its own length)
		var lc := _lock_ph(ph, h)
		var own := K.hash1(floorf((lc + PI) / TAU) * 1.7 + 0.3)
		bot -= float(h["hem"]) * (pow(0.5 + 0.5 * cos(lc), 0.6) - 0.5) * lerpf(0.5, 1.4, own) * lerpf(float(h["hem_front"]), lerpf(1.0, float(h["hem_back"]), smoothstep(1.8, 2.3, absf(ph))), smoothstep(0.8, 1.0, absf(ph)))
	var sweep: float = K.profile(h["sweep"], ph)
	var e_hl := _elev_at(ph, K.curve(h["line"], ph), o)
	var e_fr := maxf(E_W, _elev_at(ph, bot, o))
	var e_end := lerpf(e_hl, e_fr, fr)
	var pts := []
	var n := 46
	for i in n + 1:
		pts.append(_cap_pt(ph, lerpf(PI * 0.5, e_end, float(i) / n), fr, o))
	var last: Vector3 = pts[-1]
	var yb := lerpf(last.y, bot, smoothstep(0.0, 1.0, fr))
	if fr > 0.0 and yb < last.y - 0.003:
		var rw := Vector2(last.x, last.z).length()
		var az := atan2(last.x, last.z)
		var beside := smoothstep(1.65, 1.0, absf(ph)) * float(h["hug"])
		var m := 26
		for i in range(1, m + 1):
			var t := float(i) / m
			var y := lerpf(last.y, yb, t)
			var r := rw - float(h["taper"]) * t - float(h["turn"]) * pow(smoothstep(0.5, 1.0, t), 1.6)
			var a2 := az + sweep * smoothstep(0.15, 0.85, t)
			var rh := _skin_rh(a2, y, o)
			r = lerpf(r, maxf(rh + 0.013, r - 0.024), beside * smoothstep(0.0, 0.6, t))
			r = maxf(r, rh + 0.01)
			pts.append(Vector3(sin(a2) * r, y, cos(a2) * r))
	return [pts, fr, last.y]


# Her skin's distance from the head's upright axis at bearing ph and height y.
static func _skin_rh(ph: float, y: float, o: Dictionary) -> float:
	if y < -0.118:
		return 0.056
	var e := _elev_at(ph, y, o)
	return _rad(wrapf(ph, -PI, PI), e, o) * cos(e)


# The bearings of the columns: even round her head, closer where the hair's edge climbs (beside her face, behind an ear).
static func _bearings(h: Dictionary) -> Array:
	var n: int = h["cols"]
	var steps := 1440
	var cum := [0.0]
	for i in steps:
		var a := -PI + TAU * i / steps
		var a2 := a + TAU / steps
		var fr: float = K.profile(h["free"], a)
		var climb := absf(float(K.curve(h["bottom"], a2)) - float(K.curve(h["bottom"], a))) / (TAU / steps) * fr
		var turn := absf(float(K.profile(h["free"], a2)) - fr) / (TAU / steps)
		cum.append(float(cum[-1]) + 1.0 + minf(climb * 2.6, 3.2) + minf(turn * 0.2, 1.6) + 0.5 * exp(-pow(a / 0.9, 4.0)))
	var out := []
	var k := 0
	for j in n + 1:
		var want: float = float(cum[steps]) * j / n
		while k < steps - 1 and float(cum[k + 1]) < want:
			k += 1
		out.append(-PI + TAU * (k + clampf((want - float(cum[k])) / (float(cum[k + 1]) - float(cum[k])), 0.0, 1.0)) / steps)
	return out


# Which lock a bearing is in: TAU a lock, some wide and some narrow, closed round her head.
static func _lock_ph(ph: float, h: Dictionary) -> float:
	return ph * int(h["locks"]) + 0.5 * sin(ph * 3.0 + 1.0) + float(h["lock_w"]) * (1.1 * sin(ph * 5.0 + 2.3) + 0.7 * sin(ph * 8.0 + 0.4))


# (hair drawn back to a tie: soft sections running to it, wide and narrow, deeper nearer the tie)
static func _relief_tie(d: Vector3, h: Dictionary) -> Array:
	var n := (h["tie"] as Vector3).normalized()
	var e := n.cross(Vector3.RIGHT).normalized()
	var a := atan2(d.dot(n.cross(e)), d.dot(e))
	var far := acos(clampf(d.dot(n), -1.0, 1.0))
	var lc := _lock_ph(a + 0.1 * sin(far * 4.0), h)
	var lock := pow(0.5 + 0.5 * cos(lc), 0.5)
	var k := smoothstep(0.16, 0.45, far) * smoothstep(2.7, 1.3, far)
	return [float(h["lock_d"]) * (lock - 0.7) * k, 0.0, clampf(lerpf(0.72, 0.42 + 0.5 * lock, k), 0.0, 1.0)]


# The relief of the hair at bearing ph, `al` down the column, height y: [out, along the tangent, the shade there 0..1].
static func _relief(ph: float, al: float, y: float, h: Dictionary) -> Array:
	var out := 0.0
	var side := 0.0
	var shade := 0.72
	var nl: int = h["locks"]
	var wy: float = h["wave_y"]
	var grow_k := smoothstep(wy + 0.02, wy - 0.09, y)
	if float(h["curl"]) > 0.0:
		var lc := ph * nl + 1.3 * sin(al * 38.0 + sin(ph) * 3.0)
		var lock := 0.5 + 0.5 * cos(lc)
		var li := posmod(int(floorf((lc + PI) / TAU)), nl)
		var coil := 0.5 + 0.5 * sin(al * TAU / float(h["curl_l"]) + li * 2.39996 + 1.1 * cos(lc))
		var c := pow(lock, 0.6) * (0.45 + 0.55 * pow(coil, 0.7))
		return [float(h["curl"]) * c, 0.0, c]
	var w: float = h["wave"]
	var ph_w := 0.0
	if w > 0.0:
		# (the big waves run round her head together, each part of it a little behind the next)
		ph_w = -y * TAU / float(h["wave_l"]) + 1.1 * sin(ph * 2.0 + 0.6) + 0.55 * sin(ph * 5.0 + 1.9)
		var cr := 0.5 + 0.5 * sin(ph_w)
		out += w * grow_k * (cr - 0.35)
		side += w * 0.75 * grow_k * cos(ph_w)
		shade = lerpf(shade, 0.25 + 0.75 * cr, grow_k)
	if nl > 0:
		var lc := _lock_ph(ph, h) + (0.75 * grow_k * sin(ph_w + 0.8) if w > 0.0 else 0.4 * sin(al * 14.0))
		var lock := pow(0.5 + 0.5 * cos(lc), 0.6)
		out += float(h["lock_d"]) * (lock - 0.6) * (0.25 + 0.75 * grow_k)
		shade *= lerpf(1.0, 0.5 + 0.6 * lock, 0.45 + 0.55 * grow_k)
		if float(h["cleft"]) > 0.0:
			# (behind her head each lock lies apart from the next, a narrow dark parting between them)
			var gap := pow(0.5 - 0.5 * cos(lc), 4.0) * grow_k * smoothstep(1.7, 2.2, absf(ph))
			out -= float(h["cleft"]) * gap
			shade *= lerpf(1.0, 1.25 - 1.0 * gap, smoothstep(1.7, 2.2, absf(ph)))
	return [out, side, clampf(shade, 0.0, 1.0)]


static func _hair_mesh(o: Dictionary) -> ArrayMesh:
	var key: String = o["_key"] + "hair"
	if _cache.has(key):
		return _cache[key]
	var h: Dictionary = o["_h"]
	var nr: int = h["rows"]
	var az := _bearings(h)
	var rows := []
	var uvs := []
	var uv2s := []
	var hangs := []
	for r in nr + 4:
		rows.append([])
		uvs.append([])
		uv2s.append([])
		hangs.append([])
	for ph: float in az:
		var made := _column(ph, o)
		var pts: Array = made[0]
		var fr: float = made[1]
		var y_leave: float = made[2]
		var cum := [0.0]
		for i in range(1, pts.size()):
			cum.append(float(cum[-1]) + (pts[i] as Vector3).distance_to(pts[i - 1]))
		var total: float = cum[-1]
		var k := 0
		var col := []
		for r in nr + 1:
			var want := total * (1.0 - pow(1.0 - float(r) / nr, 1.2))
			while k < pts.size() - 2 and float(cum[k + 1]) < want:
				k += 1
			var seg := maxf(float(cum[k + 1]) - float(cum[k]), 1e-6)
			var p: Vector3 = (pts[k] as Vector3).lerp(pts[k + 1], clampf((want - float(cum[k])) / seg, 0.0, 1.0))
			var rel := _relief(ph, want, p.y, h) if int(h["flow"]) != 2 or int(h["locks"]) == 0 else _relief_tie(p.normalized(), h)
			# (none at the very crown; none where it tucks into her hairline)
			var fade := (smoothstep(0.03, 0.1, want) if int(h["flow"]) != 2 else 1.0) * lerpf(smoothstep(total, total - (0.05 if int(h["flow"]) != 2 else 0.024), want), 1.0, fr)
			var on := p.normalized().lerp(Vector3(p.x, 0.0, p.z).normalized(), smoothstep(0.03, -0.03, p.y)).normalized()
			var tan := Vector3(cos(ph), 0.0, -sin(ph))
			var q := p + on * float(rel[0]) * fade + tan * float(rel[1]) * fade
			col.append(q)
			rows[r].append(DC + q)
			uvs[r].append(Vector2(ph / TAU + 0.5, want / 0.36))
			uv2s[r].append(Vector2(lerpf(0.72, float(rel[2]), fade), smoothstep(total - 0.05, total, want) * fr))
			hangs[r].append(Color(fr, fr * smoothstep(0.08, -0.03, p.y), 0.0, 0.0))
		# the edge: tucked on down under her skin, or rolled under toward her head
		var edge: Vector3 = col[-1]
		var inw := -Vector3(edge.x, 0.0, edge.z).normalized()
		var e_hl := _elev_at(ph, K.curve(h["line"], ph), o)
		var th: float = h["thick"]
		var rin := [[0.0055, 0.0015], [0.0105, 0.008], [0.013, 0.02]]
		for j in 3:
			var d := _dir(ph, e_hl - 0.03 * (j + 1))
			var tuck := _fast(d, o) - d * (0.003 + 0.003 * j)
			var roll := edge + inw * float(rin[j][0]) * th + Vector3.UP * float(rin[j][1]) * th
			var rh := _skin_rh(atan2(roll.x, roll.z), roll.y, o) + 0.003
			var qh := Vector2(roll.x, roll.z)
			if qh.length() < rh:
				qh = qh.normalized() * rh
				roll = Vector3(qh.x, roll.y, qh.y)
			rows[nr + 1 + j].append(DC + tuck.lerp(roll, fr))
			uvs[nr + 1 + j].append(Vector2(ph / TAU + 0.5, (total + 0.006 * (j + 1)) / 0.36))
			uv2s[nr + 1 + j].append(Vector2(lerpf(0.7, 0.42 - 0.1 * j, fr), fr))
			hangs[nr + 1 + j].append(Color(fr, fr * smoothstep(0.08, -0.03, edge.y), 0.0, 0.0))
	var b := K.Bag.new()
	b.use(_on_head)
	b.paint(Color(0, 0, 0, 0), P_HAIR)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, false, uvs, uv2s)
	var nc := az.size()
	for r in nr + 4:
		for j in nc:
			b.col[r * nc + j] = hangs[r][j]
	_flip_roll(b, nr, nc)
	_grow(b)
	_cache[o["_key"] + "cap"] = b.commit()
	var from: int = b.v.size()
	for w in h["wisps"]:
		_wisp(b, w, o)
	for w in h["sweeps"]:
		_sweep(b, w, o)
	if int(h["baby"]) > 0:
		_babies(b, o)
	if not (h["twist"] as Array).is_empty():
		_twists(b, o)
	var tips := PackedVector3Array()
	for g in h["under"]:
		_under(b, g, o, tips)
	if not (h["coils"] as Dictionary).is_empty():
		_coils(b, h["coils"], o)
	if h["tail"] == "bun":
		_bun(b, o)
	elif h["tail"] == "pony":
		_pony(b, o)
	_grow(b, from)
	for i in tips.size():
		tips[i] = grow(tips[i])
	_cache[o["_key"] + "tips"] = tips
	_cache[key] = _soft_edge(renormal(b.commit()), nr, nc)
	return _cache[key]


# (the last rows, over the edge and in under it, lit much as the hair just above them: lit as built, facing down, they drew a
# black outline round her forehead)
static func _soft_edge(m: ArrayMesh, nr: int, nc: int) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	for j in nc:
		var up := n[(nr - 3) * nc + j]
		for r in range(nr - 2, nr + 4):
			var i := r * nc + j
			var w := smoothstep(nr - 3.0, nr - 0.5, float(r)) * lerpf(0.92, 0.6 if r <= nr + 1 else 0.3, c[i].r)
			n[i] = n[i].lerp(up, w).normalized()
	arr[Mesh.ARRAY_NORMAL] = n
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


# (the rolled edge faces down and in: grid() wound it by "away from the head's middle", so its triangles are turned to go on
# round from the rows above, or the smooth normals would cancel along the hem)
static func _flip_roll(b, nr: int, nc: int) -> void:
	for t in b.idx.size() / 3:
		var a: int = b.idx[t * 3]
		var c: int = b.idx[t * 3 + 1]
		var d: int = b.idx[t * 3 + 2]
		var r0: int = mini(a / nc, mini(c / nc, d / nc))
		if r0 < nr:
			continue
		# (in (row, column) steps every triangle above winds one way: keep that way)
		var ra := Vector2(a / nc, a % nc)
		var rc := Vector2(c / nc, c % nc)
		var rd := Vector2(d / nc, d % nc)
		if (rc - ra).cross(rd - ra) < 0.0:
			b.idx[t * 3 + 1] = d
			b.idx[t * 3 + 2] = c


# A loose lock from her hairline at bearing w[0], w[1] long, w[2] half wide: a flat tapering ribbon in a soft S.
static func _wisp(b, w: Array, o: Dictionary) -> void:
	var h: Dictionary = o["_h"]
	var ph: float = w[0]
	var s := signf(ph)
	var y0: float = float(K.curve(h["line"], ph)) + 0.012
	var path := []
	var n := 18
	for i in n + 1:
		var t := float(i) / n
		var y := y0 - float(w[1]) * t
		var a := ph + s * (0.028 * sin(t * PI * 1.4) - 0.03 * t)
		var r := _skin_rh(a, y, o) + lerpf(0.004, 0.012, smoothstep(0.0, 0.5, t)) + 0.004 * sin(t * PI * 2.0)
		path.append(DC + Vector3(sin(a) * r, y, cos(a) * r))
	var outs := []
	for p in path:
		outs.append(Vector3((p as Vector3).x, 0.0, (p as Vector3).z - DC.z).normalized())
	var hw: float = w[2]
	H.leaf(b, path, outs, func(t: float) -> float: return hw * (0.3 + 0.7 * smoothstep(0.0, 0.3, t)) * (1.0 - 0.96 * pow(smoothstep(0.3, 1.0, t), 1.3)),
			func(t: float) -> float: return 0.0016 * (1.0 - 0.9 * t), func(_t: float) -> float: return 0.85, 0.3 + 0.2 * s + ph * 0.1, P_HAIR, 6)


# Fine short hairs growing out of her skin all along the front hairline and lying back over the hair behind it, each its own
# length and a little its own way, a hair's breadth off it: what breaks the line of hair that is drawn back.
static func _babies(b, o: Dictionary) -> void:
	var h: Dictionary = o["_h"]
	var tie := (h["tie"] as Vector3).normalized()
	var n: int = h["baby"]
	for i in n:
		var r1 := K.hash1(i * 1.43 + 2.0)
		var r2 := K.hash1(i * 2.29 + 5.0)
		var r3 := K.hash1(i * 3.61 + 8.0)
		var ph := lerpf(-1.12, 1.12, (i + 0.5 + (r1 - 0.5) * 0.9) / n)
		if float(h["shave"]) * ph > 0.6:
			continue
		var d0 := _dir(ph, _elev_at(ph, float(K.curve(h["line"], ph)) + lerpf(-0.0045, 0.004, r2), o))
		var back := (tie - d0 * tie.dot(d0)).normalized().rotated(d0, (r3 - 0.5) * 1.1)
		var turn := lerpf(0.13, 0.3, r2 * r2)
		var lift := lerpf(0.0008, 0.0034, r1)
		var path := []
		var outs := []
		for k in 6:
			var t := k / 5.0
			var d := (d0 * cos(turn * t) + back.rotated(d0, (r1 - 0.5) * 0.9 * t) * sin(turn * t)).normalized()
			path.append(DC + _cap_pt(atan2(d.x, d.z), asin(clampf(d.y, -1.0, 1.0)), 0.0, o) + d * (lift * sin(t * 2.6) - 0.0003 * (1.0 - t)))
			outs.append(d)
		var hw := lerpf(0.00045, 0.0009, r3)
		var from: int = b.v.size()
		H.leaf(b, path, outs, func(t: float) -> float: return hw * (0.35 + 0.65 * smoothstep(0.0, 0.3, t)) * (1.0 - 0.9 * smoothstep(0.35, 1.0, t)),
				func(t: float) -> float: return 0.00045 * (1.0 - 0.8 * t), func(_t: float) -> float: return lerpf(0.75, 1.0, r2), r1, P_HAIR, 3)
		for k in range(from, b.col.size()):
			b.col[k].b = 1.0   # (the shader's mark: lit as the hair they lie on, not as little sticks)


static func _tie_at(o: Dictionary) -> Array:
	var d := (o["_h"]["tie"] as Vector3).normalized()
	return [_fast(d, o) + d * _vol(d, o["_h"]), d]


# A soft wound bun at the tie.
static func _bun(b, o: Dictionary) -> void:
	var at := _tie_at(o)
	var d: Vector3 = at[1]
	var c: Vector3 = DC + at[0] + d * 0.02
	var u := d.cross(Vector3.RIGHT).normalized()
	var w := d.cross(u).normalized()
	b.group()
	b.paint(Color(0.4, 1.0, 1.0, 0.3), P_HAIR)
	b.blob(c, 18, 30, func(q: Vector3) -> Vector3:
		var a := atan2(q.z, q.x)
		var coil := 0.5 + 0.5 * sin(a * 2.0 + q.y * 7.5)
		var r := 0.043 + 0.0055 * pow(coil, 0.7) * smoothstep(1.0, 0.8, absf(q.y))
		return (u * q.x + w * q.z) * r + d * q.y * r * 0.78)


# A soft lock laid over the front of her hair (SIDE_SWEEP, CURTAIN).
static func _sweep(b, w: Array, o: Dictionary) -> void:
	var pts := []
	for i in range(1, w.size()):
		var a: float = w[i][0]
		var s := _fast(_dir(a, _elev_at(a, w[i][1], o)), o)
		pts.append(s + s.normalized() * float(w[i][2]))
	var path: Array = K.spline(pts, 20)
	var outs := []
	for i in path.size():
		outs.append((path[i] as Vector3).normalized())
		path[i] = DC + (path[i] as Vector3)
	var hw: float = w[0]
	H.leaf(b, path, outs, func(t: float) -> float: return hw * (0.04 + 0.96 * smoothstep(0.02, 0.58, t)) * (1.0 - 0.97 * pow(smoothstep(0.55, 1.0, t), 1.4)),
			func(t: float) -> float: return 0.0042 * (0.1 + 0.9 * smoothstep(0.05, 0.5, t)) * (1.0 - 0.9 * smoothstep(0.5, 1.0, t)),
			func(t: float) -> float: return lerpf(0.72, 0.86, smoothstep(0.0, 0.5, t)), K.hash1(hw * 991.0 + float(w[1][0])), P_HAIR, 8, 0.1)


# Locks coming out from under her hair, a row of them (bearings `from` .. `to`, `n` of them):
#   mode "hem"   down the inside of the hair's surface from `up` above its edge to `down` past it
#   mode "skin"  down her nape from y0 to y1, `off` [at the top, at the end] off her skin
#   jit (their lengths' spread), in (how far under), flick (their ends out + / in -), w, t (half width and thickness),
#   uneven (0 much alike .. 1 wide and narrow, near and far), tip (1.5 a sharp point .. 2.5 a soft round one)
static func _under(b, g: Dictionary, o: Dictionary, tips: PackedVector3Array) -> void:
	var n: int = g["n"]
	var m := 13
	for i in n:
		var r1 := K.hash1(i * 1.71 + n)
		var r2 := K.hash1(i * 2.37 + n * 3.0)
		var r3 := K.hash1(i * 3.13 + n * 7.0)
		var un := float(g.get("uneven", 0.0))
		var ph := wrapf(lerpf(float(g["from"]), float(g["to"]), (i + 0.5 + (r1 - 0.5) * lerpf(0.5, 0.95, un)) / n), -PI, PI)
		var more := (r2 - 0.5) * 2.0 * float(g["jit"])
		var path := []
		var outs := []
		if g["mode"] == "skin":
			var rh := 0.0
			var fall := (float(g["y0"]) - float(g["y1"]) - more) / m
			for k in m + 1:
				var t := float(k) / m
				var y := lerpf(float(g["y0"]), float(g["y1"]) + more, t)
				var a := ph + 0.07 * (r3 - 0.5) * 2.0 * sin(t * 2.6)
				# (it hangs: where her jaw ends over her neck it doesn't tuck in under it)
				rh = maxf(_skin_rh(a, y, o), rh - 0.3 * fall)
				var r := rh + lerpf(g["off"][0], g["off"][1], t) + float(g["flick"]) * pow(t, 3.0) * lerpf(0.4, 1.6, r3)
				path.append(Vector3(sin(a) * r, y, cos(a) * r))
				outs.append(Vector3(sin(a), 0.25, cos(a)).normalized())
		else:
			var pts: Array = _column(ph, o)[0]
			var cum := [0.0]
			for k in range(pts.size() - 1, 0, -1):
				cum.append(float(cum[-1]) + (pts[k] as Vector3).distance_to(pts[k - 1]))
			var last: Vector3 = pts[-1]
			var az := atan2(last.x, last.z)
			var down := maxf(float(g["down"]) + more, 0.004)
			for k in m + 1:
				var t := float(k) / m
				var s := lerpf(-float(g["up"]), down, t)
				var p := last
				if s < 0.0:
					var q := 0
					while q < cum.size() - 2 and float(cum[q + 1]) < -s:
						q += 1
					var f := clampf((-s - float(cum[q])) / maxf(float(cum[q + 1]) - float(cum[q]), 1e-6), 0.0, 1.0)
					p = (pts[pts.size() - 1 - q] as Vector3).lerp(pts[maxi(pts.size() - 2 - q, 0)], f)
				else:
					p = last + Vector3.DOWN * s
				var a := atan2(p.x, p.z) + 0.05 * (r3 - 0.5) * 2.0 * sin(t * 3.0)
				var r := Vector2(p.x, p.z).length() - float(g["in"]) * lerpf(1.0, 0.65 if g.has("late") else 0.25, smoothstep(float(g.get("late", 0.2)), 1.0, t)) + float(g["flick"]) * pow(t, 2.5) * lerpf(0.3, 1.5, r3)
				r = maxf(r, _skin_rh(a, p.y, o) + 0.005)
				path.append(Vector3(sin(a) * r, p.y, cos(a) * r))
				outs.append(Vector3(sin(a), 0.1, cos(a)))
			var _z := az
		# (a little up from the very end, which is as fine as a hair)
		# (not of those lying in under the rest: a flame on one stood half inside the hair over it)
		if g["mode"] != "skin":
			tips.append(DC + (path[m - 3] as Vector3))
		for k in path.size():
			path[k] = DC + (path[k] as Vector3)
		var hw := float(g["w"]) * lerpf(0.75 - 0.2 * un, 1.25 + 0.1 * un, r3 if un > 0.0 else r1)
		var th := float(g["t"])
		var tip := float(g.get("tip", 1.5))
		var tf: float = g.get("from_t", 0.42)
		H.leaf(b, path, outs,
				func(t: float) -> float: return hw * lerpf(0.5, 1.0, smoothstep(0.0, 0.35, t)) * (1.0 - 0.97 * pow(clampf((t - tf) / (1.0 - tf), 0.0, 1.0), tip)),
				func(t: float) -> float: return th * lerpf(0.12, 1.0, smoothstep(0.1, 0.65, t)) * (1.0 - 0.95 * pow(smoothstep(0.6, 1.0, t), 1.4)),
				func(t: float) -> float: return lerpf(float(g.get("shade0", 0.28)), 0.9, smoothstep(0.1, 0.75, t)) * lerpf(0.82, 1.0, r2), r3, P_HAIR, g.get("sides", 8), 0.12)


# Corkscrew curls all over her hair: each starts on the surface under them and winds out and down to the outline of the
# whole shape (an egg round `c`, half sizes `e`), never over her face.
static func _coils(b, g: Dictionary, o: Dictionary) -> void:
	var h: Dictionary = o["_h"]
	var c: Vector3 = g["c"]
	var e: Vector3 = g["e"]
	var sd := float(g["seed"])
	var ears: bool = g.get("ears", false)   # (her ears show: no curls hang in front of them)
	var egg := func(d: Vector3) -> Vector3:
		var k := 1.0 / sqrt(d.x * d.x / (e.x * e.x) + d.y * d.y / (e.y * e.y) + d.z * d.z / (e.z * e.z))
		return d * k
	var shade := func(p: Vector3) -> float:
		var q := p - DC - c
		var k := sqrt(q.x * q.x / (e.x * e.x) + q.y * q.y / (e.y * e.y) + q.z * q.z / (e.z * e.z))
		return smoothstep(0.66, 1.03, k)
	# (how low a curl may hang at a bearing: over the forehead no lower than just past the hairline, beside the face and round
	# the back to `low`)
	var low := func(ph: float) -> float:
		var a := absf(ph)
		var lift := float(K.curve(h["line"], ph)) - 0.006
		return lerpf(maxf(lift, 0.045), float(g["low"]), smoothstep(1.75, 2.05, a) if ears else smoothstep(1.0, 1.5, a))
	var n: int = g["n"]
	var tris := 0
	for i in n:
		var r1 := K.hash1(i * 1.37 + sd)
		var r2 := K.hash1(i * 2.11 + sd * 3.0)
		var r3 := K.hash1(i * 3.73 + sd * 5.0)
		var r4 := K.hash1(i * 5.19 + sd * 7.0)
		var y := 1.0 - 2.0 * pow((i + 0.5) / n, 1.22)   # (closer together over the top)
		var a := i * 2.399963 + (r1 - 0.5) * 0.5
		var rr := sqrt(maxf(1.0 - y * y, 0.0))
		var d := Vector3(sin(a) * rr, y, cos(a) * rr)
		var ph := atan2(d.x, d.z)
		var root: Vector3 = c + (egg.call(d) as Vector3) * float(g["root"])
		var floor_y: float = low.call(ph)
		if root.y < floor_y + 0.012 or root.y < -0.085:
			continue
		if absf(ph) < (1.85 if ears else 1.36) and root.y < (0.045 if ears else 0.03):   # (1.36: her hair hangs behind that; a curl before it hung in the air)
			continue
		if absf(ph) < 1.02 and root.y < float(K.curve(h["line"], ph)) + 0.004:
			continue
		# down the shape from there (a curl near the top takes its own way down), a little to one side
		var down := (Vector3.DOWN - d * Vector3.DOWN.dot(d))
		down = (down + Vector3(cos(a), 0.0, -sin(a)) * (r2 - 0.5) * 1.1).normalized()
		var turn := float(g["len"]) * lerpf(0.75, 1.2, r3) / 0.16 * float(g["droop"])
		turn *= lerpf(1.0, 0.45, smoothstep(0.5, 0.96, y))
		var d2 := (d * cos(turn) + down * sin(turn)).normalized()
		var out := 1.0 + (r4 - 0.4) * float(g["jit"])
		var end: Vector3 = c + (egg.call(d2) as Vector3) * out
		var ph2 := atan2(end.x, end.z)
		var fl: float = low.call(ph2)
		if end.y < fl:
			# (it curls up short instead)
			end.y = fl + 0.004 * r2
			var hz := Vector2(end.x - c.x, end.z - c.z)
			var keep := Vector2((egg.call(d) as Vector3).x, (egg.call(d) as Vector3).z).length()
			if hz.length() < keep:
				hz = hz.normalized() * keep
				end.x = c.x + hz.x
				end.z = c.z + hz.y
		var mid: Vector3 = c + (egg.call((d * cos(turn * 0.35) + down * sin(turn * 0.35)).normalized()) as Vector3) * lerpf(1.0, out, 0.5)
		var path := []
		for k in 13:
			var t := k / 12.0
			var p := root * (1.0 - t) * (1.0 - t) + (mid * 2.0 - (root + end) * 0.5) * 2.0 * t * (1.0 - t) + end * t * t
			# (beside her face it keeps back of her cheek)
			p.z = minf(p.z, lerpf(-0.058 if ears else 0.058, 0.2, smoothstep(0.035, 0.08, p.y)))
			path.append(DC + p)
		var cs := {"r": float(g["r"]) * lerpf(0.8, 1.2, r3), "w": float(g["w"]) * lerpf(0.85, 1.15, r1), "pitch": float(g["pitch"]) * lerpf(0.88, 1.16, r2),
				"segs": g["segs"], "rope": g["rope"], "phase": r4, "rnd": r1, "hand": 1.0 if r2 > 0.45 else -1.0, "taper": g["taper"]}
		tris += H.coil(b, path, cs, shade, P_HAIR)
	_cache[o["_key"] + "coil_tris"] = tris


# A ponytail from the tie: up and out of it, then falling behind her head in locks of their own lengths, clear of her neck,
# collar and wings.
static func _pony(b, o: Dictionary) -> void:
	var at := _tie_at(o)
	var g: Dictionary = o["_h"]["tail_o"]
	var d: Vector3 = at[1]
	var c: Vector3 = DC + at[0]
	var L := float(g["len"])
	var R := float(g["r"])
	var off := float(g["out"])
	var wv := float(g["wave"])
	# one easy arc: out of the tie the way it points, over, and down
	var rise := 2.0 * off * d.y / maxf(-d.z, 0.2)
	var pts := [c - d * 0.016]
	for k in 13:
		var t := k / 12.0
		pts.append(c + d * 0.004 + Vector3(wv * sin(t * 5.0) * t, rise * t - (rise + L) * t * t, -off * (1.0 - (1.0 - t) * (1.0 - t)) + 0.018 * pow(t, 4.0)))
	var n := 34
	var path: Array = K.spline(pts, n)
	var fr: Array = K.frames(path, Vector3.UP)
	var body := func(t: float) -> float:
		return lerpf(0.0125, R, smoothstep(0.05, 0.42, t)) * (1.0 - 0.55 * pow(smoothstep(0.5, 1.0, t), 1.3))
	var outs := []
	for i in n + 1:
		outs.append(fr[i][1])
	# (its heart: a round full lock, furrowed)
	H.leaf(b, path, outs, func(t: float) -> float: return (body.call(t) as float) * 0.92 * (1.0 - 0.96 * smoothstep(0.7, 0.98, t)),
			func(t: float) -> float: return (body.call(t) as float) * 0.8 * (1.0 - 0.96 * smoothstep(0.7, 0.98, t)),
			func(t: float) -> float: return lerpf(0.4, 0.62, smoothstep(0.0, 0.3, t)), 0.37, P_HAIR, 14, 0.12)
	var cnt: int = g["n"]
	for k in cnt:
		var r1 := K.hash1(k * 1.93 + 4.0)
		var r2 := K.hash1(k * 2.71 + 9.0)
		var a := TAU * (k + 0.4 * (r1 - 0.5)) / cnt + 0.3
		var t0 := 0.03
		var t1 := lerpf(0.8, 1.0, r2)
		var lp := []
		var lo := []
		var m := 20
		for i in m + 1:
			var u := float(i) / m
			var f := lerpf(t0, t1, u) * n
			var q := mini(int(f), n - 1)
			var p := (path[q] as Vector3).lerp(path[q + 1], f - q)
			var side := (fr[q][0] as Vector3).lerp(fr[q + 1][0], f - q)
			var up := (fr[q][1] as Vector3).lerp(fr[q + 1][1], f - q)
			var aa := a + 0.7 * u * (1.0 if k % 2 == 0 else 0.35)
			var od := side * cos(aa) + up * sin(aa)
			var rr: float = body.call(lerpf(t0, t1, u))
			lp.append(p + od * (rr * 0.72 + 0.012 * pow(u, 4.0) * r1) + side * wv * 0.5 * sin(u * 7.0 + k * 2.0) * u)
			lo.append(od)
		var hw := R * lerpf(0.42, 0.62, r1)
		H.leaf(b, lp, lo,
				func(t: float) -> float: return hw * lerpf(0.34, 1.0, smoothstep(0.03, 0.42, t)) * (1.0 - 0.97 * pow(smoothstep(0.66, 1.0, t), 1.3)),
				func(t: float) -> float: return R * 0.3 * lerpf(0.4, 1.0, smoothstep(0.03, 0.4, t)) * (1.0 - 0.95 * pow(smoothstep(0.55, 1.0, t), 1.4)),
				func(t: float) -> float: return lerpf(0.55, 0.95, smoothstep(0.0, 0.35, t)) * lerpf(0.84, 1.0, r2), r1, P_HAIR, 8, 0.14)
	H.band(b, c + d * 0.012, d, 0.0135, 0.0046, P_HAIR)


# Where the little particles rise from (motes.gd; model space): n points spread over her hair (over y `from`), or the ends of
# her locks.
static func roots(opts: Dictionary, n: int, from := 2.0) -> PackedVector3Array:
	var o := full(opts)
	var all := PackedVector3Array()
	var ms := [_hair_mesh(o)]
	if not (o["_h"]["long"] as Dictionary).is_empty():
		ms.append(_fall_mesh(o))
	for m: ArrayMesh in ms:
		for p: Vector3 in m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			# (not beside her face)
			if p.y > from and (p.z < 0.07 or p.y > 2.2):
				all.append(p)
	var out := PackedVector3Array()
	for i in n:
		out.append(all[int(fposmod(i * 0.618034 + 0.21, 1.0) * all.size()) % all.size()])
	return out


static func ends(opts: Dictionary) -> PackedVector3Array:
	var o := full(opts)
	_hair_mesh(o)
	return _cache[o["_key"] + "tips"]


# The hair's surface at model height y, bearing a (drape_hair.gd's cap_at). It is asked for some ten thousand times by the long
# sheet, so it is kept as a table too: every 2 degrees round her, every 2.5 up, [how far from her upright axis, how high].
static func _cap_node(s: Table, i: int, j: int, o: Dictionary) -> int:
	var at := i * 181 + j
	if s.a[at] < 0.0:
		var a := deg_to_rad(j * 2.0 - 180.0)
		var e := deg_to_rad(i * 2.5 - 90.0)
		var sk := _dir(a, e) * _rad(a, e, o)
		var c := _cap_pt(a, e, 0.0, o)
		var p := grow(DC + (c if c.length() > sk.length() and sk.y > float(K.curve(o["_h"]["line"], a)) else sk))
		s.keep(at, Vector2(p.x, p.z - HEAD_C.z).length(), p.y)
	return at


static func _cap_r(s: Table, j: int, y: float, o: Dictionary) -> float:
	var lo := 0
	var hi := 72
	while hi - lo > 1:
		var mid := (lo + hi) >> 1
		if s.b[_cap_node(s, mid, j, o)] < y:
			lo = mid
		else:
			hi = mid
	var p := _cap_node(s, lo, j, o)
	var q := _cap_node(s, hi, j, o)
	return lerpf(s.a[p], s.a[q], clampf((y - s.b[p]) / maxf(s.b[q] - s.b[p], 1e-6), 0.0, 1.0))


static func _cap_at(y: float, a: float, o: Dictionary) -> Vector3:
	if not o.has("_caps"):
		o["_caps"] = Table.new(73 * 181)
	var s: Table = o["_caps"]
	var bz := (rad_to_deg(wrapf(a, -PI, PI)) + 180.0) * 0.5
	var j := clampi(int(bz), 0, 179)
	var r := lerpf(_cap_r(s, j, y, o), _cap_r(s, j + 1, y, o), clampf(bz - j, 0.0, 1.0))
	return Vector3(sin(a) * r, y, HEAD_C.z + cos(a) * r)


# The long sheet's upper edge moved to run right along under her twists (it starts at one height round her head, lower beside
# her face), so that no edge shows.
static func _top_under_twist(m: ArrayMesh, top0: float, o: Dictionary) -> ArrayMesh:
	const FROM := 2.07
	var arr := m.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in vs.size():
		var p := vs[i]
		if p.y <= FROM:
			continue
		var h := Vector2(p.x, p.z - HEAD_C.z)
		var a := atan2(h.x, h.y)
		var top := top0 - 0.04 * smoothstep(1.2, 0.87, absf(a))
		var y := lerpf(FROM, K.curve(o["_h"]["twist"], absf(a)), clampf((p.y - FROM) / (top - FROM), 0.0, 1.0))
		var c0 := _cap_at(p.y, a, o)
		var c1 := _cap_at(y, a, o)
		var r := h.length() + Vector2(c1.x, c1.z - HEAD_C.z).length() - Vector2(c0.x, c0.z - HEAD_C.z).length()
		# (a little proud of the hair under it, or that shows through between two of its rows)
		r += 0.0035 * smoothstep(FROM, FROM + 0.05, y)
		vs[i] = Vector3(sin(a) * r, y, HEAD_C.z + cos(a) * r)
	arr[Mesh.ARRAY_VERTEX] = vs
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, m.surface_get_format(0))
	return out


# A twist of her hair drawn back from beside the parting on each side, meeting behind her head: `twist` [bearing, model y].
static func _twists(b, o: Dictionary) -> void:
	var tw: Array = o["_h"]["twist"]
	for s: float in [1.0, -1.0]:
		var n := 58
		var a0: float = tw[0][0]
		var path := []
		var outs := []
		for i in n:
			var a := lerpf(a0, PI + 0.05, float(i) / (n - 1))
			var p := _cap_at(K.curve(tw, minf(a, PI)), s * a, o)
			p = PIVOT + (p - PIVOT) / GROW
			var on := (p - DC).normalized()
			path.append(p + on * 0.003)
			outs.append(on)
		# (one soft lock turned over and over on itself)
		for i in n:
			var tan := ((path[mini(i + 1, n - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
			outs[i] = (outs[i] as Vector3).rotated(tan, s * i * PI / 6.5)
		H.leaf(b, path, outs, func(t: float) -> float: return 0.0112 * smoothstep(-0.12, 0.2, t) * lerpf(1.0, 0.8, t),
				func(t: float) -> float: return 0.0068 * smoothstep(-0.12, 0.2, t),
				func(t: float) -> float: return 0.86, 0.3 + 0.2 * s, P_HAIR, 8, 0.12)


static func _fall_mesh(o: Dictionary) -> ArrayMesh:
	var key: String = o["_key"] + "fall"
	if not _cache.has(key):
		var lo: Dictionary = (o["_h"]["long"] as Dictionary).duplicate()
		lo.erase("on")
		lo["part"] = P_FALL
		var m: ArrayMesh = renormal(H.sheet(func(y: float, a: float) -> Vector3: return _cap_at(y, a, o), HEAD_C, lo))
		_cache[key] = renormal(_top_under_twist(m, float(lo["top"]), o)) if not (o["_h"]["twist"] as Array).is_empty() else m
	return _cache[key]


# ---------------- the material ----------------

static func material(o: Dictionary, pal: Dictionary, two_sided := false, no_shadows := false) -> ShaderMaterial:
	var h: Dictionary = o["_h"]
	var params := {}
	for k in pal:
		params[k + "_col"] = Color(str(pal[k]))
	for k in ["eye", "eye_w", "nose_w", "face_w", "jaw_w", "face_l", "mouth_w", "smile", "smirk", "open", "lip_up", "lip_lo", "age",
			"lift", "lid_h", "lid_p", "lid_lo", "crease", "crease_k", "iris", "pupil", "gaze", "eye_glow", "liner", "shadow",
			"brow_y", "brow_arch", "brow_w", "brow_len", "brow_slant", "brow_cock", "brow_k", "lip_k", "gloss", "blush_k", "freckles",
			"contour", "mole"]:
		params["o_" + k] = o[k]
	var ha := PackedFloat32Array()
	var hy := PackedFloat32Array()
	for r in h["line"]:
		ha.append(r[0])
		hy.append(r[1])
	params["hl_n"] = ha.size()
	while ha.size() < 32:
		ha.append(9.0)
		hy.append(0.0)
	params["hl_a"] = ha
	params["hl_y"] = hy
	var a := _part_dir(h, 0.0)
	var c := _part_dir(h, 1.0)
	params["part_a"] = a
	params["part_b"] = c
	params["part_n"] = a.cross(c).normalized()
	params["part_k"] = float(h["part_k"])
	params["flow"] = int(h["flow"])
	var td := (h["tie"] as Vector3).normalized()
	params["tie_n"] = td
	params["tie_e"] = td.cross(Vector3.RIGHT).normalized()
	params["tips"] = float(h["tips"])
	params["sheen_k"] = float(h["sheen"])
	params["ring_k"] = float(h["ring"])
	params["o_back"] = o["back"]
	params["curly"] = 1.0 if float(h["curl"]) > 0.0 else 0.0
	params["shave"] = float(h["shave"])
	params["burn"] = h["burn"]
	var es := PackedFloat32Array()
	var ey := PackedFloat32Array()
	for r in LINE_EARS:
		es.append(r[0])
		ey.append(r[1])
	params["ear_a"] = es
	params["ear_y"] = ey
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "",
			", shadows_disabled" if no_shadows else ""]
	return K.material("basic_woman_head" + ("2" if two_sided else "") + ("n" if no_shadows else ""), head + _code(), params)


static func _code() -> String:
	var s := SHADER
	for e in [["$DC", DC], ["$PIVOT", PIVOT], ["$EAR", EAR]]:
		var v: Vector3 = e[1]
		s = s.replace(e[0], "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z])
	return s.replace("$GROW", "%.5f" % GROW).replace("$NOSE_Y", "%.5f" % WF.NOSE_Y).replace("$MOUTH_Y", "%.5f" % WF.MOUTH_Y) \
			.replace("$CHIN_Y", "%.5f" % WF.CHIN_Y)


const SHADER := """
uniform vec3 skin_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col; uniform vec3 hair_tip_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 amber_col; uniform vec3 white_col;
uniform vec3 brows_col; uniform vec3 lashes_col; uniform vec3 lids_col;
uniform vec3 lips_col; uniform vec3 lips_dark_col; uniform vec3 blush_col; uniform vec3 freckle_col; uniform vec3 tooth_col;
uniform vec2 o_eye; uniform float o_eye_w; uniform float o_nose_w; uniform float o_face_w; uniform float o_jaw_w; uniform float o_face_l;
uniform float o_mouth_w; uniform float o_smile; uniform float o_smirk; uniform float o_open; uniform float o_lip_up; uniform float o_lip_lo;
uniform float o_age; uniform float o_lift; uniform float o_lid_h; uniform float o_lid_p; uniform float o_lid_lo; uniform float o_crease;
uniform float o_crease_k; uniform float o_iris; uniform float o_pupil; uniform vec2 o_gaze; uniform float o_eye_glow; uniform float o_liner;
uniform float o_shadow; uniform float o_brow_y; uniform float o_brow_arch; uniform float o_brow_w; uniform float o_brow_len;
uniform float o_brow_slant; uniform float o_brow_cock; uniform float o_brow_k; uniform float o_lip_k; uniform float o_gloss;
uniform float o_blush_k; uniform float o_freckles; uniform float o_contour; uniform vec3 o_mole;
uniform int hl_n; uniform float hl_a[32]; uniform float hl_y[32];
uniform vec3 part_a; uniform vec3 part_b; uniform vec3 part_n; uniform float part_k; uniform int flow;
uniform vec3 tie_n; uniform vec3 tie_e; uniform float tips; uniform float sheen_k; uniform float curly; uniform float ring_k; uniform vec3 o_back;
uniform vec3 tie_col; uniform vec3 burn_a_col; uniform vec3 burn_b_col; uniform vec2 burn; uniform float shave;
uniform float ear_a[27]; uniform float ear_y[27];
varying vec3 rp;
varying float part;
varying vec4 vcol;

const vec3 DC = $DC;
const vec3 PIVOT = $PIVOT;
const float GROW = $GROW;
const float NOSE_Y = $NOSE_Y;
const float MOUTH_Y = $MOUTH_Y;
const float CHIN_Y = $CHIN_Y;
const vec3 EAR = $EAR;

vec3 unit(vec3 v, vec3 fb) { float l2 = dot(v, v); return l2 > 1e-20 ? v * inversesqrt(l2) : fb; }
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }

void vertex() {
	part = CUSTOM0.w;
	// (the neck and the long hair: built where they are, not grown)
	bool model_space = (part < 0.5 && COLOR.a < 0.75) || (part > 1.5 && part < 2.5);
	rp = model_space ? CUSTOM0.xyz : PIVOT + (CUSTOM0.xyz - PIVOT) / GROW;
	vcol = COLOR;
}

float pw(float x, float y) { return pow(max(abs(x), 1e-9), y); }
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float soft_in(float d, float s) { float fw = max(fwidth(d), 1e-5) + s; return 1.0 - smoothstep(-fw, fw, d); }
float seg_d(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }
float gs(vec2 p, vec2 s) { vec2 q = p / s; return exp(-dot(q, q)); }

// (woman_head.gd's _warp: from her own face to the shared one everything is painted on)
vec2 warp(vec2 q) {
	float y = q.y;
	float s = 1.0 + (o_face_w - 1.0) * (1.0 - smoothstep(-0.02, 0.03, y)) + (o_jaw_w - 1.0) * (1.0 - smoothstep(-0.075, -0.025, y));
	s = mix(1.0, s, smoothstep(-0.16, -0.125, y));
	float x = q.x / s;
	x *= 1.0 + (1.0 / o_nose_w - 1.0) * (1.0 - smoothstep(0.012, 0.03, abs(x))) * smoothstep(-0.052, -0.042, y) * (1.0 - smoothstep(-0.022, 0.0, y));
	if (y < -0.02) { y = -0.02 + (y + 0.02) / mix(o_face_l, 1.0, 1.0 - smoothstep(-0.19, -0.13, y)); }
	return vec2(x, y);
}

vec3 strand_dir(vec3 pos, vec3 n, float v) {
	vec3 dp1 = dFdx(pos);
	vec3 dp2 = dFdy(pos);
	vec3 t = cross(dp2, n) * dFdx(v) + cross(n, dp1) * dFdy(v);
	float l = length(t);
	return l > 1e-14 ? t / l : unit(cross(n, vec3(1.0, 0.0, 0.0)), vec3(0.0, 1.0, 0.0));
}

float kk(vec3 t, vec3 n, vec3 v, vec3 l, float shift, float ex) {
	vec3 ts = unit(t + n * shift, t);
	vec3 h = unit(l + v, n);
	float th = dot(ts, h);
	return pw(sqrt(max(1.0 - th * th, 0.0)), ex) * smoothstep(-0.1, 0.35, dot(n, l));
}

// Strands: `s` across them (about 2.5 mm a unit), `l` metres along them, fw the width of a pixel in s. Three sizes, each
// broken into short wisps at its own rhythm (straight lines running the whole length read as wood).
float wisps(float s, float l, float fw) {
	s += 2.2 * (n3(vec3(s * 0.06, l * 11.0, 2.3)) - 0.5);
	float a = mix(n3(vec3(s * 2.3, l * 30.0, 1.7)), 0.5, smoothstep(0.3, 0.8, fw * 2.3));
	float b = mix(n3(vec3(s * 0.85 + 7.0, l * 17.0, 5.1)), 0.5, smoothstep(0.35, 0.9, fw * 0.85));
	float c = n3(vec3(s * 0.27 + 3.0, l * 9.0, 9.4));
	return clamp(0.5 + (a - 0.5) * 0.85 + (b - 0.5) * 0.8 + (c - 0.5) * 0.5, 0.0, 1.0);
}

// (the line in front of, over and behind an ear, eased between its rows: where a cut side begins)
float earline(float az) {
	for (int k = 0; k < 26; k++) {
		if (az <= ear_a[k + 1]) { return mix(ear_y[k], ear_y[k + 1], smoothstep(0.0, 1.0, (az - ear_a[k]) / (ear_a[k + 1] - ear_a[k]))); }
	}
	return ear_y[26];
}

// Hair drawn back: how much of the skin is covered `d` above the hairline, q from DC. Every strand (they run to the tie) starts at
// its own height, in finer and finer ones, some a centimetre before the line: 0 bare skin .. 1 hair. The skin before the line
// and the hair behind it are both painted with it, so neither the eye nor the light finds an edge between them.
float roots(vec3 q, float d, out float strand) {
	strand = 0.5;
	if (d > 0.04) { return 1.0; }
	if (d < -0.02) { return 0.0; }
	vec3 nq = unit(q, vec3(0.0, 1.0, 0.0));
	vec3 pr = nq - tie_n * dot(nq, tie_n);
	float s = at2(dot(pr, cross(tie_n, tie_e)), dot(pr, tie_e)) / 6.2832 * 280.0;
	float fw = length(fwidth(pr)) / max(length(pr), 1e-3) * 44.6;
	float a = mix(n3(vec3(s * 1.5 + 40.0, d * 34.0 + 3.0, 4.0)), 0.5, smoothstep(0.3, 0.9, fw * 1.5));
	float b = mix(n3(vec3(s * 3.6 + 90.0, d * 60.0 + 5.0, 9.0)), 0.5, smoothstep(0.3, 0.9, fw * 3.6));
	float c = n3(vec3(s * 0.2 + 9.0, 1.0, 6.0));
	float g = n3(vec3(s * 0.55 + 9.0, d * 12.0, 2.0));
	strand = clamp(0.5 + (a - 0.5) * 0.9 + (b - 0.5) * 0.7, 0.0, 1.0);
	float st = -0.0005 + (0.5 - a) * 0.011 + (0.5 - b) * 0.01 + (0.5 - g) * 0.008 + (0.5 - c) * 0.011;
	return smoothstep(st - 0.007, st + 0.0095, d);
}

// The hairline's height at bearing az (K.curve over the style's `line`).
float hairline(float az) {
	int i = 0;
	for (int k = 0; k < hl_n - 2; k++) {
		if (az > hl_a[k + 1]) { i = k + 1; }
	}
	float x0 = hl_a[i];
	float x1 = hl_a[i + 1];
	float v0 = hl_y[i];
	float v1 = hl_y[i + 1];
	float h = x1 - x0;
	float m0 = i == 0 ? (v1 - v0) / h : (v1 - hl_y[max(i - 1, 0)]) / (x1 - hl_a[max(i - 1, 0)]);
	float m1 = i + 2 >= hl_n ? (v1 - v0) / h : (hl_y[min(i + 2, hl_n - 1)] - v0) / (hl_a[min(i + 2, hl_n - 1)] - x0);
	float t = clamp((az - x0) / h, 0.0, 1.0);
	float t2 = t * t;
	float t3 = t2 * t;
	return (2.0 * t3 - 3.0 * t2 + 1.0) * v0 + (t3 - 2.0 * t2 + t) * h * m0 + (-2.0 * t3 + 3.0 * t2) * v1 + (t3 - t2) * h * m1;
}

// (how far a place `dy` over the line at bearing az is from it straight across: before the ears and at the temples it runs steeply)
float off_line(float az, float dy) {
	float sl = (hairline(az + 0.03) - hairline(az - 0.03)) / (0.06 * 0.1);
	return dy / sqrt(1.0 + sl * sl);
}

float smile_y(float x) {
	float m = clamp(x / o_mouth_w, -1.3, 1.3);
	float ms = m * sign(o_smirk);
	return MOUTH_Y + o_smile * m * m + abs(o_smirk) * smoothstep(0.1, 1.15, ms) * abs(ms);
}
float bow(float x) { float ax = abs(x); return 0.0012 * exp(-pw((ax - 0.0048) / 0.0036, 2.0)) - 0.0005 * exp(-pw(x / 0.0018, 2.0)); }

// The eye: t -1 at the inner corner .. 1 at the outer.
float tilt(float t) { return o_lift * t + 0.0003; }
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) + o_lid_h * pw(k, o_lid_p) * (1.0 - 0.18 * t); }
float lid_low(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) - o_lid_lo * pw(k, 0.78) * (1.0 + 0.1 * t); }
float crease_y(float t) { float k = max(1.0 - t * t, 0.0); return lid_up(t) + o_crease + 0.0024 * pw(k, 0.7) + 0.0006 * t; }

vec4 eye(vec2 q, float side, out float wet, inout vec3 emit) {
	wet = 0.0;
	float W = o_eye_w;
	float t = clamp(q.x / W, -1.0, 1.0);
	float up = lid_up(t);
	float lo = lid_low(t);
	float din = max(max(q.y - up, lo - q.y), abs(q.x) - W);
	vec3 col = vec3(0.0);
	float cov = 0.0;
	if (din < 0.004) {
		// the white: warm, shaded toward the corners and under the upper lid; a rosy inner corner
		vec3 white = white_col * (1.0 - 0.22 * smoothstep(0.3, 1.0, abs(t)));
		white = mix(white, vec3(0.88, 0.66, 0.64), (1.0 - smoothstep(0.0, 0.0035, abs(q.x + W * 0.93) + abs(q.y - tilt(-1.0)) * 0.6)) * 0.55);
		vec2 ic = vec2(0.0001 + o_gaze.x * side, 0.0001 + o_gaze.y);
		vec2 iq = (q - ic) / vec2(o_iris, o_iris * 1.014);
		float r = length(iq);
		float ang = at2(iq.y, iq.x);
		// the iris: deeper under the lid, a lighter ring round the pupil fading out through fine streaks to a dark rim
		vec3 iris = mix(eyes_col * 1.1, eyes_ring_col * 1.4, smoothstep(-0.4, 1.0, iq.y) * 0.5);
		float streak = 0.5 + 0.5 * sin(ang * 33.0 + sin(ang * 5.0) * 2.0);
		float streak2 = n3(vec3(ang * 9.0, r * 6.0, 2.0));
		iris *= 0.8 + 0.26 * streak * smoothstep(0.32, 0.8, r) + 0.12 * streak2;
		float ring = (1.0 - smoothstep(0.34, 0.7, r)) * smoothstep(0.2, 0.32, r);
		iris = mix(iris, amber_col, ring * 0.62);
		// (light gathers low in the iris, across from the sky)
		iris = mix(iris, amber_col * 1.08, gs(vec2(iq.x, iq.y + 0.52), vec2(0.5, 0.26)) * 0.42);
		iris = mix(iris, eyes_ring_col * 0.6, smoothstep(0.8, 0.98, r));
		float pup = length(iq / vec2(o_pupil, 1.0));
		float thr = mix(0.52, 0.285, smoothstep(0.35, 1.0, o_pupil));
		iris = mix(iris, vec3(0.015, 0.01, 0.008), 1.0 - smoothstep(thr - 0.035, thr + 0.035, pup));
		float in_iris = inside(r - 1.0);
		col = mix(white, iris, in_iris);
		emit += iris * o_eye_glow * in_iris * (1.0 - smoothstep(-0.003, 0.0, q.y - up)) * inside(din);
		// the upper lid's soft, warm shadow over the eye
		col *= mix(vec3(1.0), vec3(0.72, 0.66, 0.65), smoothstep(-0.0038, 0.0, q.y - up));
		// catchlights: a round one up toward the light, a small soft one low
		vec2 g1 = ic + vec2(-0.0034 * side, min(0.0042, o_lid_h - 0.0052));
		vec2 g2 = ic + vec2(0.0036 * side, -0.0036);
		float glint = inside(length(q - g1) - 0.0021);
		glint = max(glint, inside(length(q - g2) - 0.0008) * 0.6);
		col = mix(col, vec3(1.0), glint * in_iris);
		cov = inside(din);
		wet = cov * (1.0 - 0.85 * smoothstep(-0.0045, 0.0, q.y - up));
	}
	// the upper lash line: fuller toward the outer corner, sweeping on a little past it (a liner's wing with o_liner)
	float lw = mix(0.0020, 0.0040, smoothstep(-0.6, 1.0, t)) * (0.82 + 0.4 * o_liner);
	float lash = band(q.y - up - lw * 0.42, lw * 0.58) * (1.0 - smoothstep(W * 0.98, W * 1.03, abs(q.x)));
	{
		vec2 a = vec2(W * 0.82, lid_up(0.82) + 0.0012);
		vec2 b = vec2(W + 0.0026 + 0.0018 * o_liner, tilt(1.0) + 0.0022 + 0.0036 * o_liner);
		float hk = clamp(dot(q - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		lash = max(lash, soft_in(seg_d(q, a, b) - mix(0.0013 + 0.0003 * o_liner, 0.0002, hk), 0.0002));
	}
	for (int k = 0; k < 7; k++) {
		float tk = -0.1 + 0.17 * float(k);
		vec2 a = vec2(tk * W, lid_up(tk) + 0.0014);
		vec2 dir = normalize(vec2(0.35 + 0.75 * max(tk, 0.0), 1.0));
		float len = (0.0020 + 0.0018 * smoothstep(-0.1, 0.95, tk)) * (0.85 + 0.35 * o_liner);
		vec2 b = a + dir * len;
		vec2 m = (a + b) * 0.5 + vec2(dir.y, -dir.x) * -0.0004;
		float hk = clamp(dot(q - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		float d = min(seg_d(q, a, m), seg_d(q, m, b));
		lash = max(lash, inside(d - mix(0.00055, 0.0001, hk)) * 0.95);
	}
	// the lower lash line: soft, on the outer two thirds
	float low_line = band(q.y - lo + 0.0004, 0.00045) * smoothstep(-0.5, 0.4, t) * (1.0 - smoothstep(W * 0.95, W * 1.02, abs(q.x))) * (0.42 + 0.35 * o_liner);
	for (int k = 0; k < 3; k++) {
		float tk = 0.5 + 0.18 * float(k);
		vec2 a = vec2(tk * W, lid_low(tk) - 0.0004);
		low_line = max(low_line, inside(seg_d(q, a, a + vec2(0.0008, -0.0012)) - 0.00028) * 0.5);
	}
	col = mix(col, lashes_col, lash);
	cov = max(cov, lash);
	wet *= 1.0 - lash;
	col = mix(col, lashes_col * 1.5 + 0.06, low_line * (1.0 - cov));
	cov = max(cov, low_line);
	return vec4(col, cov);
}

// Freckles over her nose and the tops of her cheeks: sparse, soft, each its own size.
float freckles(vec2 p) {
	const float S = 0.0044;
	vec2 cell = floor(p / S);
	float best = 0.0;
	float fw = max(fwidth(p.x) + fwidth(p.y), 1e-5);
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 c = cell + vec2(float(i), float(j));
			vec2 cen = (c + 0.5 + (vec2(h3(vec3(c, 1.1)), h3(vec3(c, 2.3))) - 0.5) * 0.85) * S;
			float ax = abs(cen.x);
			float m = exp(-pow(abs((cen.y + 0.016 - 0.12 * (ax - 0.03)) / 0.012), 2.0)) * (1.0 - smoothstep(0.066, 0.082, ax));
			m *= 1.0 - 0.95 * smoothstep(o_eye.y - 0.011, o_eye.y - 0.006, cen.y);
			if (h3(vec3(c, 3.7)) > 0.6 * m * o_freckles) { continue; }
			float r = mix(0.00045, 0.00095, h3(vec3(c, 5.9)));
			best = max(best, (1.0 - smoothstep(r - fw * 0.8 - 0.0002, r + fw * 0.8 + 0.0002, length(p - cen))) * mix(0.5, 1.0, h3(vec3(c, 7.7))));
		}
	}
	return best;
}

vec3 face(vec3 base, vec3 p, inout float rough, inout float spec, inout vec3 emit) {
	vec2 f = warp(p.xy - DC.xy);
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec3 c = base;
	// soft contour: the sides of the face, the temples, under the cheekbones, along the jaw
	c *= 1.0 - o_contour * 0.05 * smoothstep(0.064, 0.1, ax) * smoothstep(0.02, -0.08, f.y) * smoothstep(0.02, 0.06, p.z - DC.z);
	c *= 1.0 - o_contour * 0.045 * smoothstep(0.075, 0.1, ax) * smoothstep(0.02, 0.06, f.y);
	c *= 1.0 - o_contour * 0.04 * gs(vec2(ax - 0.07, f.y + 0.03), vec2(0.02, 0.014));
	c *= 1.0 - o_contour * 0.05 * smoothstep(-0.078, -0.1, f.y) * smoothstep(0.02, 0.05, ax);
	// light: the forehead, the bridge of the nose and its tip, high on the cheekbones, the chin
	vec3 lit = vec3(0.034, 0.025, 0.019) * (0.45 + 0.55 * dot(base, vec3(0.333)));
	c = mix(c, c * 1.07 + lit, gs(vec2(f.x, f.y - 0.058), vec2(0.03, 0.022)) * 0.4);
	c = mix(c, c * 1.08 + lit, gs(vec2(f.x, f.y + 0.006), vec2(0.0034, 0.022)) * 0.45);
	c = mix(c, c * 1.07 + lit, gs(vec2(f.x, f.y - NOSE_Y), vec2(0.0035, 0.003)) * 0.45);
	c = mix(c, c * 1.08 + lit, gs(vec2(ax - 0.062, f.y + 0.002), vec2(0.014, 0.0055)) * 0.4);
	c = mix(c, c * 1.05 + lit * 0.8, gs(vec2(f.x, f.y - CHIN_Y + 0.003), vec2(0.012, 0.008)) * 0.35);
	// a flush on the cheeks, a touch over the nose
	float bl = gs(vec2(ax - 0.057, f.y + 0.012), vec2(0.02, 0.0125));
	// (on a skin deeper than her own, from the Wardrobe, the flush and the lips go deeper with it)
	float deep = 1.0 - smoothstep(0.14, 0.48, dot(base, vec3(0.333)));
	vec3 flush = mix(blush_col, base * vec3(1.35, 0.9, 0.88), deep);
	c = mix(c, flush, bl * o_blush_k);
	c = mix(c, flush, gs(vec2(f.x, f.y - NOSE_Y - 0.003), vec2(0.012, 0.007)) * o_blush_k * 0.7);
	// a faint sheen where the light sits on skin
	float sheen = clamp(gs(vec2(ax - 0.062, f.y + 0.002), vec2(0.014, 0.006)) + gs(vec2(f.x, f.y + 0.01), vec2(0.004, 0.02))
			+ gs(vec2(f.x, f.y - NOSE_Y), vec2(0.0045, 0.0035)), 0.0, 1.0);
	rough = mix(rough, 0.38, sheen * 0.7);
	// the nose: the sides of the bridge softly shaded, a shade under the tip, the nostrils barely there
	c *= 1.0 - 0.065 * gs(vec2(ax - 0.0078, f.y + 0.004), vec2(0.0035, 0.02)) * smoothstep(NOSE_Y - 0.002, NOSE_Y + 0.01, f.y);
	c *= 1.0 - 0.1 * gs(vec2(f.x, f.y - NOSE_Y + 0.0092), vec2(0.0075, 0.0022));
	c = mix(c, c * vec3(0.62, 0.48, 0.46), soft_in(length((vec2(ax, f.y) - vec2(0.0058, NOSE_Y - 0.0064)) / vec2(0.0022, 0.0010)) - 1.0, 0.25) * 0.36);
	c *= 1.0 - 0.07 * gs(vec2(ax - 0.0118, f.y - NOSE_Y + 0.0026), vec2(0.0018, 0.0036));
	// freckles, a beauty mark
	if (o_freckles > 0.0) { c = mix(c, freckle_col, freckles(f) * 0.5); }
	if (o_mole.z > 0.0) { c = mix(c, freckle_col * 0.45, soft_in(length(f - o_mole.xy) - o_mole.z, 0.0002) * 0.85); }
	// the eyes' surroundings: a wash on the lids, deepest at the outer corner; light under the brow; a soft shade below
	float front = smoothstep(0.064, 0.082, p.z - DC.z);
	vec2 q = vec2(ax - o_eye.x, f.y - o_eye.y);
	float lt = clamp(q.x / o_eye_w, -1.0, 1.0);
	float cy = crease_y(lt);
	float on_lid = smoothstep(0.0, 0.0006, q.y - lid_up(lt)) * (1.0 - smoothstep(cy - 0.0004, cy + 0.0022, q.y)) * (1.0 - smoothstep(1.02, 1.28, abs(q.x / o_eye_w - 0.05)));
	c = mix(c, lids_col, on_lid * mix(0.5, 1.0, smoothstep(-0.6, 1.0, lt)) * o_shadow * front);
	float crease = band(q.y - cy, 0.0006) * (1.0 - smoothstep(0.55, 1.05, abs(lt - 0.05))) * (1.0 - smoothstep(0.95, 1.05, abs(q.x / o_eye_w)));
	c = mix(c, mix(c * vec3(0.72, 0.62, 0.6), lids_col * 0.68, min(o_shadow * 1.2, 1.0)), crease * o_crease_k);
	c = mix(c, lids_col * 0.82, gs(vec2(q.x - o_eye_w * 0.95, q.y - 0.003), vec2(0.008, 0.0055)) * o_shadow * 0.6 * front);
	c = mix(c, c * 1.07 + lit * 0.8, gs(vec2(q.x - 0.004, q.y - 0.0185), vec2(0.016, 0.0045)) * 0.45);
	c *= 1.0 - (0.06 + 0.07 * o_age) * gs(vec2(q.x + 0.002, q.y - lid_low(lt) + 0.005), vec2(0.016, 0.003));
	if (o_age > 0.0) {
		// years: the smile lines, a line under the eye, crow's feet, two faint lines across the forehead
		vec2 a = vec2(0.0165, NOSE_Y + 0.001);
		vec2 b = vec2(o_mouth_w + 0.0075, MOUTH_Y + 0.003);
		float tt = clamp(dot(vec2(ax, f.y) - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		float fd = length(vec2(ax, f.y) - mix(a, b, tt) - vec2(0.0025, 0.001) * sin(tt * 3.1416));
		c *= 1.0 - o_age * 0.2 * exp(-pow(fd / 0.0013, 2.0)) * smoothstep(0.0, 0.2, tt) * (1.0 - smoothstep(0.8, 1.0, tt) * 0.7);
		c *= 1.0 - o_age * 0.13 * band(q.y - lid_low(lt) + 0.0042 - 0.001 * lt, 0.0004) * smoothstep(1.0, 0.4, abs(lt + 0.2));
		for (int k = -1; k <= 1; k++) {
			vec2 ca = vec2(o_eye_w + 0.0055, 0.0012 + 0.0022 * float(k));
			c *= 1.0 - o_age * 0.16 * soft_in(seg_d(q, ca, ca + vec2(0.0075, 0.0022 * float(k) - 0.0006)) - 0.00012, 0.0004);
		}
		for (int k = 0; k < 2; k++) {
			float fy = 0.058 + 0.012 * float(k) + 0.0012 * cos(f.x * 90.0 + float(k));
			c *= 1.0 - o_age * 0.09 * exp(-pow(abs((f.y - fy) / 0.0008), 2.0)) * smoothstep(0.034, 0.018, ax);
		}
	}
	// brows: a soft feathered start, an arch a little past the middle, thinning to a fine tail; drawn as fine hairs
	vec2 bq = vec2(ax - o_eye.x - 0.0012, f.y - o_eye.y - 0.0245 - o_brow_y - o_brow_cock * side);
	float bt = bq.x / o_brow_len;
	bq.y += o_brow_slant * smoothstep(0.35, -1.0, bt);
	float arch = o_brow_arch * exp(-pw((bt - 0.3) / 0.8, 2.0)) - 0.0024 * smoothstep(0.55, 1.1, bt);
	float by = bq.y - arch;
	float bw = mix(o_brow_w, 0.0010, smoothstep(-0.3, 1.05, bt)) * (0.72 + 0.28 * smoothstep(-1.08, -0.6, bt));
	float ang = mix(1.25, -0.15, smoothstep(-0.95, -0.25, bt));
	vec2 hd2 = vec2(cos(ang), sin(ang));
	float across = dot(vec2(bq.x, by), vec2(-hd2.y, hd2.x));
	float alongb = dot(vec2(bq.x, by), hd2);
	float hs = across * 5600.0 + 2.2 * n3(vec3(alongb * 900.0, across * 300.0, 4.0));
	float hairs = smoothstep(0.15, 0.85, 0.5 + 0.5 * sin(hs)) * (0.55 + 0.45 * n3(vec3(alongb * 1500.0, floor(hs / 6.2832), 7.0)));
	float far_b = smoothstep(0.35, 1.2, fwidth(hs));
	hairs = mix(hairs, 0.5, far_b);
	float edge = abs(by) / bw + 0.32 * (hairs - 0.5) * (1.0 - far_b);
	float brow = (1.0 - smoothstep(0.62, 1.08, edge)) * smoothstep(-1.1, -0.72, bt + 0.15 * (hairs - 0.5)) * (1.0 - smoothstep(0.7, 0.98, bt));
	brow *= 0.7 + 0.3 * hairs;
	brow *= mix(0.68, 0.97, smoothstep(-0.95, -0.35, bt)) * mix(1.0, 0.8, smoothstep(0.55, 1.0, bt));
	c = mix(c, mix(brows_col * 1.3, brows_col * 0.85, hairs), clamp(brow, 0.0, 1.0) * o_brow_k * front);
	float wet;
	vec4 e = eye(q, side, wet, emit);
	c = mix(c, e.rgb, e.a * front);
	rough = mix(rough, 0.16, wet);
	spec = mix(spec, 0.5, wet);
	// the lips: a defined bow over a fuller lower lip, the upper a shade deeper; between them, parted, her teeth
	float mx = f.x / o_mouth_w;
	float my = smile_y(f.x);
	float k = max(1.0 - mx * mx, 0.0);
	float gmx = mx / 0.94;
	float gap = o_open * pw(max(1.0 - gmx * gmx, 0.0), 0.75);
	float yl = my - gap;
	float top = my + 0.0008 + (0.0041 * pw(k, 0.42) + bow(f.x)) * o_lip_up;
	float bot = yl - 0.0084 * pw(k, 0.55) * o_lip_lo;
	float upper = soft_in(f.y - top, 0.00025) * step(my, f.y) * smoothstep(1.06, 0.9, abs(mx));
	float lower = soft_in(bot - f.y, 0.0003) * step(f.y, yl) * smoothstep(1.0, 0.82, abs(mx));
	c = mix(c, c * 1.06 + lit, band(f.y - top - 0.0005, 0.00045) * smoothstep(0.85, 0.2, abs(mx)) * 0.45);
	vec3 lu = mix(lips_col * 0.88, lips_dark_col, smoothstep(my + 0.0018, my, f.y) * 0.45);
	vec3 ll = mix(lips_col * 1.03, lips_dark_col, smoothstep(yl - 0.0018, yl, f.y) * 0.4);
	ll = mix(ll, lips_col * 0.82, smoothstep(bot + 0.0016, bot, f.y) * 0.4);
	float lip_deep = mix(1.0, 0.55, 1.0 - smoothstep(0.14, 0.48, dot(base, vec3(0.333))));
	lu *= lip_deep; ll *= lip_deep;
	c = mix(c, lu, upper * o_lip_k);
	c = mix(c, ll, lower * o_lip_k);
	c = mix(c, vec3(1.0, 0.92, 0.9), gs(vec2(f.x + 0.003, f.y - yl + 0.0036 * o_lip_lo), vec2(0.0055, 0.0013)) * (0.1 + 0.35 * o_gloss) * lower);
	float line_k = band(f.y - my, 0.00038 + 0.0002 * smoothstep(0.6, 1.0, abs(mx))) * step(abs(mx), 1.04);
	vec3 seam = mix(c * vec3(0.5, 0.36, 0.36), lips_dark_col * 0.85, o_lip_k);
	if (o_open > 0.0) {
		float in_m = inside(max(f.y - my, yl - f.y)) * step(abs(gmx), 1.0) * smoothstep(0.0, 0.0006, gap);
		float tx = abs(f.x) / 0.0052;
		vec3 teeth = tooth_col * (1.0 - 0.1 * band(fract(tx) - 0.5, 0.03)) * (1.0 - 0.45 * smoothstep(0.45, 1.0, abs(gmx)));
		teeth *= mix(0.62, 1.0, smoothstep(my, my - 0.0012, f.y));
		teeth = mix(teeth, vec3(0.32, 0.1, 0.1), smoothstep(my - 0.0042, my - 0.0052, f.y));
		c = mix(c, teeth, in_m);
		line_k *= 0.75;
	}
	c = mix(c, seam, line_k * 0.85);
	vec2 cq = vec2(ax - o_mouth_w, f.y - smile_y(o_mouth_w * side));
	c = mix(c, seam, inside(length(cq / vec2(1.0, 1.5)) - 0.0010) * 0.5);
	c *= 1.0 - (0.06 + 0.05 * step(0.0, side * o_smirk) * step(1e-6, abs(o_smirk))) * gs(cq - vec2(0.0028, 0.0012), vec2(0.0022, 0.003));
	c *= 1.0 - 0.06 * gs(vec2(f.x, f.y - yl + 0.0044 + 0.0084 * o_lip_lo), vec2(0.011, 0.0022));
	float lipm = max(upper * 0.7, lower);
	rough = mix(rough, mix(0.46, 0.24, o_gloss), lipm);
	spec = mix(spec, mix(0.42, 0.6, o_gloss), lipm);
	return c;
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.5;
	float spec = 0.38;
	vec3 back = vec3(0.0);
	vec3 emit = vec3(0.0);
	float rim = 0.2;
	vec3 nv = unit(NORMAL, vec3(0.0, 0.0, 1.0));
	NORMAL = nv;
	vec3 q = rp - DC;
	float ndv = clamp(dot(nv, unit(VIEW, vec3(0.0, 0.0, 1.0))), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.0);
	if (part < 0.5) {
		float nk = 1.0 - smoothstep(1.935, 1.95, rp.y);
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		back = o_back;
		if (vcol.a > 0.4 && vcol.a < 0.6) {
			// (the neck takes no shadows: only a soft, light, neutral shade just under the jaw; see season_spring_head.gd)
			float my = PIVOT.y + (rp.y - PIVOT.y) * GROW;
			c *= mix(vec3(1.0), vec3(0.93, 0.9, 0.89), smoothstep(1.962, 1.992, my) * (0.45 + 0.55 * smoothstep(-0.03, 0.03, q.z)));
		}
		if (vcol.a > 0.95 && q.y > -0.175 && q.z > 0.02 && abs(q.x) < 0.135) {
			c = face(c, rp, rough, spec, emit);
		}
		if (vcol.a > 0.85 && vcol.a < 0.95) {
			// an ear: warmer and deeper in its bowl
			vec2 eq = (q.yz - EAR.yz) / vec2(0.02, 0.0125);
			c = mix(c, c * vec3(0.8, 0.66, 0.64), (1.0 - smoothstep(0.2, 1.0, length(eq))) * 0.55);
			c = mix(c, blush_col, 0.06);
		}
		if (q.y < -0.1 && vcol.a > 0.95) {
			c *= 1.0 - 0.08 * smoothstep(-0.215, -0.165, q.y) * smoothstep(-0.115, -0.15, q.y) * smoothstep(-0.02, 0.04, q.z) * (1.0 - nk) * smoothstep(1.95, 1.97, rp.y);
		}
		if (q.y > -0.14 && vcol.a > 0.95) {
			float az = at2(q.x, q.z);
			float line = hairline(az);
			float wisp = n3(vec3(az * 210.0, q.y * 70.0, 3.0));
			float hl = smoothstep(line - 0.008, line + 0.003, q.y + 0.011 * (wisp - 0.62));
			float strand = 0.5;
			if (flow == 2) {
				hl = q.y > line - 0.05 ? roots(q, off_line(az, q.y - line), strand) : 0.0;
			} else {
				c = mix(c, mix(c, mix(hair_dark_col, hair_col, 0.6), 0.8), hl * hl * 0.85);
				c *= 1.0 - 0.07 * smoothstep(line - 0.026, line - 0.002, q.y) * (1.0 - hl);
			}
			if (abs(shave) > 0.5 && az * shave > 0.0) {
				// cut close: short dark stubble over the scalp, thinning out at its edge, one fine razored line through it
				float el = earline(az);
				float sm = smoothstep(el - 0.006, el + 0.007, q.y + 0.003 * (n3(rp * 700.0) - 0.5)) * (flow == 2 ? 1.0 : 1.0 - hl);
				float dots = mix(n3(vec3(rp.x, rp.y * 0.6, rp.z) * 1500.0), 0.5, smoothstep(0.3, 1.0, fwidth(rp.y) * 1500.0));
				float a1 = az * shave;
				float raz = band(q.y - 0.043 + 0.016 * (a1 - 1.6), 0.0011) * smoothstep(1.02, 1.08, a1) * smoothstep(2.25, 2.15, a1);
				c = mix(c, mix(hair_dark_col * 0.75, skin_col * 0.55, 0.3), sm * (0.66 + 0.32 * dots) * (1.0 - 0.8 * raz));
				rough = mix(rough, 0.75, sm);
			}
			if (flow == 2) { c = mix(c, mix(hair_dark_col, hair_col, 0.62) * (0.84 + 0.3 * strand), hl * 0.92); }
		}
		c = mix(c, c * vec3(1.06, 1.0, 0.94) + 0.02 * skin_col, fres * 0.35 * (1.0 - nk));
		rough = mix(rough, 0.55, nk);
		spec = mix(spec, 0.4, nk);
		rim = 0.15 * (1.0 - nk);
	} else if (part > 2.5) {
		// a fang: ivory, warmer at its root
		c = tooth_col * vec3(1.0, 0.99, 0.97);
		rough = 0.25;
		spec = 0.55;
		back = vec3(0.3);
	} else {
		vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
		vec3 lv = unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
		vec3 down = (VIEW_MATRIX * (MODEL_MATRIX * vec4(0.0, -1.0, 0.0, 0.0))).xyz;
		vec3 t2 = unit(down - nv * dot(down, nv), vec3(0.0, 1.0, 0.0));
		bool fall = part > 1.5;
		vec3 hc;
		float fine;
		float cover = 1.0;         // (hair drawn back: how much hides the skin at its roots)
		vec3 bare = skin_col;
		vec3 tf = t2;
		float shade = UV2.x;
		float end_k = 0.0;
		if (!fall && vcol.a < 0.15) {
			// the hair's one surface: from the parting the strands flow away either side (great circles round the parting's own
			// axis), or straight down from the crown, or back to the tie; where it hangs they follow its columns (UV.x), waves
			// and all
			vec3 nq = unit(q, vec3(0.0, 1.0, 0.0));
			float wb;
			float s1;
			float w1;
			vec3 t1;
			if (flow == 2) {
				vec3 pr = nq - tie_n * dot(nq, tie_n);
				vec3 e2 = cross(tie_n, tie_e);
				s1 = at2(dot(pr, e2), dot(pr, tie_e)) / 6.2832 * 280.0;
				// (not fwidth(s1): the angle jumps a whole turn up the middle of her forehead, and drew a dotted line there)
				w1 = length(fwidth(pr)) / max(length(pr), 1e-3) * 44.6;
				t1 = strand_dir(VERTEX, nv, dot(nq, tie_n));
				wb = 0.0;
			} else {
				s1 = at2(dot(nq, cross(part_n, part_a)), dot(nq, part_a)) / 6.2832 * 300.0;
				w1 = fwidth(s1);
				t1 = strand_dir(VERTEX, nv, asin(clamp(dot(nq, part_n), -1.0, 1.0)));
				wb = max(smoothstep(-0.15, -0.55, nq.z) * smoothstep(0.2, -0.2, dot(nq, part_b) - 0.85), vcol.g);
				// (behind the parting's end it falls straight down, both sides alike: the light broke there in a hard wedge)
				float past = dot(cross(part_b, nq), part_n);
				wb = max(wb, smoothstep(0.0, 0.22, past) * (1.0 - smoothstep(0.15, 0.7, abs(dot(nq, part_n)))) * smoothstep(0.15, -0.1, nq.z));
				if (flow == 1) { wb = 1.0; }
			}
			// (how far along its strands: round from the parting, out from the tie, or down the column)
			float l1 = flow == 2 ? acos(clamp(dot(nq, tie_n), -1.0, 1.0)) * 0.13 : asin(clamp(dot(nq, part_n), -1.0, 1.0)) * 0.13;
			float s2 = UV.x * 300.0;
			fine = mix(wisps(s1, l1, w1), wisps(s2 + 50.0, UV.y * 0.36, fwidth(s2)), wb);
			// (broad soft sections among the fine strands)
			float sc = mix(s1 / 300.0 * 34.0, UV.x * 40.0, wb);
			float sec = n3(vec3(sc, 3.0, UV.y * 1.5));
			hc = mix(hair_dark_col, hair_col, 0.74 + 0.3 * (sec - 0.5)) * (0.8 + 0.36 * fine);
			hc *= mix(0.62, 1.12, shade);
			if (curly > 0.5) {
				// (what shows between the curls is more of them, deeper in: ringlets side by side, each a slanting band winding down)
				float rc = UV.x * 34.0 + 0.25 * sin(UV.y * 31.0);
				float ru = fract(rc) * 2.0 - 1.0;
				float rb = 0.5 + 0.5 * sin(UV.y * 0.36 * 6.2832 / 0.024 + ru * 1.5 + 6.2832 * h3(vec3(floor(rc), 3.0, 8.0)));
				float ring = sqrt(max(1.0 - ru * ru, 0.0)) * smoothstep(0.1, 0.8, rb);
				hc = mix(mix(hair_dark_col, hair_col, 0.25) * 0.66, hair_col * 0.62, ring) * (0.8 + 0.3 * fine);
				shade = 0.25 + 0.25 * ring;
			}
			float hl0 = hairline(at2(q.x, q.z));
			if (flow == 2) {
				float strand;
				float az = at2(q.x, q.z);
				float up = q.y > hl0 + 0.1 ? 0.1 : off_line(az, q.y - hl0);
				cover = roots(q, up, strand);
				// (the roots lie in each other's shade)
				float in_ = smoothstep(0.0, 0.028, up);
				hc = mix(mix(hair_dark_col, hair_col, 0.62) * (0.84 + 0.3 * strand), hc, in_);
				shade *= 0.35 + 0.65 * in_;
				if (abs(shave) > 0.5 && az * shave > 0.0) {
					// (over the cut side: its stubble, not bare skin)
					bare = mix(bare, mix(hair_dark_col * 0.75, skin_col * 0.55, 0.3), smoothstep(-0.006, 0.007, q.y - earline(az)) * 0.82);
				}
			} else {
				hc = mix(hc, mix(hair_col, skin_col * 0.6, 0.3), (1.0 - smoothstep(0.0, 0.012, q.y - hl0)) * 0.6 * (1.0 - vcol.r));
			}
			float pd = abs(dot(nq, part_n));
			float on_part = smoothstep(-0.02, 0.04, dot(cross(part_a, nq), part_n)) * smoothstep(-0.02, 0.04, dot(cross(nq, part_b), part_n)) * part_k;
			hc = mix(hc, hair_dark_col, (1.0 - smoothstep(0.004, 0.03, pd)) * on_part * 0.5);
			hc = mix(hc, skin_col * vec3(0.8, 0.66, 0.6), (1.0 - smoothstep(0.0012, 0.004, pd)) * on_part * 0.45);
			tf = unit(mix(t1 * sign(dot(t1, t2) + 1e-4), t2, wb), t2);
			end_k = vcol.g * smoothstep(0.45, 0.95, UV.y);
			// (the inside of the hanging hair, seen past her neck, is in its own shade)
			if (!FRONT_FACING) {
				if (vcol.r > 0.4) { hc *= 0.5; shade *= 0.3; } else { nv = -nv; NORMAL = nv; }
			}
		} else if (!fall && vcol.a > 0.7) {
			// the ponytail's tie: soft gathered cloth
			fine = 0.5;
			hc = tie_col * (0.8 + 0.25 * nv.y);
			tf = unit(cross(nv, t2), vec3(1.0, 0.0, 0.0));
			shade = 0.12;
		} else if (!fall && vcol.a > 0.52) {
			// a corkscrew curl: its strands run round it with the ribbon; deep in the mass it is in the others' shade
			float s = UV.x * 9.0 + vcol.r * 90.0;
			fine = wisps(s, UV.y * 0.5, fwidth(s));
			shade = UV2.x * (FRONT_FACING ? 1.0 : 0.35);
			tf = strand_dir(VERTEX, nv, UV.x);
			hc = mix(hair_dark_col * 0.72, hair_col, smoothstep(0.0, 0.85, shade)) * (0.64 + 0.58 * fine) * (0.86 + 0.28 * vcol.r);
			hc *= 1.0 - 0.28 * smoothstep(0.3, 0.5, abs(UV.x - 0.5));
			end_k = UV2.y * shade;
		} else if (!fall && vcol.a > 0.4) {
			// a soft pointed lock
			float s = UV.x * 13.0 + vcol.r * 70.0;
			fine = wisps(s, UV.y * UV2.y, fwidth(s));
			shade = UV2.x * (FRONT_FACING ? 1.0 : 0.5);
			tf = strand_dir(VERTEX, nv, UV.x);
			hc = mix(hair_dark_col * 0.8, hair_col, 0.25 + 0.7 * shade) * (0.8 + 0.36 * fine) * (0.93 + 0.14 * vcol.r);
			end_k = smoothstep(0.35, 1.0, UV.y);
			if (vcol.b > 0.5) {
				vec3 rad = (VIEW_MATRIX * (MODEL_MATRIX * vec4(q, 0.0))).xyz;
				nv = unit(rad, nv);
				tf = unit(tf - nv * dot(tf, nv), t2);
				fine = 0.5;
				shade = 0.15;
				hc = mix(hair_dark_col, hair_col, 0.5 + 0.45 * vcol.r) * (0.75 + 0.25 * UV2.x);
				end_k = 0.0;
				cover = 0.88;
			}
		} else {
			// a loose lock, the bun (UV.x round it, UV.y along it), or the long sheet (UV.x across in metres)
			float s = fall ? UV.x * 230.0 : UV.x * (vcol.b > 0.5 ? 60.0 : 34.0) + (vcol.b > 0.5 ? UV.y * 26.0 : 0.0);
			float along = UV.y;
			float expo = fall ? mix(0.7, 1.0, UV2.x) * (FRONT_FACING ? 1.0 : 0.86) : 0.9;
			fine = fall ? wisps(UV.x * 400.0, along * 0.75, fwidth(UV.x) * 400.0) : wisps(s, along * 0.1, fwidth(s));
			if (fall) {
				// (soft sections down the fall, each a little darker at its sides)
				float sec = n3(vec3(UV.x * 34.0 + 0.7 * sin(along * 5.0 + UV.x * 9.0), along * 1.6, 6.0));
				expo *= mix(0.62, 1.12, smoothstep(0.28, 0.62, sec));
			}
			hc = mix(hair_dark_col, hair_col, 0.5 + 0.45 * expo) * (0.86 + 0.22 * fine) * mix(0.74, 1.04, expo);
			if (fall) {
				float kt = smoothstep(2.0, 2.15, rp.y);
				vec3 rad = (VIEW_MATRIX * (MODEL_MATRIX * vec4(rp - (PIVOT + (DC - PIVOT) * GROW), 0.0))).xyz;
				if (FRONT_FACING) { nv = unit(mix(nv, unit(rad, nv), kt), nv); }
				t2 = unit(down - nv * dot(down, nv), t2);
				tf = t2;
				float sec = n3(vec3(UV.x * 34.0, 3.0, along * 3.0));
				hc = mix(hc, mix(hair_dark_col, hair_col, 0.74 + 0.3 * (sec - 0.5)) * (0.8 + 0.36 * fine) * 0.98, kt);
				expo = mix(expo, 0.75, kt);
			}
			shade = expo;
			end_k = fall ? smoothstep(0.5, 1.0, along) : 0.0;
		}
		hc = mix(hc, hair_tip_col * (0.86 + 0.24 * fine) * mix(0.66, 1.1, shade), end_k * tips);
		float fire = 0.0;
		if (burn.x != burn.y && vcol.a < 0.7) {
			// burning ends: the dark hair warms to a dull red, then glows orange and at the very ends yellow, each wisp at its own height
			fire = clamp((burn.x - q.y + (fine - 0.5) * 0.05 + 0.022 * (n3(vec3(q.x * 40.0, q.y * 9.0, q.z * 40.0)) - 0.5)) / (burn.x - burn.y), 0.0, 1.0);
			float flick = 0.88 + 0.12 * n3(vec3(q.x * 30.0, q.y * 22.0 - TIME * 1.4, q.z * 30.0));
			vec3 glow = mix(burn_a_col * vec3(0.5, 0.16, 0.16), burn_a_col, smoothstep(0.22, 0.6, fire));
			glow = mix(glow, burn_b_col, smoothstep(0.62, 1.0, fire));
			hc = mix(hc, glow * (0.72 + 0.4 * fine), smoothstep(0.05, 0.45, fire));
			emit = glow * (0.55 + 0.55 * fine) * smoothstep(0.16, 0.85, fire) * flick * 1.12 * (FRONT_FACING ? 1.0 : 0.6);
			fire = smoothstep(0.1, 0.5, fire);
		}
		// the sheen: a soft band across the strands (Kajiya-Kay along them), broken by them, never a hot spot
		float shine = (kk(tf, nv, vv, lv, -0.05, 60.0) * 0.75 + kk(tf, nv, vv, lv, 0.08, 16.0) * 0.25) * (0.7 + 0.6 * fine) * mix(0.35, 1.0, shade);
		float deep = 1.0;
		if (flow == 1 && curly < 0.5 && !fall && vcol.a < 0.15) {
			// (the partings between a bob's locks and the turned-under edge of it catch no light)
			deep = smoothstep(0.3, 0.6, shade);
			shine *= deep;
		}
		if (ring_k > 0.0 && !fall && vcol.a < 0.15) {
			vec3 nr = unit(q, vec3(0.0, 1.0, 0.0));
			float rj = h3(vec3(floor(UV.x * 62.0), 4.0, 2.0)) * 0.5 + fine * 0.5 - 0.5;
			float lit_k = smoothstep(-0.2, 0.7, dot(nv, lv));
			shine += ring_k * exp(-pow(abs((nr.y - 0.66 - rj * 0.16) / 0.085), 2.0)) * (0.35 + 0.65 * fine) * lit_k;
		}
		hc += hair_light_col * shine * sheen_k * mix(1.0, 0.75, curly) * (1.0 - fire);
		// (each strand turned a little its own way: the light breaks up along them, never one smooth shell's hot spot)
		NORMAL = unit(nv + cross(nv, tf) * (fine - 0.5) * 0.5 * cover, nv);
		c = min(hc, max(max(hair_light_col, hair_col) * 1.02, hc * fire));
		c = mix(bare, c, cover);
		rough = mix(0.5, 0.6, cover);
		spec = mix(0.38, 0.12, cover);
		back = mix(o_back, hair_col * 0.3, cover);
		rim = mix(0.15, flow == 2 ? 0.2 : 0.28 * deep, cover);
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
