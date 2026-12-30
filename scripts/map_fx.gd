# Placeable effects (Ted, Nov 29: "fireflies that spawn around a firefly bush, or the particles that suck into
# an ender chest... sparkly areas where there is magic afoot, or shooting stars in the sky, or other fun
# animated, but not interactable things... fireworks, fireflies, sparkles, magical shit flying in the air, music
# notes... some that center around fire and demonic stuff, and some that are more 'holy' in nature").
#
# A map piece of type "effect":
#   "kind"    one of KINDS ("fireflies", "fireworks"...)
#   "scale"   how big the whole effect is, times normal (0.25 to 8)
#   "amount"  how many sparks, times normal (0.25 to 3)
#   "color", "color2", "color3"   optional: its own colours replaced by one, two or three of yours
#   pos, rot  where it starts and which way it points (the exhaust blows along its -z)
#   "night_only"  fireworks (mode 4) only: true = they go off only at night (the game's time of day: Lamp.darkness,
#             which graphics.gd sets from the map's time and its day cycle), left out = non-stop as before
#             (Dec 10, the map builder's note S7). See NightOnly below.
#   "flat"    the now-and-then ones (mode 10) only: true = they come out of one upright face, `radius` to both sides along its x, and are
#             seen from its +z side: for the side of a hedge. Left out = anywhere in the round about it, which in the open is in the
#             middle of the air (Dec 26: a pair of eyes hung in the gap between two hedges of Restless Acre).
# Looks only: nothing to bump into, nothing to possess, the same on every screen. Its marker (a little star
# and its name) shows only in Creative, like a light's bulb.
#
# What it costs: one draw call and a few dozen two-triangle sprites each, moved entirely by the shader from
# the clock (no particle system: those draw from the game's shared random numbers and shift seeded test
# layouts, and no script runs per frame). Low graphics draws half as many sprites. A map takes up to
# MAX_PER_MAP of them (map_data.gd).
#
# Every sprite's picture is drawn by the shader from maths, not from a texture, so it is as sharp as the
# screen at any size (Ted's second look, Nov 29: "resolution of the particles could be improved", feathers
# that "look like pointy ellipses", smoke with "squarish shapes" in it: the puffs' noise reached the edge of
# their squares).
extends RefCounted


const Peepers = preload("res://scripts/peepers.gd")   # (the pictures of eyes, wings and halos)
const Lamp = preload("res://scripts/lamp.gd")   # (only its `darkness`: lamp.gd preloads nothing)

const MAX_PER_MAP := 150
const NIGHT := 0.5        # Lamp.darkness from which "only at night" fireworks go off (day 0, dusk about 0.25, night 1)
const MIN_SIZE := 0.25
const MAX_SIZE := 8.0
const MIN_AMOUNT := 0.25
const MAX_AMOUNT := 3.0

# mode: 0 drifting about in a space, 1 rising, 2 falling, 3 drawn in to a point, 4 fireworks, 5 shooting stars,
#       6 blown out one way (exhaust), 7 embers (thrown up, blown about, some falling back), 8 a fire
#       (tongues of flame standing on the ground, sparks off the top), 9 a fountain of sparks,
#       10 now and then: each stays in one spot for `out_for` seconds, then is gone till its next turn, somewhere else
# shape: 0 glowing dot, 1 twinkle, 2 music notes, 3 feather, 4 puff of smoke, 5 heart, 6 bubble, 7 streak,
#        8 leaf, 9 petal, 10 ghost, 11 tongue of flame, 12 demon eyes, 13 a pair of wings, 14 a halo (peepers.gd)
# n sprites; radius / height in metres; life in seconds; size of one sprite in metres; add: glows (added to
# what's behind it) instead of covering it. a, b, c: its own colours. "roles": the colours each have a job
# (a feather's vane, its tip, its shaft; a flame's body, edge and heart) instead of being shared out among
# the sprites. pattern (fireworks): see PATTERNS; -1 any of them, -2 halos and horns. All first guesses.
const KINDS := {
	"sparkles": {"label": "Magic sparkles", "mode": 0, "shape": 1, "add": true, "n": 46, "radius": 2.2, "height": 2.6, "life": 1.6, "size": 0.24, "sway": 0.12,
			"a": Color(1.0, 1.0, 1.0), "b": Color(1.0, 0.85, 0.4), "c": Color(1.0, 1.0, 1.0), "glow": 2.6},
	"fireflies": {"label": "Fireflies", "mode": 0, "shape": 0, "add": true, "n": 36, "radius": 4.0, "height": 2.2, "life": 3.5, "size": 0.11, "sway": 1.0,
			"a": Color(0.75, 1.0, 0.3), "b": Color(1.0, 0.9, 0.35), "c": Color(0.9, 1.0, 0.6), "glow": 3.2},
	"swirl": {"label": "Magic swirl", "mode": 1, "shape": 0, "add": true, "n": 60, "radius": 1.1, "height": 3.6, "life": 3.4, "size": 0.11, "sway": 0.1, "spin": 1.6,
			"a": Color(0.7, 0.35, 1.0), "b": Color(0.35, 0.9, 1.0), "c": Color(1.0, 1.0, 1.0), "glow": 2.8},
	"drawn_in": {"label": "Magic drawn in", "mode": 3, "shape": 0, "add": true, "n": 54, "radius": 2.4, "height": 0.9, "life": 2.2, "size": 0.11, "spin": 0.7,
			"a": Color(0.75, 0.3, 1.0), "b": Color(1.0, 0.45, 0.85), "c": Color(1.0, 1.0, 1.0), "glow": 3.0},
	"dust": {"label": "Dust in the light", "mode": 0, "shape": 0, "add": true, "n": 60, "radius": 3.0, "height": 3.0, "life": 9.0, "size": 0.04, "sway": 0.5,
			"a": Color(1.0, 0.95, 0.8), "b": Color(1.0, 1.0, 1.0), "c": Color(1.0, 1.0, 1.0), "glow": 0.9, "steady": 1.0},
	"holy_light": {"label": "Holy light", "mode": 2, "shape": 1, "add": true, "n": 40, "radius": 1.5, "height": 5.5, "life": 7.0, "size": 0.2, "sway": 0.25,
			"a": Color(1.0, 0.92, 0.6), "b": Color(1.0, 1.0, 0.95), "c": Color(1.0, 1.0, 1.0), "glow": 2.4},
	"feathers": {"label": "Falling feathers", "mode": 2, "shape": 3, "add": false, "n": 16, "radius": 3.0, "height": 6.0, "life": 9.0, "size": 0.42, "sway": 0.9, "tumble": 0.8, "rock": 1.0,
			"roles": true, "a": Color(0.97, 0.97, 0.99), "b": Color(0.72, 0.78, 0.9), "c": Color(0.93, 0.88, 0.74), "glow": 1.0},
	"embers": {"label": "Embers", "mode": 7, "shape": 0, "add": true, "n": 56, "radius": 0.7, "height": 4.6, "life": 3.2, "size": 0.085, "sway": 0.75, "gust": 0.9,
			"roles": true, "a": Color(1.0, 0.5, 0.08), "b": Color(0.8, 0.1, 0.02), "c": Color(1.0, 0.92, 0.55), "glow": 4.0},
	"fire_small": {"label": "Small flame (torch, brazier)", "mode": 8, "shape": 11, "add": true, "n": 14, "radius": 0.1, "height": 0.5, "life": 0.9, "size": 0.55, "sparks": 0.2, "sway": 0.25,
			"roles": true, "fill": "fire", "a": Color(1.0, 0.5, 0.08), "b": Color(0.85, 0.12, 0.02), "c": Color(1.0, 0.93, 0.6), "glow": 1.25, "alpha": 0.62, "light": 1.2},
	"fire": {"label": "Fire (campfire)", "mode": 8, "shape": 11, "add": true, "n": 30, "radius": 0.42, "height": 1.3, "life": 1.1, "size": 1.25, "sparks": 0.25, "sway": 0.5,
			"roles": true, "fill": "fire", "a": Color(1.0, 0.5, 0.08), "b": Color(0.85, 0.12, 0.02), "c": Color(1.0, 0.93, 0.6), "glow": 1.25, "alpha": 0.55, "light": 2.2},
	"fire_big": {"label": "Bonfire", "mode": 8, "shape": 11, "add": true, "n": 48, "radius": 1.1, "height": 3.0, "life": 1.3, "size": 2.6, "sparks": 0.3, "sway": 0.9,
			"roles": true, "fill": "fire", "a": Color(1.0, 0.5, 0.08), "b": Color(0.85, 0.12, 0.02), "c": Color(1.0, 0.93, 0.6), "glow": 1.25, "alpha": 0.5, "light": 3.5},
	"brimstone": {"label": "Brimstone smoke", "mode": 1, "shape": 4, "add": false, "n": 26, "radius": 0.6, "height": 5.0, "life": 5.0, "size": 1.0, "sway": 0.5, "grow": 2.6,
			"a": Color(0.3, 0.05, 0.03), "b": Color(0.1, 0.07, 0.07), "c": Color(0.5, 0.12, 0.04), "alpha": 0.5, "glow": 1.0},
	"souls": {"label": "Lost souls", "mode": 1, "shape": 0, "add": true, "n": 12, "radius": 2.4, "height": 4.5, "life": 6.5, "size": 0.46, "sway": 0.7,
			"a": Color(0.55, 0.85, 1.0), "b": Color(0.8, 1.0, 0.92), "c": Color(1.0, 1.0, 1.0), "glow": 1.1},
	"ghosts": {"label": "Ghosts rising (out of a grave)", "mode": 1, "shape": 10, "add": false, "n": 5, "radius": 0.55, "height": 3.6, "life": 7.5, "size": 1.0, "sway": 0.3, "grow": 1.2,
			"roles": true, "a": Color(0.86, 1.0, 0.95), "b": Color(0.55, 0.85, 1.0), "c": Color(0.05, 0.1, 0.14), "alpha": 0.62, "glow": 1.35},
	"haunting": {"label": "Ghosts drifting about", "mode": 0, "shape": 10, "add": false, "n": 6, "radius": 5.0, "height": 2.4, "life": 9.0, "size": 1.05, "sway": 1.6,
			"roles": true, "a": Color(0.86, 1.0, 0.95), "b": Color(0.55, 0.85, 1.0), "c": Color(0.05, 0.1, 0.14), "alpha": 0.55, "glow": 1.35},
	"notes": {"label": "Music notes", "mode": 1, "shape": 2, "add": false, "n": 9, "radius": 0.5, "height": 3.2, "life": 4.0, "size": 0.42, "sway": 0.55,
			"a": Color(1.0, 0.85, 0.3), "b": Color(0.95, 0.4, 0.75), "c": Color(0.4, 0.85, 1.0), "alpha": 0.8, "glow": 1.2},
	"hearts": {"label": "Hearts", "mode": 1, "shape": 5, "add": false, "n": 9, "radius": 0.5, "height": 3.0, "life": 4.0, "size": 0.3, "sway": 0.5,
			"a": Color(1.0, 0.25, 0.4), "b": Color(1.0, 0.55, 0.7), "c": Color(1.0, 0.85, 0.9), "glow": 1.3},
	"bubbles": {"label": "Bubbles", "mode": 1, "shape": 6, "add": true, "n": 16, "radius": 0.9, "height": 4.0, "life": 6.0, "size": 0.26, "sway": 0.6,
			"roles": true, "a": Color(0.7, 0.9, 1.0), "b": Color(0.95, 0.75, 1.0), "c": Color(1.0, 1.0, 1.0), "glow": 1.0},
	"leaves": {"label": "Falling leaves", "mode": 2, "shape": 8, "add": false, "n": 18, "radius": 4.0, "height": 6.0, "life": 8.0, "size": 0.3, "sway": 1.1, "tumble": 1.3,
			"a": Color(0.9, 0.5, 0.12), "b": Color(0.72, 0.18, 0.08), "c": Color(0.85, 0.72, 0.15), "glow": 1.0},
	"petals": {"label": "Falling petals", "mode": 2, "shape": 9, "add": false, "n": 22, "radius": 3.0, "height": 5.0, "life": 9.0, "size": 0.15, "sway": 1.0, "tumble": 1.7,
			"roles": true, "a": Color(1.0, 0.76, 0.85), "b": Color(1.0, 0.95, 0.97), "c": Color(0.93, 0.45, 0.62), "glow": 1.0},
	"smoke": {"label": "Smoke", "mode": 1, "shape": 4, "add": false, "n": 24, "radius": 0.3, "height": 5.5, "life": 5.5, "size": 0.8, "sway": 0.6, "grow": 3.2,
			"a": Color(0.42, 0.42, 0.44), "b": Color(0.6, 0.6, 0.62), "c": Color(0.5, 0.5, 0.5), "alpha": 0.42, "glow": 1.0},
	"steam": {"label": "Steam", "mode": 1, "shape": 4, "add": false, "n": 16, "radius": 0.25, "height": 2.2, "life": 2.6, "size": 0.45, "sway": 0.3, "grow": 2.6,
			"a": Color(1.0, 1.0, 1.0), "b": Color(0.92, 0.95, 1.0), "c": Color(1.0, 1.0, 1.0), "alpha": 0.3, "glow": 1.0},
	"exhaust": {"label": "Exhaust (turn it to aim)", "mode": 6, "shape": 4, "add": false, "n": 16, "radius": 1.7, "height": 0.6, "life": 1.6, "size": 0.22, "grow": 3.4,
			"a": Color(0.5, 0.5, 0.52), "b": Color(0.7, 0.7, 0.72), "c": Color(0.6, 0.6, 0.6), "alpha": 0.4, "glow": 1.0},
	"fireworks": {"label": "Fireworks (a mix)", "mode": 4, "shape": 0, "add": true, "n": 130, "radius": 14.0, "height": 30.0, "life": 3.4, "size": 0.6, "spread": 8.0, "pattern": -1,
			"a": Color(1.0, 1.0, 1.0), "b": Color(1.0, 1.0, 1.0), "c": Color(1.0, 1.0, 1.0), "glow": 5.0, "rainbow": 1.0, "far": true},
	"fireworks_peony": {"label": "Fireworks: round bursts", "mode": 4, "shape": 0, "add": true, "n": 120, "radius": 14.0, "height": 30.0, "life": 3.4, "size": 0.6, "spread": 8.0, "pattern": 0,
			"a": Color(1.0, 1.0, 1.0), "b": Color(1.0, 1.0, 1.0), "c": Color(1.0, 1.0, 1.0), "glow": 5.0, "rainbow": 1.0, "far": true},
	"fireworks_rings": {"label": "Fireworks: rings and planets", "mode": 4, "shape": 0, "add": true, "n": 110, "radius": 14.0, "height": 30.0, "life": 3.4, "size": 0.6, "spread": 8.0, "pattern": -3,
			"a": Color(1.0, 1.0, 1.0), "b": Color(1.0, 1.0, 1.0), "c": Color(1.0, 1.0, 1.0), "glow": 5.0, "rainbow": 1.0, "far": true},
	"fireworks_hearts": {"label": "Fireworks: hearts", "mode": 4, "shape": 0, "add": true, "n": 100, "radius": 14.0, "height": 30.0, "life": 3.4, "size": 0.6, "spread": 8.0, "pattern": 2,
			"a": Color(1.0, 0.2, 0.4), "b": Color(1.0, 0.5, 0.75), "c": Color(1.0, 0.85, 0.9), "glow": 5.0, "far": true},
	"fireworks_stars": {"label": "Fireworks: stars", "mode": 4, "shape": 0, "add": true, "n": 110, "radius": 14.0, "height": 30.0, "life": 3.4, "size": 0.6, "spread": 8.0, "pattern": 9,
			"a": Color(1.0, 1.0, 1.0), "b": Color(1.0, 1.0, 1.0), "c": Color(1.0, 1.0, 1.0), "glow": 5.0, "rainbow": 1.0, "far": true},
	"fireworks_willows": {"label": "Fireworks: golden willows", "mode": 4, "shape": 0, "add": true, "n": 150, "radius": 14.0, "height": 30.0, "life": 4.6, "size": 0.5, "spread": 8.0, "pattern": 3,
			"a": Color(1.0, 0.78, 0.3), "b": Color(1.0, 0.62, 0.2), "c": Color(1.0, 0.95, 0.75), "glow": 5.0, "far": true},
	"fireworks_crackle": {"label": "Fireworks: crackling glitter", "mode": 4, "shape": 1, "add": true, "n": 170, "radius": 14.0, "height": 30.0, "life": 3.6, "size": 0.75, "spread": 7.0, "pattern": 4,
			"a": Color(1.0, 0.95, 0.8), "b": Color(1.0, 0.8, 0.4), "c": Color(1.0, 1.0, 1.0), "glow": 5.0, "far": true},
	"fireworks_palms": {"label": "Fireworks: palms and spirals", "mode": 4, "shape": 0, "add": true, "n": 130, "radius": 14.0, "height": 30.0, "life": 3.8, "size": 0.6, "spread": 8.5, "pattern": -4,
			"a": Color(1.0, 1.0, 1.0), "b": Color(1.0, 1.0, 1.0), "c": Color(1.0, 1.0, 1.0), "glow": 5.0, "rainbow": 1.0, "far": true},
	"fireworks_halos": {"label": "Fireworks: halos and horns", "mode": 4, "shape": 0, "add": true, "n": 120, "radius": 14.0, "height": 30.0, "life": 3.6, "size": 0.6, "spread": 8.0, "pattern": -2,
			"a": Color(1.0, 0.85, 0.35), "b": Color(1.0, 0.12, 0.05), "c": Color(1.0, 1.0, 1.0), "glow": 5.0, "far": true},
	"fireworks_finale": {"label": "Fireworks: grand finale", "mode": 4, "shape": 0, "add": true, "n": 420, "radius": 26.0, "height": 32.0, "life": 2.8, "size": 0.6, "spread": 8.0, "pattern": -1, "bursts": 4.0,
			"a": Color(1.0, 1.0, 1.0), "b": Color(1.0, 1.0, 1.0), "c": Color(1.0, 1.0, 1.0), "glow": 5.0, "rainbow": 1.0, "far": true},
	"fountain": {"label": "Firework fountain", "mode": 9, "shape": 0, "add": true, "n": 110, "radius": 0.5, "height": 3.2, "life": 1.5, "size": 0.1, "spread": 0.55,
			"roles": true, "a": Color(1.0, 0.8, 0.35), "b": Color(1.0, 0.4, 0.1), "c": Color(1.0, 1.0, 0.9), "glow": 4.5, "light": 1.5},
	"shooting_stars": {"label": "Shooting stars", "mode": 5, "shape": 7, "add": true, "n": 3, "radius": 130.0, "height": 95.0, "life": 9.0, "size": 1.1, "spread": 16.0,
			"a": Color(1.0, 1.0, 1.0), "b": Color(0.75, 0.88, 1.0), "c": Color(1.0, 1.0, 1.0), "glow": 4.0, "far": true},
	# (Ted, Dec 20: "occasionally blinking demon eyes? Or occasionally flapping angel wings or halos". life = how often each
	# one has a turn, out_for = how long it is out, how_often = in how many of its turns it really comes: peepers.gd's pictures.)
	"demon_eyes": {"label": "Demon eyes (blinking in the dark)", "mode": 10, "shape": 12, "add": true, "n": 4, "radius": 1.0, "height": 0.9, "life": 11.0, "size": 0.34, "sway": 0.0, "out_for": 4.4, "how_often": 0.8,
			"roles": true, "a": Color(1.0, 0.3, 0.02), "b": Color(0.45, 0.04, 0.01), "c": Color(1.0, 0.85, 0.35), "glow": 1.9},
	"little_wings": {"label": "Little wings (fluttering now and then)", "mode": 10, "shape": 13, "add": false, "n": 3, "radius": 0.9, "height": 0.9, "life": 12.0, "size": 0.4, "sway": 0.12, "out_for": 5.0, "how_often": 0.8,
			"roles": true, "a": Color(0.97, 0.96, 0.98), "b": Color(0.62, 0.68, 0.86), "c": Color(1.0, 0.78, 0.32), "glow": 1.0},
	"little_halo": {"label": "Little halos (glinting now and then)", "mode": 10, "shape": 14, "add": true, "n": 3, "radius": 0.9, "height": 1.0, "life": 11.0, "size": 0.42, "sway": 0.12, "out_for": 4.6, "how_often": 0.8,
			"roles": true, "a": Color(1.0, 0.78, 0.25), "b": Color(0.85, 0.5, 0.1), "c": Color(1.0, 0.97, 0.8), "glow": 1.7},
}

# What a firework's burst can look like (the shader's `pattern`; a rocket prop names one, extra_props.gd).
const PATTERNS := ["peony", "ring", "heart", "willow", "crackle", "palm", "planet", "halo", "horns", "star", "double", "spiral", "crossette"]

# Ready-made sets of colours for Creative's "Palette" (Ted, Nov 29: "a few different pre-selected
# color-palettes"). The map only stores the colours themselves.
const PALETTES := [
	["Its own colors", []],
	["Fire", ["#ff7a14", "#d91c05", "#ffe98a"]],
	["Hellfire", ["#ff2a12", "#5a0612", "#ff9a3c"]],
	["Holy", ["#fff3c4", "#ffd75e", "#ffffff"]],
	["Ice", ["#9fe4ff", "#3f8cff", "#ffffff"]],
	["Ghostly", ["#b9ffe6", "#5fc8ff", "#e9fff8"]],
	["Witchy", ["#b04dff", "#32e6a0", "#ff5fd2"]],
	["Forest", ["#5fae3a", "#2f6b2a", "#c9d65a"]],
	["Autumn", ["#e2801e", "#b3301a", "#e3c13a"]],
	["Blossom", ["#ffc2d9", "#fff2f6", "#ee6fa0"]],
	["Candy", ["#ff5fa2", "#5fd0ff", "#fff06a"]],
	["Rainbow", ["#ff4040", "#3fdc5a", "#4a7dff"]],
	["Gold", ["#ffd75e", "#ff9d2e", "#fff6cf"]],
	["Raven", ["#1c1c26", "#7a0f16", "#4a4a5a"]],
	["Toxic", ["#9dff2e", "#2ecf5a", "#e9ff8a"]],
]

const SHADER := """
shader_type spatial;
// (fog_disabled: with premultiplied alpha the map's fog was added over each sprite's WHOLE square, even where
// the sprite is empty: Ted, Nov 30, "just squares" round smoke, fire and ghosts in a real map. Since v0.9.3.)
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords, fog_disabled;

uniform int mode = 0;
uniform int shape = 0;
uniform int pattern = 0;
uniform int pickmode = 0;        // 0: colours a to b blended, c the accent; 1: a or b; 2: a, b or c; 3: each has its job
uniform float radius = 3.0;
uniform float height = 3.0;
uniform float life = 4.0;
uniform float size = 0.1;
uniform float grow = 1.0;
uniform float sway = 0.3;
uniform float spin = 0.0;
uniform float tumble = 0.0;
uniform float rock = 0.0;
uniform float spread = 6.0;
uniform float rainbow = 0.0;
uniform float steady = 0.0;
uniform float glow = 1.0;
uniform float gust = 0.0;
uniform float sparks = 0.0;
uniform float bursts = 1.0;
uniform float out_for = 4.0;
uniform float how_often = 1.0;
uniform float flat_face = 0.0;    // 1: spots on one upright face, seen from its +z side
uniform float alpha = 1.0;
uniform float oneshot = -1.0;    // a single burst (a rocket prop going off): how far through it is, 0 to 1
uniform float seed_u = 0.0;
uniform float rising = 0.24;      // ...from where on (0: its rocket goes up first, `height` m)
uniform float own_time = -1.0;    // 0 or more: it keeps this time of its own, wherever it is
uniform float additive = 1.0;     // a glow: added to what is behind it (but see the end of fragment())
uniform vec4 col_a : source_color = vec4(1.0);
uniform vec4 col_b : source_color = vec4(1.0);
uniform vec4 col_c : source_color = vec4(1.0);
varying vec2 uv;
varying float fade;
varying vec3 tint;
varying vec3 tint2;
varying vec3 tint3;
varying float turn;
varying float rnd;
varying float shp;
varying float tm;
varying float lit;
varying float quad_w;
varying vec3 act;          // mode 10: eyes: how open, where they look; wings: how spread; a halo: how far through
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }
vec3 any_way(float a, float b) {
	float z = a * 2.0 - 1.0;
	float r = sqrt(max(0.0, 1.0 - z * z));
	return vec3(r * cos(b * 6.2831853), z, r * sin(b * 6.2831853));
}
vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
// which of the piece's colours a sprite (or a whole burst) gets, and the one that goes with it
vec3 pal(float h, out vec3 other) {
	if (pickmode == 1) {
		if (h < 0.5) { other = col_b.rgb; return col_a.rgb; }
		other = col_a.rgb; return col_b.rgb;
	}
	if (pickmode == 2) {
		if (h < 0.3333) { other = col_b.rgb; return col_a.rgb; }
		if (h < 0.6667) { other = col_c.rgb; return col_b.rgb; }
		other = col_a.rgb; return col_c.rgb;
	}
	if (pickmode == 3) { other = col_b.rgb; return col_a.rgb; }
	other = col_c.rgb;
	return mix(col_a.rgb, col_b.rgb, h);
}

PEEPERS
void vertex() {
	vec4 s = INSTANCE_CUSTOM;
	act = vec3(0.0);
	// every one of these on a map keeps its own time, from where it stands (nothing to send, nothing to store)
	vec3 home = MODEL_MATRIX[3].xyz;
	float big = length(MODEL_MATRIX[0].xyz);
	// (a moving one must not: Ted, Dec 1, "when moving as a musical instrument, the particles go crazy". Its time
	// was made afresh from each place it passed through, so every note jumped about every frame.)
	float time = TIME + (own_time >= 0.0 ? own_time : hash(dot(home, vec3(12.9898, 78.233, 37.719))) * 50.0);
	float age = fract(time / life * (0.8 + 0.4 * s.w) + s.z);
	vec3 p = vec3(0.0);
	vec3 lift = vec3(0.0);      // (in the world's own up, whichever way the piece is turned)
	vec3 along = vec3(0.0);     // a streak lies along this
	float a = 1.0;
	float sz = size * (0.7 + 0.6 * s.w) * sqrt(big);
	float pick = s.x;
	float cool = -1.0;          // an ember's colour goes by its age, not its number
	float upright = 0.0;
	float foot = 0.0;           // the sprite stands on its point instead of being centred on it
	vec3 col = vec3(-1.0);
	vec3 col2 = vec3(-1.0);
	shp = float(shape);
	if (mode == 0) {
		p = (s.xyz * 2.0 - 1.0) * vec3(radius, height * 0.5, radius);
		p.y += height * 0.5;
		p += vec3(sin(time * 0.6 + s.w * 40.0), sin(time * 0.45 + s.x * 30.0) * 0.6, cos(time * 0.5 + s.y * 50.0)) * sway;
		float blink = sin(time * 6.2831853 / life * (0.6 + 0.8 * s.w) + s.z * 30.0);
		a = mix(smoothstep(0.1, 0.85, blink), 0.6 + 0.4 * blink, steady);
		if (shape == 10) { a = smoothstep(-0.5, 0.5, blink); }   // a ghost comes and goes slowly
		pick = s.w;
	} else if (mode == 1) {
		float ang = s.x * 6.2831853 + age * spin * 6.2831853;
		float r = sqrt(s.y) * radius;
		p = vec3(cos(ang) * r, age * height, sin(ang) * r);
		p.xz += vec2(sin(time * 1.3 + s.w * 20.0), cos(time * 1.1 + s.x * 20.0)) * sway * age;
		a = smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.6, 1.0, age));
		sz *= mix(1.0, grow, age);
		pick = s.y;
	} else if (mode == 2) {
		float ang = s.x * 6.2831853;
		float r = sqrt(s.y) * radius;
		p = vec3(cos(ang) * r, (1.0 - age) * height, sin(ang) * r);
		p.xz += vec2(sin(time * 1.1 + s.w * 20.0), cos(time * 0.9 + s.x * 20.0)) * sway;
		a = smoothstep(0.0, 0.1, age) * (1.0 - smoothstep(0.85, 1.0, age));
		pick = s.y;
	} else if (mode == 3) {
		vec3 d = any_way(s.x, s.y);
		float ang = age * spin * 6.2831853;
		d.xz = vec2(d.x * cos(ang) - d.z * sin(ang), d.x * sin(ang) + d.z * cos(ang));
		p = d * radius * pow(1.0 - age, 1.6) + vec3(0.0, height, 0.0);
		a = smoothstep(0.0, 0.15, age) * (1.0 - smoothstep(0.88, 1.0, age));
		sz *= mix(1.0, 0.45, age);
	} else if (mode == 4) {
		float nb = max(1.0, bursts);
		float bi = floor(s.w * nb * 0.9999);
		float w = fract(s.w * nb * 0.9999);          // this spark's own number within its burst
		float tt = time / life + bi / nb;
		float n = floor(tt) + bi * 13.0;
		float f = fract(tt);
		if (oneshot >= 0.0) { n = seed_u; f = mix(rising, 1.0, clamp(oneshot, 0.0, 1.0)); }
		float hb = hash(n * 7.3 + home.x);
		vec3 c = vec3((hash(n * 3.1 + 1.0 + home.z) - 0.5) * radius, height * (0.75 + 0.25 * hb), (hash(n * 5.7 + 2.0 + home.x) - 0.5) * radius);
		if (oneshot >= 0.0) { c = vec3(0.0, height, 0.0); }
		int pat = pattern;
		float hp = hash(n * 1.7 + 0.3);
		if (pat == -1) { pat = int(floor(hp * 11.999)); }
		else if (pat == -2) { pat = hp < 0.5 ? 7 : 8; }
		else if (pat == -3) { pat = hp < 0.4 ? 1 : (hp < 0.75 ? 6 : 10); }
		else if (pat == -4) { pat = hp < 0.55 ? 5 : 11; }
		// its colours: a hue of its own, or one of the piece's
		col = pal(hb, col2);
		if (rainbow > 0.5) {
			col = mix(hue(hb), vec3(1.0), 0.25);
			col2 = mix(hue(hb + 0.42), vec3(1.0), 0.35);
			if (pat == 3 || pat == 4) { col = mix(col, vec3(1.0, 0.8, 0.35), 0.7); col2 = vec3(1.0, 0.95, 0.8); }
			if (pat == 7) { col = vec3(1.0, 0.85, 0.35); col2 = vec3(1.0); }
			if (pat == 8) { col = vec3(1.0, 0.13, 0.05); col2 = vec3(1.0, 0.6, 0.15); }
		} else if (pattern == -2 && pickmode != 1 && pickmode != 2) {
			if (pat == 7) { col = col_a.rgb; col2 = col_c.rgb; } else { col = col_b.rgb; col2 = col_a.rgb; }
		}
		if (f < 0.24) {   // the rocket going up, its sparks strung out behind it
			float u = f / 0.24;
			float lag = s.x * 0.14;
			float uu = clamp(u - lag, 0.0, 1.0);
			p = vec3(c.x * uu, c.y * (1.0 - (1.0 - uu) * (1.0 - uu)), c.z * uu);
			a = (1.0 - s.x) * step(lag, u) * step(s.y, 0.35);
			sz *= 0.55;
			col = vec3(1.0, 0.85, 0.55);
			shp = 0.0;
		} else {          // and the burst
			float u = (f - 0.24) / 0.76;
			float yaw = hb * 6.2831853;
			vec3 e1 = vec3(cos(yaw), 0.0, sin(yaw));
			vec3 e0 = vec3(-sin(yaw), 0.0, cos(yaw));
			vec3 e2 = normalize(e0 * 0.6 + vec3(0.0, 0.8, 0.0));   // a tilted ring's other axis
			vec3 up = vec3(0.0, 1.0, 0.0);
			float th = s.x * 6.2831853;
			vec3 d = any_way(s.x, s.y) * (0.72 + 0.28 * w);
			float droop = 0.5;
			float tw = 0.55 + 0.45 * sin(time * 28.0 + s.z * 50.0);
			float acc = 0.0;
			float lastf = 0.4;
			if (pat == 1) {
				d = (e1 * cos(th) + e2 * sin(th)) * (0.96 + 0.06 * w);
			} else if (pat == 2) {
				float hx = sin(th) * sin(th) * sin(th);   // (never pow(): it goes under 0 on the heart's left side)
				float hy = (13.0 * cos(th) - 5.0 * cos(2.0 * th) - 2.0 * cos(3.0 * th) - cos(4.0 * th)) / 16.0;
				d = (e1 * hx + up * (hy + 0.15)) * (0.92 + 0.1 * w);
				droop = 0.22;
			} else if (pat == 3) {
				d = any_way(0.3 + 0.7 * s.x, s.y) * (0.55 + 0.45 * w);
				droop = 2.3;
				lastf = 0.6;
			} else if (pat == 4) {
				d = any_way(s.x, s.y) * (0.45 + 0.55 * w);
				tw = step(0.45, hash(floor(time * 22.0) + s.z * 91.0)) * 1.5 * smoothstep(0.05, 0.3, u);
				lastf = 0.55;
			} else if (pat == 5) {
				float arm = floor(s.x * 7.999);
				vec3 dir = any_way(0.62 + 0.3 * hash(arm * 3.3 + n), (arm + 0.6 * hash(arm + n)) / 8.0);
				d = dir * (0.2 + 0.8 * s.y) + any_way(s.z, w) * 0.035;
				droop = 1.3;
				lastf = 0.5;
			} else if (pat == 6) {
				if (s.z < 0.32) { d = (e1 * cos(th) + e2 * sin(th)) * (1.12 + 0.05 * w); acc = 1.0; }
				else { d = any_way(s.x, s.y) * 0.58 * (0.8 + 0.2 * w); }
			} else if (pat == 7) {
				if (s.z < 0.8) { d = (e1 * cos(th) + e0 * sin(th)) * (0.97 + 0.06 * w) + up * 0.16 * cos(th); droop = 0.12; }
				else { d = any_way(s.x, s.y) * 0.2; acc = 1.0; }
			} else if (pat == 8) {
				float side = s.z < 0.5 ? -1.0 : 1.0;
				float t = s.y;
				d = e1 * side * (0.26 + 0.62 * sin(t * 2.3)) + up * (-0.4 + 1.3 * t) + any_way(s.x, w) * 0.09 * (1.0 - t);
				acc = step(0.8, t);
				droop = 0.2;
			} else if (pat == 9) {
				float k = s.x * 9.999;
				float i0 = floor(k);
				float a0 = i0 * 0.6283185;
				float a1 = (i0 + 1.0) * 0.6283185;
				float r0 = mod(i0, 2.0) < 0.5 ? 1.0 : 0.42;
				vec2 q = mix(vec2(sin(a0), cos(a0)) * r0, vec2(sin(a1), cos(a1)) * (1.42 - r0), fract(k));
				d = e1 * q.x + up * q.y;
				droop = 0.2;
			} else if (pat == 10) {
				if (s.z < 0.4) { d = any_way(s.x, s.y) * 0.45; acc = 1.0; }
				else { d = any_way(s.x, s.y) * (0.92 + 0.08 * w); }
			} else if (pat == 11) {
				float t = sqrt(s.x);
				float a2 = t * 12.566;
				d = (e1 * cos(a2) + e2 * sin(a2)) * t;
				acc = step(0.5, fract(t * 2.0));
			} else if (pat == 12) {
				// a crossette: a dozen comets fly out, and each breaks into a cross of four
				float arm = floor(s.x * 11.999);
				vec3 dir = any_way(hash(arm * 3.3 + n + 0.7), (arm + 0.7 * hash(arm * 1.9 + n)) / 12.0);
				vec3 sd1 = normalize(cross(dir, vec3(0.3, 1.0, 0.2)));
				vec3 sd2 = cross(dir, sd1);
				float q4 = floor(s.y * 3.999);
				vec3 br = q4 < 0.5 ? sd1 : (q4 < 1.5 ? -sd1 : (q4 < 2.5 ? sd2 : -sd2));
				float split = smoothstep(0.26, 0.32, u);
				d = dir * (0.72 - 0.12 * s.z * (1.0 - split)) + br * 0.4 * (1.0 - exp(-max(u - 0.26, 0.0) * 6.0)) * (0.5 + 0.5 * w);
				acc = split * step(0.5, w);
				droop = 0.3;
				lastf = 0.55;
			}
			p = c + d * spread * (1.0 - exp(-u * 5.0));
			lift = vec3(0.0, -u * u * spread * droop, 0.0);
			a = (1.0 - smoothstep(lastf, 1.0, u)) * tw;
			if (acc > 0.5) { vec3 t3 = col; col = col2; col2 = t3; }
		}
	} else if (mode == 5) {
		float n = floor(time / life + s.z);
		float f = fract(time / life + s.z);
		float h1 = hash(n * 3.7 + s.x * 10.0);
		float h2 = hash(n * 9.1 + s.y * 10.0);
		float ang = h1 * 6.2831853;
		vec3 from = vec3(cos(ang) * radius * (0.3 + 0.7 * h2), height * (0.8 + 0.4 * h2), sin(ang) * radius * (0.3 + 0.7 * h2));
		float way = ang + 2.0 + h2 * 2.0;
		along = normalize(vec3(cos(way), -0.3 - 0.3 * h1, sin(way)));
		float u = f / 0.11;   // it only crosses for a tenth of its time
		p = from + along * u * radius * 0.8;
		a = step(u, 1.0) * smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(0.6, 1.0, u));
	} else if (mode == 6) {
		float u = age;
		vec3 d = normalize(vec3((s.x - 0.5) * 0.45, (s.y - 0.5) * 0.45, -1.0));
		p = d * u * radius * (0.7 + 0.3 * s.w);
		lift = vec3(0.0, u * u * height * big, 0.0);
		sz *= mix(0.6, grow, u);
		a = smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.25, 1.0, u));
		pick = s.y;
	} else if (mode == 7 || (mode == 8 && s.z > 1.0 - sparks)) {
		// Embers (Ted: "more wispy, changing sizes more randomly and rapidly, more affected by air currents and
		// gravity"): thrown up fast and slowing, the heavy ones arcing back down; a gusting wind takes them all,
		// each jitters on its own, and each one's glow gutters many times a second as it cools.
		float u = age;
		float ang = s.x * 6.2831853;
		float r = sqrt(s.y) * radius;
		float h = height * (mode == 8 ? 1.9 : 1.0);
		float heavy = smoothstep(0.62, 1.0, hash(s.w * 53.0 + s.x));
		float rise = h * (1.0 - (1.0 - u) * (1.0 - u)) * (0.4 + 0.6 * s.w) - h * 0.85 * heavy * u * u;
		vec2 wind = vec2(sin(time * 0.37) + 0.6 * sin(time * 0.83 + 1.7), cos(time * 0.29) + 0.6 * sin(time * 0.71)) * gust;
		vec2 jit = vec2(sin(time * 2.3 + s.w * 40.0 + u * 9.0) + 0.5 * sin(time * 5.1 + s.x * 60.0),
				cos(time * 1.9 + s.x * 40.0 + u * 7.0) + 0.5 * cos(time * 4.3 + s.y * 60.0)) * sway;
		p = vec3(cos(ang) * r, max(rise, 0.0), sin(ang) * r);
		lift = vec3(wind.x * u * u + jit.x * u * 0.6, 0.0, wind.y * u * u + jit.y * u * 0.6) * big;
		float gutter = hash(floor(time * 17.0 + s.w * 100.0) + s.x * 7.0);
		sz = size * (mode == 8 ? 0.07 : 1.0) * sqrt(big) * (0.35 + 1.25 * gutter) * (1.0 - 0.55 * u) * (0.6 + 0.8 * s.y);
		a = smoothstep(0.0, 0.05, u) * (1.0 - smoothstep(0.55, 1.0, u)) * (0.45 + 0.55 * gutter);
		cool = u;
		shp = 0.0;
	} else if (mode == 8) {
		// A tongue of flame: it stands on its spot, taller in the middle of the fire, licks up and dies.
		float ang = s.x * 6.2831853;
		float r = sqrt(s.y) * radius;
		float mid = 1.0 - 0.55 * sqrt(s.y);
		p = vec3(cos(ang) * r, age * height * 0.28 * mid, sin(ang) * r);
		p.xz += vec2(sin(time * 2.1 + s.w * 20.0), cos(time * 1.7 + s.x * 20.0)) * sway * 0.12 * age;
		sz = size * sqrt(big) * (0.6 + 0.4 * s.w) * mid * mix(0.75, 1.1, smoothstep(0.0, 0.5, age));
		a = smoothstep(0.0, 0.2, age) * (1.0 - smoothstep(0.55, 1.0, age));
		upright = 1.0;
		foot = 1.0;
	} else if (mode == 10) {
		vec2 turn_n = pk_turn(time, s.w, life, out_for, how_often);
		float u = turn_n.x;
		float ang = pk_h(turn_n.y * 3.7 + s.x) * 6.2831853;
		float r = sqrt(pk_h(turn_n.y * 5.9 + s.y)) * radius;
		p = vec3(cos(ang) * r, (0.15 + 0.85 * pk_h(turn_n.y * 2.3 + s.z)) * height, sin(ang) * r);
		if (flat_face > 0.5) {
			p.x = (pk_h(turn_n.y * 3.7 + s.x) * 2.0 - 1.0) * radius;
			p.z = 0.0;
		}
		float on = u * out_for;
		if (shape == 12) {
			act = vec3(pk_lids(u, out_for, turn_n.y), pk_look(u, out_for, turn_n.y));
			a = u < 0.0 ? 0.0 : 1.0;
		} else {
			float rise = smoothstep(0.0, 0.7, on) * (1.0 - smoothstep(out_for - 0.7, out_for, on));
			a = u < 0.0 ? 0.0 : rise;
			p.y += sway * (rise - 1.0 + 0.3 * sin(time * 2.3 + s.x * 20.0));
			act.x = shape == 13 ? pk_beat(u, out_for, turn_n.y) : u;
		}
		if (flat_face > 0.5) {
			a *= smoothstep(0.05, 0.4, dot(normalize(MODEL_MATRIX[2].xyz), normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(p, 1.0)).xyz)));
		}
	} else {
		// A fountain: sparks thrown up out of one spot in a narrow fan, falling back in arcs.
		float t = age * life;
		float v0 = sqrt(2.0 * 9.8 * height) * (0.6 + 0.4 * s.w);
		vec3 d = normalize(vec3((s.x - 0.5) * spread, 1.0, (s.y - 0.5) * spread));
		p = d * v0 * t;
		lift = vec3(0.0, -4.9 * t * t * big, 0.0);
		float gutter = hash(floor(time * 20.0 + s.w * 100.0) + s.x * 7.0);
		sz *= (0.5 + 1.0 * gutter) * (1.0 - 0.5 * age);
		a = smoothstep(0.0, 0.04, age) * (1.0 - smoothstep(0.6, 1.0, age)) * (0.5 + 0.5 * gutter);
		cool = age;
	}
	vec3 wp = (MODEL_MATRIX * vec4(p, 1.0)).xyz + lift;
	vec3 other = vec3(1.0);
	tint = pal(pickmode == 0 ? pick : hash(s.w * 91.7 + s.x * 13.0), other);
	tint2 = other;
	tint3 = col_c.rgb;
	if (col.x >= 0.0) {
		tint = col;
		tint2 = col2;
	}
	if (cool >= 0.0) {
		// white-hot out of the fire, then its colour, then a dull dying red
		vec3 hot = pickmode == 3 ? col_c.rgb : mix(tint, vec3(1.0), 0.6 * smoothstep(0.15, 0.6, max(tint.r, max(tint.g, tint.b))));
		vec3 dull = pickmode == 3 ? col_b.rgb : tint * 0.45;
		vec3 body = pickmode == 3 ? col_a.rgb : tint;
		tint = mix(mix(hot, body, smoothstep(0.0, 0.3, cool)), dull, smoothstep(0.45, 1.0, cool));
	}
	// Never under 1.5 pixels on screen: bigger and fainter instead, the same light spread wider, and gone below half
	// a pixel. A small bright sprite fell between whole pixels and back as it moved, so far embers, fireflies, sparks
	// and snow twinkled on and off (Ted, Dec 15: "bright flashing through the back-right window" of the Den, where
	// his embers rise). The old floor was on the whole square at about a pixel, but a dot's bright heart is only
	// about a third of its square, and it never got fainter than a fifth.
	// px: pixels a metre spans here (a flat camera too); core: the share of its square a shape really fills.
	float dist = length(wp - CAMERA_POSITION_WORLD);
	vec4 clip = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(wp, 1.0));
	float px = 0.5 * abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y / max(clip.w, 0.001);   // (abs: on Vulkan its y is flipped)
	float core = shp < 1.5 ? 0.3 : 0.6;
	float seen = sz * px * core;                       // its own size on screen, in pixels
	float shown = max(sz, 1.5 / max(px * core, 1e-6));
	float kept = sz / shown;                           // a streak only widens: its length is its own
	kept = dot(along, along) > 0.5 ? kept : kept * kept;
	fade = a * kept * smoothstep(0.15, 0.5, seen) * smoothstep(0.5, 1.6, dist);
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(INV_VIEW_MATRIX[1].xyz);
	if (upright > 0.5) {
		up = normalize(MODEL_MATRIX[1].xyz);
		right = normalize(cross(up, CAMERA_POSITION_WORLD - wp));
	}
	vec2 q = UV - 0.5;
	uv = UV;
	rnd = s.w;
	tm = time;
	lit = 1.0;
	quad_w = shown;
	turn = 0.0;
	if (tumble > 0.0 && shp > 2.5) {
		// turning over as it falls: the sprite narrows as it comes edge-on, and darkens a little
		float flip = cos(time * (0.9 + 1.2 * s.w) * tumble + s.w * 40.0);
		q.x *= max(0.2, abs(flip));
		lit = 0.72 + 0.28 * abs(flip);
		turn = rock > 0.5 ? 0.7 * sin(time * 1.4 + s.w * 40.0) + (s.x - 0.5) * 0.9 : s.w * 6.2831853 + time * (s.x - 0.5) * 2.4 * tumble;
	}
	if (dot(along, along) > 0.5) {
		vec3 wd = normalize(mat3(MODEL_MATRIX) * along);
		vec3 side = normalize(cross(wd, wp - CAMERA_POSITION_WORLD));
		VERTEX = wp - wd * (1.0 - UV.x) * spread * big + side * q.y * shown;
	} else {
		VERTEX = wp + right * q.x * shown + up * (q.y + 0.5 * foot) * shown;
	}
}

// A whole-number hash. (It was fract(sin(dot) * 43758): at the size these numbers get to, the same lattice corner
// could come out differently from one side of a cell and the other, and the noise broke along the cell's edge.
// Those were the faint squares in the smoke: Ted, twice.)
float hv(vec2 p) {
	uvec2 u = uvec2(ivec2(floor(p + 0.5))) * uvec2(1597334673u, 3812015801u);
	uint n = (u.x ^ u.y) * 1597334673u;
	n ^= n >> 15u;
	n *= 2246822519u;
	n ^= n >> 13u;
	return float(n >> 8u) * (1.0 / 16777216.0);
}
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(hv(i), hv(i + vec2(1.0, 0.0)), f.x), mix(hv(i + vec2(0.0, 1.0)), hv(i + vec2(1.0, 1.0)), f.x), f.y);
}
// (each layer turned against the last, so no grid shows through)
float fbm(vec2 p) {
	float v = 0.0;
	float k = 0.5;
	for (int i = 0; i < 4; i++) {
		v += k * n2(p);
		p = vec2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8) * 2.03 + 7.3;
		k *= 0.5;
	}
	return v / 0.9375;
}
// Gradient noise (smoke): value noise, above, is smooth blobs on a square grid, and in a big soft puff seen close
// the grid shows as faint squares. This one has no flat cells; each layer is turned and the whole is warped.
vec2 g2(vec2 i) { float an = hv(i) * 6.2831853; return vec2(cos(an), sin(an)); }
float gn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(dot(g2(i), f), dot(g2(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0)), u.x),
			mix(dot(g2(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0)), dot(g2(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0)), u.x), u.y);
}
float cloud(vec2 p) {
	p += 0.35 * vec2(gn(p * 0.9 + 11.0), gn(p * 0.9 + 37.0));
	float v = 0.0;
	float k = 0.5;
	for (int i = 0; i < 4; i++) {
		v += k * gn(p);
		p = vec2(p.x * 0.737 - p.y * 0.676, p.x * 0.676 + p.y * 0.737) * 2.03 + 7.3;
		k *= 0.5;
	}
	return smoothstep(-0.6, 0.6, v);   // (not a clamp: where a clamp bites it leaves a crease)
}
float ell(vec2 p, vec2 r) { return 1.0 - smoothstep(0.8, 1.0, length(p / r)); }
float note_head(vec2 p) {
	p = vec2(p.x * 0.9 + p.y * 0.42, p.y * 0.9 - p.x * 0.42);
	return 1.0 - smoothstep(0.86, 1.0, length(p / vec2(0.105, 0.074)));
}
float bar(vec2 p, vec2 lo, vec2 hi) {
	return smoothstep(lo.x - 0.006, lo.x, p.x) * (1.0 - smoothstep(hi.x, hi.x + 0.006, p.x)) * smoothstep(lo.y - 0.006, lo.y, p.y) * (1.0 - smoothstep(hi.y, hi.y + 0.006, p.y));
}

void fragment() {
	vec2 d = uv - 0.5;
	if (turn != 0.0) {
		d = vec2(d.x * cos(turn) - d.y * sin(turn), d.x * sin(turn) + d.y * cos(turn));
	}
	float a = 0.0;
	vec3 colr = tint;
	float r = length(d);
	int sh = int(shp + 0.5);
	if (sh == 0) {
		// a hard bright heart in a soft halo
		a = exp(-r * r * 190.0) + 0.3 * exp(-r * r * 26.0);
		a *= 1.0 - smoothstep(0.38, 0.5, r);
		colr = mix(tint, vec3(1.0), 0.5 * exp(-r * r * 500.0) * smoothstep(0.15, 0.6, max(tint.r, max(tint.g, tint.b))));
	} else if (sh == 1) {
		// a twinkle: four long thin rays, four short ones between them, a bright middle
		float rays = exp(-abs(d.x) * 44.0) * exp(-abs(d.y) * 5.5) + exp(-abs(d.y) * 44.0) * exp(-abs(d.x) * 5.5);
		vec2 g = vec2(d.x + d.y, d.x - d.y) * 0.7071;
		rays += 0.5 * (exp(-abs(g.x) * 54.0) * exp(-abs(g.y) * 12.0) + exp(-abs(g.y) * 54.0) * exp(-abs(g.x) * 12.0));
		a = (rays + exp(-r * r * 300.0)) * (1.0 - smoothstep(0.36, 0.5, r));
		colr = mix(tint, vec3(1.0), 0.6 * exp(-r * r * 300.0) * smoothstep(0.15, 0.6, max(tint.r, max(tint.g, tint.b))));
	} else if (sh == 2) {
		// music: a crotchet, a quaver, a pair of quavers under one beam, a pair of semiquavers under two
		float kind = floor(rnd * 3.999);
		if (kind < 1.5) {
			a = max(note_head(d - vec2(-0.07, -0.27)), bar(d, vec2(0.012, -0.27), vec2(0.04, 0.36)));
			if (kind > 0.5) {
				float fx = d.x - 0.04;
				float fy = 0.36 - d.y;
				float curl = 0.05 + fx * 1.15 - fx * fx * 1.7;
				a = max(a, smoothstep(-0.004, 0.004, fx) * (1.0 - smoothstep(0.19, 0.2, fx)) * (1.0 - smoothstep(0.042 - fx * 0.13, 0.05 - fx * 0.13, abs(fy - curl))));
			}
		} else {
			float beam_y = 0.3 + (d.x + 0.13) * 0.22;      // the beam climbs to the right
			a = max(note_head(d - vec2(-0.22, -0.3)), note_head(d - vec2(0.16, -0.22)));
			a = max(a, bar(d, vec2(-0.14, -0.3), vec2(-0.112, 10.0)) * (1.0 - smoothstep(beam_y, beam_y + 0.006, d.y)));
			a = max(a, bar(d, vec2(0.24, -0.22), vec2(0.268, 10.0)) * (1.0 - smoothstep(beam_y, beam_y + 0.006, d.y)));
			float in_x = smoothstep(-0.146, -0.14, d.x) * (1.0 - smoothstep(0.268, 0.274, d.x));
			a = max(a, in_x * smoothstep(beam_y - 0.075, beam_y - 0.069, d.y) * (1.0 - smoothstep(beam_y, beam_y + 0.006, d.y)));
			if (kind > 2.5) {
				a = max(a, in_x * smoothstep(beam_y - 0.19, beam_y - 0.184, d.y) * (1.0 - smoothstep(beam_y - 0.125, beam_y - 0.119, d.y)));
			}
		}
		colr = tint * (0.9 + 0.2 * smoothstep(-0.4, 0.4, d.y));
	} else if (sh == 3) {
		// A feather: a curved shaft, a bare quill at the bottom, soft down above it, then the vane, narrower
		// on one side, its edge ragged along the barbs with a split or two, coloured toward the tip and edges.
		float t = (d.y + 0.46) / 0.92;                   // 0 at the quill's end, 1 at the tip
		float x = d.x - (0.07 * sin((d.y + 0.5) * 2.4) - 0.05);
		float wide = x > 0.0 ? 1.0 : 0.7;
		float vane = smoothstep(0.17, 0.36, t) * sqrt(max(0.0, 1.0 - pow(max(0.0, (t - 0.5) / 0.5), 2.6)));
		float w = 0.165 * vane * wide;
		float b = d.y - abs(x) * 1.25;                   // the same all along one barb
		float inside = smoothstep(0.0, 0.012, w + 0.01 * sin(b * 170.0) - abs(x));
		float b0 = x > 0.0 ? 0.22 - 0.34 * rnd : -0.12 + 0.3 * rnd;
		float split = (1.0 - smoothstep(0.003, 0.013, abs(b - b0) - 0.03 * max(0.0, abs(x) / max(w, 0.001) - 0.3))) * smoothstep(0.3 * w, 0.42 * w, abs(x));
		float vane_a = inside * (1.0 - split);
		float fluff = n2(vec2(d.y * 46.0 + rnd * 9.0, x * 34.0));
		float down = (1.0 - smoothstep(0.02, 0.04 + 0.075 * fluff, abs(x))) * smoothstep(0.11, 0.17, t) * (1.0 - smoothstep(0.27, 0.38, t)) * 0.8;
		float shaft = (1.0 - smoothstep(0.003, 0.004 + 0.011 * (1.0 - 0.8 * t), abs(x))) * step(0.0, t) * step(t, 0.985);
		a = max(max(vane_a, down), shaft);
		float edge = smoothstep(0.5, 1.0, abs(x) / max(w, 0.001));
		colr = mix(tint, tint2, clamp(max(smoothstep(0.55, 0.98, t), edge * 0.55), 0.0, 1.0));
		colr *= 0.86 + 0.14 * sin(b * 240.0);            // the barbs
		colr = mix(colr, tint3, shaft * 0.85) * lit;
	} else if (sh == 4) {
		// a puff: billows turned a different way on every sprite, and always gone well inside its square
		float sp = rnd * 6.2831853 + tm * 0.2 * (rnd - 0.5);
		vec2 q = vec2(d.x * cos(sp) - d.y * sin(sp), d.x * sin(sp) + d.y * cos(sp));
		float billow = cloud(q * 3.6 + rnd * 40.0 + vec2(0.0, tm * 0.1));
		// (a long gentle fall-off: where the billows cut a puff off sharply, its outline showed against the
		// puffs behind as a faint hard-edged patch)
		float edge = r * 2.0 + (billow - 0.5) * 0.62;
		float body = 1.0 - smoothstep(0.0, 0.92, edge);
		// (and nothing at all near the square's own edge or corners, whatever the billows do: Ted, Nov 30, saw
		// "just some big squares" in the Den's brazier smoke)
		a = body * sqrt(body) * 1.25 * (1.0 - smoothstep(0.32, 0.84, r * 2.0)) * (1.0 - smoothstep(0.72, 0.96, max(abs(d.x), abs(d.y)) * 2.0));
		// ...and melting into whatever it touches: a puff used to end in a straight line where the ground, a wall
		// or a chimney cut through it
		vec4 sv = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
		a *= smoothstep(0.0, 1.0, (-sv.z / sv.w + VERTEX.z) / max(0.3 * quad_w, 0.05));
		colr = tint * (0.84 + 0.32 * cloud(q * 2.2 + rnd * 9.0 + 3.0));
	} else if (sh == 5) {
		vec2 q = vec2(abs(d.x), d.y + 0.1) * 2.6;
		float hrt = q.x * q.x + pow(abs(q.y - sqrt(q.x) * 0.75), 2.0);
		a = 1.0 - smoothstep(0.86, 1.0, hrt);
		colr = tint * (1.0 - 0.28 * smoothstep(0.2, 1.0, hrt));
		colr = mix(colr, tint2, 0.8 * exp(-dot(d - vec2(-0.13, 0.12), d - vec2(-0.13, 0.12)) * 190.0));
	} else if (sh == 6) {
		// a soap bubble: nearly nothing in the middle, a little more film toward the limb, melting away at
		// the very edge (no hard line round it), colours sliding round, a window glint and its echo
		float rr = r / 0.46;
		a = (0.04 + 0.42 * pow(clamp(rr, 0.0, 1.0), 5.0)) * (1.0 - smoothstep(0.8, 1.0, rr));
		colr = mix(tint, tint2, 0.5 + 0.5 * sin(atan(d.y, d.x) * 2.0 + rr * 4.0 + rnd * 6.0 + tm * 0.7));
		vec2 g1 = d - vec2(-0.15, 0.17);
		vec2 g2 = d - vec2(0.16, -0.19);
		float glint = exp(-dot(g1, g1) * 420.0) * 0.9 + exp(-dot(g2, g2) * 700.0) * 0.3;
		a += glint;
		colr = mix(colr, tint3, clamp(glint, 0.0, 1.0));
	} else if (sh == 7) {
		// bright and wide at the head (uv.x = 1), thinning and fading down the tail
		a = (1.0 - smoothstep(0.0, 0.5 * (0.2 + 0.8 * uv.x), abs(d.y))) * pow(abs(uv.x), 2.0) * (1.0 - smoothstep(0.94, 1.0, uv.x));
	} else if (sh == 8) {
		// A leaf, one of two kinds: a toothed oval one with a midrib and side veins, or a five-lobed maple.
		// Its second colour blotches in from the edges; a stalk at the bottom.
		float inside = 0.0;
		float vein = 0.0;
		float edge = 0.0;
		if (rnd < 0.55) {
			float t = (d.y + 0.36) / 0.8;
			float tt = clamp(t, 0.0, 1.0);
			float w = 0.2 * pow(max(sin(3.14159 * pow(tt, 0.72)), 0.0), 0.85) * (1.0 + 0.07 * sin(t * 58.0));
			inside = smoothstep(0.0, 0.012, w - abs(d.x)) * step(0.0, t) * step(t, 1.0);
			float side = abs(fract((d.y - abs(d.x) * 0.95) * 10.0) - 0.5);
			vein = max(1.0 - smoothstep(0.003, 0.009, abs(d.x)), (1.0 - smoothstep(0.03, 0.07, side)) * 0.7);
			edge = abs(d.x) / max(w, 0.001);
		} else {
			vec2 q = vec2(d.x, d.y + 0.1);
			float ang = atan(q.x, q.y);
			float rr = length(q);
			float lobes = 0.5 + 0.5 * pow(abs(cos(ang * 2.5)), 0.55);
			float lim = 0.37 * lobes * (1.0 - 0.14 * abs(sin(ang * 12.5))) * (1.0 - 0.45 * smoothstep(2.3, 3.1, abs(ang)));
			inside = smoothstep(0.0, 0.012, lim - rr);
			vein = (1.0 - smoothstep(0.02, 0.06, abs(sin(ang * 2.5)) * rr * 3.0)) * step(abs(ang), 2.6);
			edge = rr / max(lim, 0.001);
		}
		float stalk = (1.0 - smoothstep(0.004, 0.011, abs(d.x - 0.04 * (d.y + 0.34) * step(d.y, -0.34)))) * step(-0.49, d.y) * step(d.y, -0.3);
		a = max(inside, stalk);
		float blotch = clamp(edge * 0.75 + fbm(d * 7.0 + rnd * 20.0) * 0.9 - 0.55, 0.0, 1.0);
		colr = mix(tint, tint2, blotch);
		colr = mix(colr, colr * 0.62, vein * inside);
		colr = mix(colr, tint * 0.5, stalk * (1.0 - inside)) * lit;
	} else if (sh == 9) {
		// a petal: a rounded teardrop with a notch in its tip, paler toward the tip, a crease down the middle
		float t = clamp((d.y + 0.42) / 0.84, 0.0, 1.0);
		float w = 0.27 * pow(max(sin(3.14159 * pow(max(t, 0.0), 1.35)), 0.0), 0.8);
		float top = 0.42 - 0.07 * (1.0 - smoothstep(0.0, 0.09, abs(d.x)));
		a = smoothstep(0.0, 0.014, w - abs(d.x)) * (1.0 - smoothstep(top - 0.012, top, d.y));
		colr = mix(tint3, mix(tint, tint2, smoothstep(0.3, 1.0, t)), smoothstep(0.0, 0.3, t));
		colr *= (0.9 + 0.1 * smoothstep(0.0, 0.02, abs(d.x))) * lit;
	} else if (sh == 10) {
		// A ghost: a round head on a sheet that widens down to a waving hem, two stubby arms, hollow eyes and a
		// mouth that opens and shuts, fading away toward the hem.
		vec2 q = d;
		q.x += 0.03 * sin(tm * 1.7 + q.y * 7.0 + rnd * 30.0) * (0.4 - q.y);
		float halfw = q.y > 0.13 ? 0.21 * sqrt(max(0.0, 1.0 - pow(abs((q.y - 0.13) / 0.29), 2.0))) : 0.21 + (0.13 - q.y) * 0.16;
		halfw += 0.07 * exp(-pow(abs((q.y - 0.0) / 0.055), 2.0));
		float hem = -0.37 + 0.04 * sin(q.x * 30.0 + tm * 3.0 + rnd * 20.0);
		float body = smoothstep(0.0, 0.022, halfw - abs(q.x)) * smoothstep(0.0, 0.02, q.y - hem);
		float holes = max(max(ell(q - vec2(-0.085, 0.22), vec2(0.042, 0.06)), ell(q - vec2(0.085, 0.22), vec2(0.042, 0.06))),
				ell(q - vec2(0.0, 0.09), vec2(0.04, 0.03 + 0.035 * (0.5 + 0.5 * sin(tm * 2.2 + rnd * 9.0)))));
		a = body * (0.3 + 0.7 * smoothstep(-0.4, 0.0, q.y));
		colr = mix(tint2, tint, smoothstep(1.0, 0.2, abs(q.x) / max(halfw, 0.001)) * smoothstep(-0.38, 0.1, q.y));
		colr = mix(colr, tint3, holes * 0.92);
	} else if (sh > 11) {
		vec4 o = sh == 12 ? pk_eyes(d * 2.0, act.x, act.yz, rnd, tint, tint2, tint3)
				: (sh == 13 ? pk_wings(d * 2.0, act.x, tint, tint2, tint3) : pk_halo(d * 2.0, act.x, rnd, tint, tint2, tint3));
		a = o.a;
		colr = o.rgb / max(o.a, 0.001);
	} else {
		// A tongue of flame: a teardrop whose sides lick about on noise scrolling up through it; white-hot at
		// its heart, its own colour round that, the edge colour at the fringe and the tip.
		float y = uv.y;
		float t = tm * (1.3 + 0.7 * rnd);
		float n_a = fbm(vec2(d.x * 3.2 + rnd * 17.0, y * 2.4 - t * 1.9));
		float n_b = fbm(vec2(d.x * 4.4 - rnd * 9.0, y * 3.0 - t * 2.6));
		float x = d.x * 2.0 + (n_a - 0.5) * 0.7 * y;
		float w = 0.62 * sin(3.14159 * pow(clamp(y, 0.0, 1.0), 0.55));
		float v = 1.0 - abs(x) / max(w, 0.02) - (n_b - 0.3) * 1.1 * y;
		a = smoothstep(0.0, 0.5, v) * smoothstep(0.0, 0.08, y) * (1.0 - smoothstep(0.8, 1.0, y));
		float heat = clamp(v, 0.0, 1.0) * (1.0 - 0.55 * y);
		colr = mix(tint2, tint, smoothstep(0.08, 0.4, heat));
		colr = mix(colr, tint3, smoothstep(0.5, 0.9, heat));
	}
	// Light and dark with one blend (Ted, Nov 29: "the darkening doesn't seem to work"). A glow is added to what is
	// behind it, and adding black adds nothing: a dark colour only made a fainter glow, and its `glow` then
	// multiplied it bright again. So the darker the colour, the more it covers instead (black covers outright),
	// and the less it is brightened.
	float cover = 1.0;
	if (additive > 0.5) {
		colr = max(colr, vec3(0.0));
		cover = 1.0 - smoothstep(0.12, 0.62, max(colr.r, max(colr.g, colr.b)));
	}
	float av = clamp(a, 0.0, 1.0) * alpha * fade;
	av = mix(av, min(1.0, av * 1.6), cover * additive);   // (a covering sprite needs more body than a glowing one)
	ALBEDO = colr * mix(glow, 1.0, cover * additive) * av;
	ALPHA = av * cover;
}
"""

static var _shaders := {}
static var _mats := {}
static var _meshes := {}
static var _marker_mesh: ArrayMesh
static var _marker_mat: StandardMaterial3D

const UNIFORMS := ["mode", "shape", "pattern", "radius", "height", "life", "size", "grow", "sway", "spin", "tumble", "rock", "spread",
		"rainbow", "steady", "glow", "gust", "sparks", "bursts", "alpha", "out_for", "how_often"]


static func names() -> Array:
	return KINDS.keys()


static func label(kind: String) -> String:
	return str(KINDS.get(kind, {}).get("label", kind))


# (one shader for the glowing kinds and the covering ones: its `additive` says which)
static func _shader(_add := true) -> Shader:
	if not _shaders.has(0):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER.replace("PEEPERS", Peepers.GLSL))
		_shaders[0] = sh
	return _shaders[0]


# The colours a piece asks for, by place: [first, second, third], "" where it keeps its own; [] when all are its
# own. Any colour counts, white and black too (Ted, Nov 29: white used to mean "not set", and a white first
# colour threw the other two away).
static func colors_of(p: Dictionary) -> Array:
	var out := []
	for key in ["color", "color2", "color3"]:
		var c := str(p.get(key, ""))
		out.append(c if Color.html_is_valid(c) else "")
	while not out.is_empty() and out[-1] == "":
		out.pop_back()
	return out


# The colour an effect's first, second or third (0 to 2) is as it comes: what Creative's pickers show.
static func own_color(kind: String, n: int) -> Color:
	return KINDS.get(kind, KINDS["sparkles"]).get(["a", "b", "c"][clampi(n, 0, 2)], Color.WHITE)


# Give a material a kind's colours, or the mapper's own. With one colour the others are made from it; a kind
# whose colours each have a job ("roles") keeps the jobs, the rest share the colours out among their sprites.
static func _colour(m: ShaderMaterial, d: Dictionary, colors: Array) -> void:
	var a: Color = d["a"]
	var b: Color = d["b"]
	var c: Color = d.get("c", Color.WHITE)
	var roles: bool = d.get("roles", false)
	var pickmode := 3 if roles else 0
	var has := [false, false, false]
	for n in mini(colors.size(), 3):
		has[n] = str(colors[n]) != ""
	if has[0] or has[1] or has[2]:
		if has[0]:
			a = Color(str(colors[0]))
			# the other two made from it; a dark colour stays dark (its "paler" partners are paler only as far
			# as it is bright itself: black gives black)
			var lift := clampf(a.v * 1.4, 0.0, 1.0)
			if d.get("fill", "") == "fire":
				b = Color(a.r * 0.55, a.g * 0.3, a.b * 0.35)
				c = a.lerp(Color.WHITE, 0.7 * lift)
			elif roles:
				b = a.darkened(0.32)
				c = a.lerp(Color.WHITE, 0.6 * lift)
			else:
				b = a.lerp(Color.WHITE, 0.3 * lift)
				c = a.lerp(Color.WHITE, 0.6 * lift)
		if has[1]:
			b = Color(str(colors[1]))
			if not roles:
				pickmode = 1
		if has[2]:
			c = Color(str(colors[2]))
			if not roles and has[1]:
				pickmode = 2
		m.set_shader_parameter("rainbow", 0.0)
	m.set_shader_parameter("col_a", a)
	m.set_shader_parameter("col_b", b)
	m.set_shader_parameter("col_c", c)
	m.set_shader_parameter("pickmode", pickmode)
	m.set_shader_parameter("additive", 1.0 if d.get("add", true) else 0.0)


# One material per kind and set of colours (never per-instance shader values on things Creative places: CLAUDE.md).
static func material(kind: String, colors: Variant = "", flat := false) -> ShaderMaterial:
	var list: Array = colors if colors is Array else ([] if str(colors) == "" else [str(colors)])
	var key := kind + ("|flat|" if flat else "|") + "|".join(PackedStringArray(list))
	if not _mats.has(key):
		var d: Dictionary = KINDS[kind]
		var m := ShaderMaterial.new()
		m.shader = _shader(d.get("add", true))
		for u in UNIFORMS:
			if d.has(u):
				m.set_shader_parameter(u, d[u])
		if flat:
			m.set_shader_parameter("flat_face", 1.0)
		_colour(m, d, list)
		_mats[key] = m
	return _mats[key]


# How many sprites one draws: its kind's own count, times the piece's amount, halved on Low graphics.
static func count(kind: String, amount := 1.0) -> int:
	var n := float(KINDS[kind]["n"]) * clampf(amount, MIN_AMOUNT, MAX_AMOUNT)
	if load("res://scripts/graphics.gd").quality == 0:   # (loaded here, not preloaded: map_data.gd reads this file)
		n *= 0.5
	return maxi(1, int(round(n)))


static func _multimesh(kind: String, n: int) -> MultiMesh:
	var key := "%s|%d" % [kind, n]
	if not _meshes.has(key):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		mm.mesh = quad
		mm.instance_count = n
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(kind)   # (its own numbers, never the game's: the same on every screen)
		var to = load("res://scripts/multi_fill.gd").of(mm)
		for i in n:
			to.set_instance_transform(i, Transform3D.IDENTITY)
			to.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
		to.done()
		_meshes[key] = mm
	return _meshes[key]


# The effect for a map piece. `marker`: Creative's little star and name, so it can be found and picked.
static func make(p: Dictionary, marker := false) -> Node3D:
	var kind := str(p.get("kind", "sparkles"))
	if not KINDS.has(kind):
		kind = "sparkles"
	var d: Dictionary = KINDS[kind]
	var root := Node3D.new()
	root.name = "Effect"
	root.set_meta("effect", kind)
	var big := clampf(float(p.get("scale", 1.0)), MIN_SIZE, MAX_SIZE)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Sprites"
	mmi.multimesh = _multimesh(kind, count(kind, float(p.get("amount", 1.0))))
	mmi.material_override = material(kind, colors_of(p), flat(p))
	if p.has("own_time"):   # (something that gets about: a material of its own)
		var own := mmi.material_override.duplicate() as ShaderMaterial
		own.set_shader_parameter("own_time", float(p["own_time"]))
		mmi.material_override = own
	mmi.scale = Vector3.ONE * big
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var reach := float(d["radius"]) * (2.0 if int(d["mode"]) == 5 else 1.0) + float(d.get("spread", 0.0)) + float(d["height"]) * (0.6 if int(d["mode"]) >= 7 else 0.0) + 3.0
	var tall := float(d["height"]) * (2.0 if int(d["mode"]) == 8 else 1.0) + float(d.get("spread", 0.0)) + 4.0
	mmi.custom_aabb = AABB(Vector3(-reach, -tall * 0.25 - 2.0, -reach), Vector3(reach * 2.0, tall * 1.25 + 4.0, reach * 2.0))
	if not d.get("far", false):
		mmi.visibility_range_end = 70.0 + 25.0 * big   # (small stuff isn't drawn from across the map)
		mmi.visibility_range_end_margin = 10.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	root.add_child(mmi)
	var nightly := night_only(p)
	if nightly:
		var gate := NightOnly.new()
		gate.name = "NightOnly"
		gate.sprites = mmi
		mmi.visible = Lamp.darkness >= NIGHT
		root.add_child(gate)
	if d.has("light"):
		# a fire lights what's round it (a plain lamp, no shadows; its colour is the fire's)
		var l := OmniLight3D.new()
		l.name = "Glow"
		var cols := colors_of(p)
		var lit := Color(str(cols[0])) if not cols.is_empty() and str(cols[0]) != "" else Color(1.0, 0.5, 0.08)
		l.light_color = lit.lerp(Color.WHITE, 0.25) if not cols.is_empty() and str(cols[0]) != "" else Color(1.0, 0.62, 0.28)
		l.light_energy = float(d["light"]) * clampf(lit.v * 1.5, 0.0, 1.0)   # (a black fire lights nothing)
		l.omni_range = (3.0 + 2.2 * float(d["light"])) * sqrt(big)
		l.position.y = maxf(0.3, float(d["height"]) * 0.3) * big
		l.shadow_enabled = false
		root.add_child(l)
	if marker:
		var star := MeshInstance3D.new()
		star.name = "Marker"
		star.mesh = _marker()
		star.material_override = _marker_material()
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(star)
		var tag := Label3D.new()
		tag.name = "Tag"
		tag.text = label(kind) + (" (at night)" if nightly else "")
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.fixed_size = true
		tag.pixel_size = 0.0014
		tag.font_size = 30
		tag.outline_size = 10
		tag.modulate = Color(1.0, 0.9, 1.0)
		tag.position.y = 0.4
		root.add_child(tag)
	return root


# Can this kind be set to go off only at night? (Fireworks: mode 4.)
static func has_night_only(kind: String) -> bool:
	return int(KINDS.get(kind, {}).get("mode", -1)) == 4


# Do its little things come out of one upright face? (Its "flat", for a kind that can: mode 10.)
static func flat(p: Dictionary) -> bool:
	return p.get("flat", false) == true and int(KINDS.get(str(p.get("kind", "")), {}).get("mode", -1)) == 10


# Does this piece go off only at night? (Its "night_only", for a kind that can.)
static func night_only(p: Dictionary) -> bool:
	return p.get("night_only", false) == true and has_night_only(str(p.get("kind", "")))


# Shows its effect's sprites only while it is night (Lamp.darkness >= NIGHT), looked at four times a second. Every
# screen has the same time of day (the map's time, or the day cycle from the system clock), so they agree; the sprites'
# own clock keeps running while hidden, so they come back mid-show, as everyone else's do. Only made for pieces with
# "night_only": a non-stop effect is still one MultiMesh and nothing else.
class NightOnly extends Node:
	var sprites: Node3D
	var _wait := 0.0

	func _process(delta: float) -> void:
		_wait -= delta
		if _wait > 0.0 or sprites == null:
			return
		_wait = 0.25
		var on := Lamp.darkness >= NIGHT
		if sprites.visible != on:
			sprites.visible = on


# One firework burst, once, at a place (a rocket prop going off: Ted, Nov 29). `pattern` is a place in PATTERNS;
# colours as for a piece (none: a hue of its own from `seed`). Looks only; it frees itself when it has faded.
const BURST := {"mode": 4, "shape": 0, "add": true, "n": 150, "radius": 0.0, "height": 0.0, "life": 2.8, "size": 0.6, "spread": 7.0,
		"a": Color(1.0, 1.0, 1.0), "b": Color(1.0, 1.0, 1.0), "c": Color(1.0, 1.0, 1.0), "glow": 5.0, "rainbow": 1.0}


# (`rise`: it goes up so many m first, from `at`, in the first 24% of its life: hoop_cheer.gd)
static func burst(parent: Node, at: Vector3, pattern: int, colors: Array, big := 1.0, seed := 1.0, life := 2.8, rise := 0.0) -> MultiMeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = _shader(true)
	for u in UNIFORMS:
		if BURST.has(u):
			m.set_shader_parameter(u, BURST[u])
	m.set_shader_parameter("pattern", pattern)
	m.set_shader_parameter("shape", 1 if pattern == 4 else 0)
	m.set_shader_parameter("seed_u", seed)
	m.set_shader_parameter("oneshot", 0.0)
	if rise > 0.0:
		m.set_shader_parameter("rising", 0.0)
		m.set_shader_parameter("height", rise / big)
	_colour(m, BURST, colors)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Burst"
	mmi.add_to_group("fx_burst")
	mmi.multimesh = _multimesh("burst", int(BURST["n"]))
	mmi.material_override = m
	mmi.scale = Vector3.ONE * big
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var reach := float(BURST["spread"]) * 2.5 + 3.0
	mmi.custom_aabb = AABB(Vector3.ONE * -reach, Vector3.ONE * reach * 2.0)
	parent.add_child(mmi)
	mmi.global_position = at
	var t := mmi.create_tween()
	t.tween_method(func(v: float): m.set_shader_parameter("oneshot", v), 0.0, 1.0, life)
	t.tween_callback(mmi.queue_free)
	return mmi


# Creative's marker: an eight-pointed star (two crossed four-pointed ones), small enough to sit on a table.
static func _marker() -> ArrayMesh:
	if _marker_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for turn: Basis in [Basis(), Basis(Vector3.UP, PI * 0.5), Basis(Vector3.RIGHT, PI * 0.5)]:
			for i in 8:
				var a0 := TAU * i / 8.0
				var a1 := TAU * (i + 1) / 8.0
				var r0 := 0.22 if i % 2 == 0 else 0.07
				var r1 := 0.07 if i % 2 == 0 else 0.22
				st.add_vertex(turn * Vector3.ZERO)
				st.add_vertex(turn * Vector3(cos(a0) * r0, sin(a0) * r0, 0.0))
				st.add_vertex(turn * Vector3(cos(a1) * r1, sin(a1) * r1, 0.0))
		_marker_mesh = st.commit()
	return _marker_mesh


static func _marker_material() -> StandardMaterial3D:
	if _marker_mat == null:
		_marker_mat = StandardMaterial3D.new()
		_marker_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_marker_mat.albedo_color = Color(1.0, 0.55, 1.0)
		_marker_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _marker_mat
