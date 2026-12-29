# The map pages in the menus' frame (Dec 28): "realm" (all three lands), "land" (one land's maps), "surprise" (three cards) and "next"
# (pick a map for what one is about to do). What is on them: realm_pages.gd, which isn't loaded before one of them is opened, nor is
# anything it draws with. A map's own card is a window over them.
#   main.open_maps()          from Information, the lobby's picture of the map or the paused menu: a look around
#   main.open_maps("next")    to pick one; it goes back to the page that asked
#   ask("mine", then, on)     a map to build from: "official" or "mine"; `then` gets its entry in MapData.list_maps
extends RefCounted

const LANDS := {"angel": "Holy Horizon", "amp": "Human Heartland", "demon": "Heinous Hellscape", "harbor": "Community Harbor"}
const NEXT := {"room": ["Pick the Next Map", "Next map"], "begin": ["Pick a Map", "Pick a map"], "official": ["Start From Which One?", "Official maps"], "mine": ["Which One of Yours?", "Your maps"]}
const PICKS_FOR := ["practice", "custom", "creative", "maps"]     # the pages of the main menu one comes from to pick, not to look

var m           # menu_frame.gd
var main
var _pages


func setup(frame) -> void:
	m = frame
	main = frame.main
	var p: Dictionary = m.pages
	p["realm"] = {"title": "The Map", "crumb": "Map", "sub": func(): return its().says("realm"), "shade": "none", "make": func(ui, _arg): its().realm(ui)}
	var called := func() -> String: return LANDS[_told("land")]
	p["land"] = {"title": called, "crumb": called, "sub": func(): return its().says(_told("land")), "shade": "none", "make": func(ui, k): its().one_land(ui, k)}
	p["surprise"] = {"title": "Surprise Me", "crumb": "Surprise me", "sub": func(): return its().says("surprise"), "bg": [0, 0, 1.5, 0.8, 0.6], "make": func(ui, arg): its().surprise(ui, arg)}
	p["next"] = {"title": func(): return NEXT[_told("next")["for"]][0], "crumb": func(): return NEXT[_told("next")["for"]][1], "bg": [0, 0, 1.5, 0.8, 0.8], "make": func(ui, arg): its().next(ui, arg)}


func its():
	if _pages == null:
		_pages = load("res://scripts/realm_pages.gd").new(m)
	return _pages


# What that page was opened with (the last one of it on the way here).
func _told(page: String):
	for i in range(m.stack.size() - 1, -1, -1):
		if m.stack[i][0] == page:
			return m.stack[i][1]
	return null


func open(how := "") -> void:
	if m.base == "":
		return
	if how == "" and m.base == "main" and m.stack[-1][0] in PICKS_FOR:
		how = "next"
	if how != "next" or not its().can_pick():
		m.go("realm")
	else:
		its().ask("room" if m.base == "lobby" else "begin")


func ask(which: String, then: Callable, on := "") -> void:
	its().ask(which, then, on)
