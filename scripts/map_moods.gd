# A light of its own for a map (map key "mood", Dec 23 2026): the colors of its sky, moon, haze and shadows, in place of the ones its time of
# day and weather have on every other map. graphics.gd asks here; main.gd and the editor hand it the key. No key = no change at all.
# A mood is made for one time of day and one weather ("any": all of them). When a round's rules set another time, or a map turns through
# day and night, the game's own light comes back; under another weather the mood keeps its colors but the sky does as that weather says.
# "look": any keys of Graphics.TIMES, and "fill_color" (the light in the shadows), "mist" (the light shafts' haze on High).
# "sky": any keys of Graphics.WEATHER. New moods go at the end. First guesses, all of them.
extends RefCounted

const MOODS := {
	# Restless Acre: a full moon over an autumn graveyard. The haze is blue-green and holds light of its own, so what stands in it is a dark
	# shape against it (not lost in black); whatever is warm comes from the lamps.
	"harvest_moon": {"time": "night", "weather": "fog",
		"look": {"sun_rot": -42.0, "sun_color": Color(0.5, 0.72, 1.0), "sun_energy": 0.85, "fill": 0.2, "fill_color": Color(0.36, 0.62, 0.8),
			"top": Color(0.012, 0.035, 0.085), "mid": Color(0.03, 0.09, 0.15), "horizon": Color(0.075, 0.19, 0.25), "ground": Color(0.03, 0.05, 0.06),
			"cloud": Color(0.1, 0.19, 0.27), "ambient": 0.95, "fog": Color(0.07, 0.165, 0.22), "exposure": 1.2, "mist": Color(0.72, 0.92, 1.0)},
		"sky": {"clouds": 0.55, "overcast": 0.12, "sun": 1.0, "fog": 4.6}},
}


static func has(name) -> bool:
	return typeof(name) == TYPE_STRING and MOODS.has(name)


# The time of day's look `t` as this mood has it.
static func look(mood: String, time: String, cycle: float, t: Dictionary) -> Dictionary:
	var m: Dictionary = MOODS.get(mood, {})
	if m.is_empty() or cycle > 0.0 or not m["time"] in [time, "any"]:
		return t
	var o := t.duplicate()
	o.merge(m["look"], true)
	return o


static func sky(mood: String, weather: String, w: Dictionary) -> Dictionary:
	var m: Dictionary = MOODS.get(mood, {})
	if m.is_empty() or not m["weather"] in [weather, "any"]:
		return w
	var o := w.duplicate()
	o.merge(m["sky"], true)
	return o
