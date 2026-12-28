# A map with a light of its own (map key "mood", Dec 23: scripts/map_moods.gd), and the "autumn" land it was made for: every mood only speaks
# of things the sky knows, the key survives checking and saving, a mood changes the light and leaves it as it was when the map goes, a round
# played at another time of day has the game's own light, and a map without one looks as it always did.
#   godot --headless --fixed-fps 60 -s res://tests/test_map_moods.gd
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const Moods = preload("res://scripts/map_moods.gd")
const Terrain = preload("res://scripts/terrain.gd")
var fails := 0
var passes := 0


func check(ok: bool, what: String) -> void:
	if ok:
		passes += 1
	else:
		fails += 1
		print("FAIL: ", what)


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var G: GDScript = load("res://scripts/graphics.gd")
	for name: String in Moods.MOODS:
		var m: Dictionary = Moods.MOODS[name]
		check(m["time"] == "any" or G.TIMES.has(m["time"]), "%s: made for a time of day there is" % name)
		check(m["weather"] == "any" or G.WEATHER.has(m["weather"]), "%s: made for a weather there is" % name)
		for k: String in m["look"]:
			# ("reach" and "bare_sun" are the sun's, not the sky's: graphics.gd _apply_look reads both, perf.gd reach() takes the first on)
			check(G.TIMES["night"].has(k) or k in ["fill_color", "mist", "shade", "sky_light", "mist_thick", "mirror", "reach", "bare_sun"], "%s: the sky knows '%s'" % [name, k])
		check(m["look"].has("shade") == m["look"].has("sky_light") and (not m["look"].has("shade") or m["look"].has("fill_color")), "%s: rooms with a light of their own say all of it" % name)
		for k: String in m["sky"]:
			check(G.WEATHER["clear"].has(k), "%s: the weather knows '%s'" % [name, k])
		var time: String = "day" if m["time"] == "any" else m["time"]
		var t: Dictionary = G.TIMES[time]
		check(Moods.look(name, time, 0.0, t) != t and Moods.look(name, time, 60.0, t) == t, "%s: its light, but not on a map that turns through day and night" % name)
	check(Moods.look("", "night", 0.0, G.TIMES["night"]) == G.TIMES["night"] and Moods.sky("", "night", 0.0, "fog", G.WEATHER["fog"]) == G.WEATHER["fog"], "no mood changes nothing")
	# the key in a map's file
	var raw := {"format": 1, "name": "M", "size": 20, "mood": "harvest_moon", "time": "night", "weather": "fog", "pieces": []}
	var c := MapData.clean(raw)
	check(c.get("mood") == "harvest_moon", "a map keeps its mood")
	check(MapData.clean(JSON.parse_string(MapData.to_text(c))).get("mood") == "harvest_moon", "...in its file too")
	for bad in ["nonsense", 7, "", null, ["harvest_moon"]]:
		raw["mood"] = bad
		check(not MapData.clean(raw).has("mood"), "...and loses one there isn't (%s)" % [bad])
	# the autumn land
	check("autumn" in Terrain.BIOMES, "there is an autumn land")
	raw = {"format": 1, "name": "A", "size": 20, "terrain": Terrain.generate("autumn", 3, 20.0), "pieces": []}
	check(MapData.clean(raw).get("terrain", {}).get("biome") == "autumn", "...and a map keeps it")
	# in the game
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.world_root == null or main.player == null:
		await process_frame
	var g: Node = main.graphics
	for name: String in Moods.MOODS:
		# (each in the time of day and the weather it is made for, against the same map without it: nap_time, Dec 25, is the first one by day)
		var time: String = Moods.MOODS[name]["time"]
		var plain := {"format": 1, "name": "P", "size": 20, "time": "night" if time == "any" else time, "weather": "fog", "pieces": []}
		if Moods.MOODS[name]["weather"] != "any":
			plain["weather"] = Moods.MOODS[name]["weather"]
		await main.load_map(MapData.clean(plain))
		var before := _light(g)
		var on := plain.duplicate()
		on["mood"] = name
		await main.load_map(MapData.clean(on))
		check(g.mood == name and _light(g) != before, "%s: the map has its light" % name)
		check(g.sun.visible == (g.sun.light_energy > 0.0), "...and no sun casts shadows there that gives no light")
		if time != "any":
			var other := "day" if time == "night" else "night"
			var own := _light(g)
			g.set_time_of_day(other)
			var there := _light(g)
			g.mood = ""
			g.set_time_of_day(other)
			check(_light(g) == there, "%s: a round by %s has that time's own light" % [name, other])
			g.mood = name
			g.set_time_of_day(time)
			check(_light(g) == own, "...and by %s its own again" % time)
		await main.load_map(MapData.clean(plain))
		check(g.mood == "" and _light(g) == before and g.sun.visible, "...the next map has none of it left")
	print("%d passed, %d failed" % [passes, fails])
	print("ALL PASSED" if fails == 0 else "FAILED")
	quit(1 if fails > 0 else 0)


# What a mood has a say in, as the world has it.
func _light(g: Node) -> Array:
	var e: Environment = g.env
	return [g.sun.light_color, g.sun.light_energy, g.sun.rotation, g.fill.light_color, g.fill.light_energy, e.ambient_light_energy, e.fog_light_color, e.fog_density, e.tonemap_exposure, e.reflected_light_source, e.volumetric_fog_density]
