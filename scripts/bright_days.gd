# Skies a map can ask for by name (map key "sky", Dec 23 2026), in place of the game's usual lavender day: a deep blue one with real
# heaped clouds and warm sun. Only the DAY changes: at dusk and night, and as a day cycle goes there, the usual look takes over by itself.
#   gold_morning   heaven in the morning (Cloud Nine): blue overhead, cream at the horizon, low warm sun, golden edges on the clouds
#   high_noon      the tropics at noon (The Last Resort): turquoise low down, a small high sun, white clouds far out over the sea
# "shade" is the light in the shadows, "sky_light" how much of that comes from the sky itself: under a sky this blue, marble in the shade
# went blue. graphics.gd asks for the light and the weather; the clouds are the sky shader's `cumulus` (graphics.gd SKY_SHADER). Colors of the sky are
# light (linear), as TIMES has them. Every number is a first guess.
extends RefCounted

const NAMES := {"gold_morning": "Golden morning", "high_noon": "High noon (tropical)"}
const LOOKS := {
	"gold_morning": {
		"day": {"sun_rot": -40.0, "sun_color": Color(1.0, 0.86, 0.62), "sun_energy": 1.75, "fill": 0.16,
			"top": Color(0.035, 0.17, 0.62), "mid": Color(0.16, 0.43, 0.86), "horizon": Color(1.45, 1.36, 1.2), "ground": Color(1.2, 1.2, 1.16),
			"cloud": Color(1.0, 0.95, 0.86), "ambient": 0.55, "fog": Color(1.2, 1.17, 1.08), "exposure": 0.91},
		"fill": Color(0.62, 0.78, 1.0), "mist": Color(1.0, 0.95, 0.86), "cumulus": 1.0, "haze": 0.32, "saturation": 1.16,
		"sky_light": 0.5, "shade": Color(1.0, 0.86, 0.68)},
	"high_noon": {
		"day": {"sun_rot": -57.0, "sun_color": Color(1.0, 0.94, 0.8), "sun_energy": 1.8, "fill": 0.18,
			"top": Color(0.02, 0.24, 0.66), "mid": Color(0.09, 0.5, 0.82), "horizon": Color(0.56, 0.87, 0.9), "ground": Color(0.2, 0.42, 0.46),
			"cloud": Color(1.0, 0.98, 0.95), "ambient": 0.85, "fog": Color(0.6, 0.86, 0.92), "exposure": 0.93},
		"fill": Color(0.6, 0.86, 1.0), "mist": Color(1.0, 0.97, 0.9), "cumulus": 0.72, "haze": 0.35, "saturation": 1.18,
		"sky_light": 0.7, "shade": Color(1.0, 0.93, 0.8)},
}


static func has(sky: String) -> bool:
	return LOOKS.has(sky)


# How much of it shows: all by day, none from dusk on (by the time of day's own `stars`: 0 day, 0.25 dusk, 1 night).
static func share(t: Dictionary) -> float:
	return 1.0 - smoothstep(0.0, 0.25, float(t["stars"]))


# The time of day `t` as this sky has it.
static func light(sky: String, t: Dictionary) -> Dictionary:
	var k := share(t)
	if k <= 0.0:
		return t
	var o := t.duplicate()
	var day: Dictionary = LOOKS[sky]["day"]
	for key: String in day:
		o[key] = lerp(t[key], day[key], k)
	return o


# Its haze is thinner than the usual day's: the far things keep their color.
static func weather(sky: String, w: Dictionary, k: float) -> Dictionary:
	var o := w.duplicate()
	o["fog"] = lerpf(w["fog"], w["fog"] * float(LOOKS[sky]["haze"]), k)
	return o


# How much of the heaped clouds stands in the sky: as many as the weather has clouds.
static func cumulus(sky: String, weather_name: String, w: Dictionary, k: float) -> float:
	return k * float(LOOKS[sky]["cumulus"]) * (1.0 - float(w["overcast"])) * (0.6 if weather_name == "clear" else 1.0)


static func mix(sky: String, key: String, usual: Color, k: float) -> Color:
	return usual.lerp(LOOKS[sky][key], k)
