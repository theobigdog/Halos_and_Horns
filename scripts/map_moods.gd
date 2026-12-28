# A light of its own for a map (map key "mood", Dec 23 2026): the colors of its sky, moon, haze and shadows, in place of the ones its time of
# day and weather have on every other map. graphics.gd asks here; main.gd and the editor hand it the key. No key = no change at all.
# A mood is made for one time of day and one weather ("any": all of them). When a round's rules set another time, or a map turns through
# day and night, the game's own light comes back; under another weather the mood keeps its colors but the sky does as that weather says.
# "look": any keys of Graphics.TIMES, and "fill_color" (the light in the shadows), "mist" (the light shafts' haze on High), "mist_thick" (how much of it, 1: as everywhere), "mirror": false (things
# don't mirror the sky: under a roof a bright one lays a gray veil over everything dark).
# "shade" with "sky_light" (0..1): the light in the shadows is this color, and only so much of the sky's: rooms under a colored sky.
# Also in "look", for a hall whose light is the sun's own: "reach", how far its shadows go at least, in meters (perf.gd's are shorter on Low and
# Medium, and past them the sun shines through a roof); "bare_sun", what is left of the sun where nothing casts a shadow (Potato).
# "sky": any keys of Graphics.WEATHER. New moods go at the end. First guesses, all of them.
extends RefCounted

const MOODS := {
	# Restless Acre: a full moon over an autumn graveyard. The haze is blue-green and holds light of its own, so what stands in it is a dark
	# shape against it (not lost in black); whatever is warm comes from the lamps.
	"harvest_moon": {"time": "night", "weather": "fog",
		"look": {"sun_rot": -42.0, "sun_color": Color(0.5, 0.72, 1.0), "sun_energy": 0.85, "fill": 0.2, "fill_color": Color(0.36, 0.62, 0.8),
			"top": Color(0.012, 0.035, 0.085), "mid": Color(0.03, 0.09, 0.15), "horizon": Color(0.075, 0.19, 0.25), "ground": Color(0.03, 0.05, 0.06),
			"cloud": Color(0.1, 0.19, 0.27), "ambient": 0.95, "fog": Color(0.07, 0.165, 0.22), "exposure": 1.2, "mist": Color(0.72, 0.92, 1.0), "stars": 0.35},
		"sky": {"clouds": 0.75, "overcast": 0.25, "sun": 1.0, "fog": 5.0}},
	# Halo Works (Dec 26): the morning shift. A low gold sun through tall arched windows; the shade between is pale and warm, never dark.
	"morning_shift": {"time": "day", "weather": "clear",
		"look": {"sun_rot": -31.0, "sun_color": Color(1.0, 0.8, 0.52), "sun_energy": 4.6, "fill": 0.12, "fill_color": Color(1.0, 0.9, 0.76),
			"top": Color(0.3, 0.52, 0.86), "mid": Color(0.62, 0.76, 0.92), "horizon": Color(1.0, 0.85, 0.64), "ground": Color(0.66, 0.56, 0.44),
			"cloud": Color(1.0, 0.95, 0.88), "ambient": 0.5, "fog": Color(0.95, 0.84, 0.68), "exposure": 1.05, "mist": Color(1.0, 0.9, 0.72), "stars": 0.0, "mirror": false, "mist_thick": 0.2},
		"sky": {"clouds": 0.4, "overcast": 0.0, "sun": 1.0, "fog": 0.12}},
	# The Undercroft: no sky at all, only fire. The shadows are a cold violet against it (it is the sky's colors that light them), and
	# there is next to no haze, whatever the time and the weather are up in the castle.
	"undercroft": {"time": "any", "weather": "any",
		"look": {"sun_rot": -62.0, "sun_color": Color(0.7, 0.75, 1.0), "sun_energy": 0.0, "fill": 0.12, "fill_color": Color(0.6, 0.64, 1.0),
			"top": Color(0.085, 0.082, 0.14), "mid": Color(0.092, 0.084, 0.135), "horizon": Color(0.1, 0.085, 0.125), "ground": Color(0.06, 0.05, 0.075),
			"cloud": Color(0.09, 0.08, 0.13), "ambient": 1.2, "fog": Color(0.045, 0.037, 0.055), "exposure": 1.1, "mist": Color(1.0, 0.85, 0.75), "stars": 0.0},
		"sky": {"clouds": 0.0, "overcast": 0.0, "sun": 0.0, "fog": 1.0}},
	# Cherub Day Care: nap time. A low honey sun comes in at the windows and lies on the floor in bars; the room it doesn't reach is lilac, never black.
	"nap_time": {"time": "day", "weather": "clear",
		"look": {"sun_rot": -29.0, "sun_color": Color(1.0, 0.83, 0.56), "sun_energy": 2.4, "fill": 0.14, "fill_color": Color(0.74, 0.66, 1.0),
			"top": Color(0.42, 0.46, 0.7), "mid": Color(0.72, 0.66, 0.78), "horizon": Color(1.0, 0.84, 0.68), "ground": Color(0.5, 0.42, 0.48),
			"cloud": Color(1.0, 0.92, 0.86), "ambient": 0.9, "fog": Color(0.86, 0.74, 0.7), "exposure": 1.07, "mist": Color(1.0, 0.86, 0.66), "stars": 0.0},
		"sky": {"clouds": 0.55, "overcast": 0.0, "sun": 1.0, "fog": 0.6}},
	# Well Done (Dec 25), all indoors too: warm air and warm shade, so what no lamp reaches is dark brown and never blue. The cold store's blue is its own lamps.
	"well_done": {"time": "any", "weather": "any",
		"look": {"sun_rot": -62.0, "sun_color": Color(1.0, 0.86, 0.7), "sun_energy": 0.0, "fill": 0.05, "fill_color": Color(1.0, 0.86, 0.74),
			"top": Color(0.15, 0.115, 0.1), "mid": Color(0.15, 0.112, 0.098), "horizon": Color(0.14, 0.1, 0.088), "ground": Color(0.095, 0.066, 0.056),
			"cloud": Color(0.13, 0.1, 0.09), "ambient": 1.55, "fog": Color(0.06, 0.042, 0.036), "exposure": 1.1, "mist": Color(1.0, 0.9, 0.82), "stars": 0.0},
		"sky": {"clouds": 0.0, "overcast": 0.0, "sun": 0.0, "fog": 1.0}},
	# Do Not Touch (Dec 25): a museum at closing time. Deep blue dusk over the glass dome; inside, what no lamp reaches is blue-gray and never black.
	"closing_time": {"time": "any", "weather": "any",
		"look": {"sun_rot": -64.0, "sun_color": Color(0.62, 0.74, 1.0), "sun_energy": 0.0, "fill": 0.06, "fill_color": Color(0.66, 0.76, 1.0),
			"top": Color(0.1, 0.17, 0.36), "mid": Color(0.2, 0.32, 0.56), "horizon": Color(0.52, 0.52, 0.66), "ground": Color(0.11, 0.11, 0.14),
			"cloud": Color(0.42, 0.46, 0.62), "ambient": 0.72, "fog": Color(0.05, 0.055, 0.075), "exposure": 1.08, "mist": Color(0.8, 0.86, 1.0), "stars": 0.35},
		"sky": {"clouds": 0.4, "overcast": 0.0, "sun": 0.0, "fog": 1.0}},
	# No Refunds (Dec 26): a violet dusk over the hellscape, orange where the sun went down. "own_sky": its colors stand over the hellscape's
	# dark red ones (graphics.gd _apply_look), which every other map with that scenery keeps.
	"funfair_dusk": {"time": "dusk", "weather": "any", "own_sky": true,
		"look": {"sun_rot": -14.0, "sun_color": Color(1.0, 0.68, 0.5), "sun_energy": 0.95, "fill": 0.32, "fill_color": Color(0.72, 0.46, 1.0),
			"top": Color(0.03, 0.007, 0.14), "mid": Color(0.54, 0.088, 0.066), "horizon": Color(1.4, 0.45, 0.05), "ground": Color(0.2, 0.09, 0.17),
			"cloud": Color(0.25, 0.04, 0.2), "ambient": 1.35, "fog": Color(0.3, 0.09, 0.2), "exposure": 1.1, "mist": Color(1.0, 0.62, 0.78), "stars": 0.25},
		"sky": {"clouds": 0.6, "overcast": 0.0, "sun": 1.0, "fog": 0.6}},
	# Take a Number (Dec 26): hell's waiting room, a quarter past two for ever. Orange over the lava outside; inside, pale and flat and a little green.
	"office_hours": {"time": "any", "weather": "any",
		"look": {"sun_rot": -50.0, "sun_color": Color(1.0, 0.62, 0.36), "sun_energy": 0.0, "fill": 0.10, "fill_color": Color(0.93, 0.97, 0.88),
			"top": Color(0.30, 0.10, 0.06), "mid": Color(0.62, 0.22, 0.09), "horizon": Color(1.0, 0.50, 0.20), "ground": Color(0.24, 0.09, 0.05),
			"cloud": Color(0.62, 0.30, 0.18), "ambient": 0.80, "shade": Color(0.75, 0.78, 0.76), "sky_light": 0.10, "fog": Color(0.42, 0.17, 0.08), "exposure": 1.04, "mist": Color(1.0, 0.72, 0.5), "stars": 0.0},
		"sky": {"clouds": 0.7, "overcast": 0.0, "sun": 0.0, "fog": 1.0}},
	# Choir Practice (Dec 26): the opera house in its break, the house lights halfway up. Candle-warm air; what no lamp reaches is a soft olive brown, never black.
	"intermission": {"time": "any", "weather": "any",
		"look": {"sun_rot": -62.0, "sun_color": Color(1.0, 0.88, 0.7), "sun_energy": 0.0, "fill": 0.07, "fill_color": Color(1.0, 0.9, 0.74),
			"top": Color(0.17, 0.145, 0.105), "mid": Color(0.17, 0.145, 0.108), "horizon": Color(0.155, 0.128, 0.094), "ground": Color(0.105, 0.085, 0.062),
			"cloud": Color(0.14, 0.12, 0.09), "ambient": 1.7, "fog": Color(0.06, 0.05, 0.036), "exposure": 1.12, "mist": Color(1.0, 0.93, 0.8), "stars": 0.0},
		"sky": {"clouds": 0.0, "overcast": 0.0, "sun": 0.0, "fog": 1.0}},
	# Lost & Found (Dec 26): a great barn at noon. The sun stands almost overhead, comes in at the round skylight and the roof lights and lies in pools
	# on the floor; what it doesn't reach is warm and dim, lit by timber and whitewash, never blue.
	"lost_noon": {"time": "any", "weather": "any",
		"look": {"sun_rot": -76.0, "sun_color": Color(1.0, 0.9, 0.7), "sun_energy": 4.6, "fill": 0.1, "fill_color": Color(1.0, 0.9, 0.76),
			"top": Color(0.5, 0.46, 0.4), "mid": Color(0.52, 0.46, 0.38), "horizon": Color(0.56, 0.47, 0.37), "ground": Color(0.42, 0.34, 0.26),
			"cloud": Color(1.0, 0.95, 0.88), "ambient": 0.6, "fog": Color(0.62, 0.54, 0.42), "exposure": 1.05, "mist": Color(1.0, 0.92, 0.76), "stars": 0.0,
			"reach": 76.0, "bare_sun": 0.2},
		"sky": {"clouds": 0.0, "overcast": 0.0, "sun": 1.0, "fog": 0.5}},
}


static func has(name) -> bool:
	return typeof(name) == TYPE_STRING and MOODS.has(name)


# Its own sky colors stand over the hellscape's too.
static func own_sky(mood: String, time: String, cycle: float) -> bool:
	var m: Dictionary = MOODS.get(mood, {})
	return not m.is_empty() and m.get("own_sky", false) and cycle <= 0.0 and m["time"] in [time, "any"]


# The time of day's look `t` as this mood has it.
static func look(mood: String, time: String, cycle: float, t: Dictionary) -> Dictionary:
	var m: Dictionary = MOODS.get(mood, {})
	if m.is_empty() or cycle > 0.0 or not m["time"] in [time, "any"]:
		return t
	var o := t.duplicate()
	o.merge(m["look"], true)
	return o


static func sky(mood: String, time: String, cycle: float, weather: String, w: Dictionary) -> Dictionary:
	var m: Dictionary = MOODS.get(mood, {})
	if m.is_empty() or cycle > 0.0 or not m["time"] in [time, "any"] or not m["weather"] in [weather, "any"]:
		return w
	var o := w.duplicate()
	o.merge(m["sky"], true)
	return o
