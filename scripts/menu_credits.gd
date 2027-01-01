# The Credits (Dec 30): who and what is in the game, and on which terms. From Information, and from Settings > Help & version.
#   "credits"   who made it, what AI made, the recordings that ask to be named, everybody else's gifts, the engine
#   "notices"   what the engine is made of, with every license in full: Godot hands them out itself, so they are always this version's
# The recordings are read out of CREDITS.md (tools/make_credits.gd writes credits_list.gd). What is said here about AI has to say the
# same as CREDITS.md. Never on it: who a piece is for, or anything that isn't everybody's. tests/test_credits.gd looks.
extends RefCounted

const Kit = preload("res://scripts/menu_kit.gd")
const LIST := "res://scripts/credits_list.gd"   # (loaded when the page is first opened)

const MAKERS := "A free game by Broken Top Gaming. Free forever, never for profit."
const TERMS := "Copyright 2026 Broken Top Gaming (github.com/theobigdog/halos_and_horns). Code: PolyForm Noncommercial 1.0.0. Art, sound and writing: CC BY-NC-SA 4.0. Both are there in full."
const AI := [
	"Halos & Horns is made by a very small team with an AI assistant, Claude, which wrote most of the code and built most of the models, music, sound effects, maps and texts from our ideas, notes and playtests.",
	"AI models also made some surfaces (streets, stone, wood, bark), 26 paintings on the walls, parts of the drawn world map, the pictures in Box 27, the tattoos on Heaven's Road Captain, the Tutorial's two narrators, and a few laughs, yelps, roars and announcements. The pictures are by SDXL, the voices by Qwen3-TTS, and we worked on both afterwards.",
	"No real person's voice was copied, and none of the pictures is a copy of anybody's work. Nothing is made by AI while you play."]
const NAMED := "These recordings are used under the licenses beside them, which ask us to name whoever made them. All of them were cut for this game, and some were pitched, bent or mixed. Thank you!"
const GIVEN := "And these people gave theirs away for nothing (CC0 1.0 or the public domain). Nobody asked us to name them. We're glad to."
# Named in CREDITS.md without a link of their own: whole libraries, and recordings listed in assets/sfx/README.txt.
const ALSO := ["Versilian Studios", "Karoryfer Samples", "FreePats", "pallen33", "Breviceps", "IowaSpaceWizard", "mephisto_egmont", "HunteR4708", "Kacko282", "Mikes-MultiMedia",
		"kyles", "Evan_McLoud", "Sadiquecat", "bojan_t95"]
const MODELS := "Many of the props and structures, and the bodies under some of the outfits, are by Kay Lousberg (KayKit, www.kaylousberg.com), who gave them away for nothing too (CC0 1.0): Halloween, Furniture, Restaurant, Dungeon Remastered, City Builder, Medieval Hexagon, Adventurers and Skeletons."
const LETTERS := "All under the SIL Open Font License 1.1. The logo's lettering: New Rocker, by Pablo Impallari, Brenda Gallo and Rodrigo Fuenzalida. Menus: Inter, by The Inter Project Authors. The papers of Box 27: Courier Prime (The Courier Prime Project Authors), Damion (The Damion Project Authors), Gelasio (The Gelasio Project Authors, Sorkin Type), Gochi Hand (Juan Pablo del Peral), Kalam (Indian Type Foundry), La Belle Aurore (Kimberly Geswein), Macondo (John Vargas Beltr\u00e1n), Mansalva (The Mansalva Project Authors), Merienda (The Merienda Project Authors), Neucha (Jovanny Lemonad), Patrick Hand (Patrick Wagesreiter), Rokkitt (The Rokkit Project Authors) and Short Stack (Sorkin Type Co)."

var m           # menu_frame.gd
var main


func setup(frame) -> void:
	m = frame
	main = frame.main
	m.pages["credits"] = {"title": "Credits", "bg": [0, 3, 1.7, 1.0, 0.7], "lit": "LR", "make": _credits}
	m.pages["notices"] = {"title": "Inside Godot", "bg": [0, 3, 1.7, 1.0, 0.6], "make": _notices}


func _credits(ui: Control, _arg) -> void:
	var all := Kit.col(26)
	all.add_child(_part("Halos & Horns", Kit.GOLD, [MAKERS], [TERMS]))
	all.add_child(_part("What AI made", Kit.HOT, AI))
	var list: Array = load(LIST).RECORDINGS
	var sounds := _part("Real recordings", Kit.GOLD, [NAMED])
	var box: Control = sounds.get_child(0)
	box.add_child(_recordings(list))
	box.add_child(_small("On freesound.org, each under its number. The licenses: creativecommons.org/licenses/by/4.0 and creativecommons.org/licenses/by/3.0"))
	box.add_child(Kit.line())
	box.add_child(Kit.label(GIVEN, 28.0, Kit.CREAM, true))
	box.add_child(_small(", ".join(givers(list)) + "."))
	all.add_child(sounds)
	all.add_child(_part("Models and letters", Kit.HOT, [MODELS], [LETTERS]))
	var engine := _part("Godot Engine", Kit.GOLD, ["This game runs on Godot Engine (godotengine.org), and this is its license:"], Engine.get_license_text().strip_edges().replace("\r", "").split("\n\n"))
	var more := Kit.btn("What is inside Godot", m.go.bind("notices"))
	more.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	engine.get_child(0).add_child(more)
	all.add_child(engine)
	m.body(ui, Kit.scroll(all, "credits", 10.0), 200.0, 80.0, 1700.0)


# One panel: its name, what it says, and what it says in smaller letters.
func _part(name: String, color: Color, says: Array, small: Array = []) -> PanelContainer:
	var c := Kit.col(16)
	c.add_child(Kit.carved(name, 50.0, color))
	for s in says:
		c.add_child(Kit.label(s, 28.0, Kit.CREAM, true))
	for s in small:
		c.add_child(_small(s.replace("\n", " ")))
	return Kit.panel(c, "panel", Vector2(36, 26))


static func _small(words: String) -> Label:
	return Kit.label(words, 24.0, Kit.DIM, true)


# Two beside each other, or one with big letters.
func _recordings(list: Array) -> GridContainer:
	var g := Kit.grid(2 if Kit.text < 1.25 else 1, Vector2(40, 14))
	for r in list:
		if r[2].begins_with("CC BY"):
			var c := Kit.col(0)
			c.add_child(Kit.label(r[0], 25.0, Kit.CREAM, true))
			c.add_child(Kit.label("by %s \u00b7 %s \u00b7 freesound.org/s/%d" % [r[1], r[2], r[3]], 23.0, Kit.GOLD, true))
			g.add_child(Kit.fill(c))
	return g


# Everybody whose recordings are free of any condition, each once.
static func givers(list: Array) -> Array:
	var out := ALSO.duplicate()
	for r in list:
		if not r[2].begins_with("CC BY") and not r[1] in out:
			out.append(r[1])
	return out


# ---------------------------------------------------------------- what the engine is made of

static func notices() -> String:
	var out := PackedStringArray(["Godot Engine is made with the work of many others. Whose it is, and on which terms:\n"])
	for c in Engine.get_copyright_info():
		out.append("\n" + str(c["name"]))
		for p in c["parts"]:
			out.append("    \u00a9 " + "\n    \u00a9 ".join(p["copyright"]))
			out.append("    License: " + str(p["license"]))
	out.append("\n\nThe licenses in full:")
	var licenses := Engine.get_license_info()
	for k in licenses:
		out.append("\n\n%s\n\n%s" % [str(k).to_upper(), str(licenses[k]).strip_edges()])
	return "\n".join(out).replace("\r", "")


func _notices(ui: Control, _arg) -> void:
	var t := RichTextLabel.new()
	t.name = "Notices"
	t.threaded = true   # (a hundred pages of small print)
	t.focus_mode = Control.FOCUS_ALL   # (the arrow keys and Page Down move it)
	t.add_theme_font_override("normal_font", Kit.TitleArt.font(Kit.TitleArt.UI_FONT_LIGHT_PATH))
	t.add_theme_font_size_override("normal_font_size", Kit.f(23.0))
	t.add_theme_color_override("default_color", Kit.CREAM)
	t.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	t.text = notices()
	m.body(ui, Kit.panel(t, "panel", Vector2(36, 26)), 200.0, 80.0, 1700.0)
	t.grab_focus.call_deferred()
