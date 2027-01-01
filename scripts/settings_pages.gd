# What is in Settings & Controls (menu_settings.gd draws it): the pages, their rows and every word on them.
# A row is one of:
#   {"set": id, "name", "says", "kind"}   a setting. main.gd's setting(id) and set_setting(id, value) read and change it.
#        "choice"   "of": [[label, value, what it means], ...]  (more than five of them: one by one, with - and +)
#        "slider"   "from", "to", "step", and "shown": how its number is written ("%": 1.0 is 100%; "pt": 22 pt)
#        "switch"   on or off
#        "folder"   a folder on this PC
#   {"key": action, "name", "says"}       a key of keybinds.gd (an action may stand on more than one page)
#   {"fixed": "Esc", "name", "says"}      a key that can't be changed
#   {"head": text}, {"words": text}       a heading, a few words
#   {"sample": "text" / "chat"}           writing in the size that was picked
#   {"list": [[heading, [[key, what it does], ...]], ...]}   keys that are only there to be read
#   {"help": "report" / "version" / "credits"}   those three of the last page
# A new key needs a line in keybinds.gd ACTIONS and a row here; a new setting a row here, its default in `default_of`, and its
# line in main.gd's setting, set_setting, _load_settings and _save_settings. tests/test_settings.gd fails without.
extends RefCounted

const Perf = preload("res://scripts/perf.gd")

# id -> its name, what it is about (on pointing at the name), its rows; in the order of the list
const PAGES := {
	"graphics": {"name": "Graphics", "says": "How good the game looks, and how fast it runs.", "rows": [
		{"set": "graphics", "name": "Quality", "kind": "choice", "says": "", "of": [
			["Potato", 0, "For old laptops: the fastest, without sun shadows or glow."],
			["Low", 1, "Fast: simple shadows and plain lighting."],
			["Medium", 2, "Soft shadows and richer lighting. Right for most gaming PCs."],
			["High", 3, "The best shadows and lighting there is. For a strong graphics card."]]},
		{"set": "render_scale", "name": "Render scale", "kind": "choice", "says": "How sharply the 3D world is drawn. Lower is faster and a little softer; menus and writing stay sharp.", "of": [
			["50%", 0.5, ""], ["67%", 0.67, ""], ["75%", 0.75, ""], ["85%", 0.85, ""], ["100%", 1.0, ""]]},
		{"set": "fullscreen", "name": "Full screen", "kind": "switch", "says": "Fill the whole monitor, without a window's frame round the game."},
		{"set": "show_fps", "name": "Show FPS", "kind": "switch", "says": "Frames per second in the top left corner, with how much is being drawn. Handy for finding what slows the game down."},
		{"set": "soft_flashes", "name": "Softer flashes", "kind": "switch", "says": "Explosions and neon stay calm, and Blinding Powder turns the screen a soft gray instead of white. It blinds you just as much, for just as long."},
	]},
	"sound": {"name": "Sound", "says": "How loud everything is. All the way left is off.", "rows": [
		{"set": "music", "name": "Music", "kind": "slider", "from": 0.0, "to": 1.0, "step": 0.01, "shown": "%", "says": "The songs in the menus and during a round."},
		{"set": "sound", "name": "Sound effects", "kind": "slider", "from": 0.0, "to": 1.0, "step": 0.01, "shown": "%", "says": "Everything else you hear: blessings, skills, taunts, doors, and the Tutorial's voice."},
		{"set": "tutorial_voice", "name": "Tutorial voice", "kind": "switch", "says": "Someone reads the Tutorial's cards out loud."},
	]},
	"text": {"name": "Text size", "says": "Make the writing easier to read.", "rows": [
		{"set": "ui_scale", "name": "Menus and writing", "kind": "choice", "says": "Every menu, button and message, in Creative too. Ctrl with + or - changes it anywhere, Ctrl with 0 puts it back.", "of": [
			["80%", 0.8, ""], ["90%", 0.9, ""], ["100%", 1.0, ""], ["115%", 1.15, ""], ["130%", 1.3, ""], ["150%", 1.5, ""], ["175%", 1.75, ""], ["200%", 2.0, ""], ["250%", 2.5, ""]]},
		{"sample": "text"},
		{"set": "chat_size", "name": "Chat", "kind": "slider", "from": 12.0, "to": 40.0, "step": 1.0, "shown": "pt", "says": "How big chat lines are, on top of the size above."},
		{"sample": "chat"},
	]},
	"moving": {"name": "Moving & looking", "says": "The same for both teams.", "rows": [
		{"head": "Mouse"},
		{"set": "mouse_speed", "name": "Mouse speed", "kind": "slider", "from": 0.1, "to": 3.0, "step": 0.05, "shown": "%", "says": "How far you turn when you move the mouse. In Creative too."},
		{"set": "invert_look", "name": "Flip up and down", "kind": "switch", "says": "Push the mouse away to look down, as in a plane."},
		{"head": "Keys"},
		{"key": "move_forward", "name": "Move forward", "says": ""},
		{"key": "move_back", "name": "Move back", "says": ""},
		{"key": "move_left", "name": "Move left", "says": ""},
		{"key": "move_right", "name": "Move right", "says": ""},
		{"key": "jump", "name": "Jump", "says": ""},
		{"key": "run", "name": "Run", "says": "Hold it to run."},
		{"key": "sneak", "name": "Sneak", "says": "Hold it to creep along, crouched."},
		{"key": "toggle_view", "name": "First / third person", "says": "See through your own eyes, or from behind."},
	]},
	"angel": {"name": "Playing an angel", "says": "What your hands do while you exorcise.", "rows": [
		{"key": "shoot", "name": "Throw a blessing", "says": "Throws what you hold at whatever you aim at."},
		{"key": "skill_1", "name": "Skill 1", "says": "The first of the two skills you picked."},
		{"key": "rmb", "name": "Skill 2", "says": "The second."},
		{"key": "melee", "name": "Melee", "says": "Hit whatever is right in front of you."},
		{"key": "free_look", "name": "Look around", "says": "Hold it to look round, yourself included, without turning. You can't aim meanwhile."},
	]},
	"demon": {"name": "Playing a demon", "says": "What your claws do while you hide.", "rows": [
		{"key": "shoot", "name": "Become a prop", "says": "Turns you into the prop you aim at. As a prop, hold it to be a demon again."},
		{"key": "skill_1", "name": "Skill 1", "says": "The first of the two skills you picked. To fly, hold it."},
		{"key": "rmb", "name": "Skill 2", "says": "The second. To fly, hold it."},
		{"key": "animate", "name": "Animate your prop", "says": "Some props do something: light a candle, pop a cork, ring a bell."},
		{"key": "run", "name": "Turn your prop", "says": "Hold it and move the mouse, and your prop turns along."},
		{"key": "minion_jump", "name": "Make your Minion jump", "says": "While you have one out."},
	]},
	"both": {"name": "Both teams", "says": "Doors, taunts and the menu.", "rows": [
		{"key": "taunt_random", "name": "Taunt", "says": "One of your team's taunts, another one every time."},
		{"key": "animate", "name": "Open or shut a door", "says": "Stand close and look at it. Gates and beach umbrellas too."},
		{"key": "power", "name": "Work a switch", "says": "Pull the lever, push the button or turn the wheel you are looking at."},
		{"key": "shrine", "name": "Swap skills", "says": "At the shrine, or while an angel waits: other skills, another outfit."},
		{"key": "scoreboard", "name": "Roster", "says": "Hold it to see who is playing on which team."},
		{"fixed": "Esc", "name": "Menu", "says": "Settings, leaving, and closing whatever is open. Always this key."},
		{"head": "Practice only"},
		{"key": "switch_role", "name": "Switch sides", "says": "Play on as the other team."},
		{"key": "restart", "name": "Start over", "says": "A new round at once."},
		{"key": "skip_hiding", "name": "Skip the wait", "says": "Testing a map from Creative: begin the exorcism without waiting."},
	]},
	"online": {"name": "Talking & voting", "says": "Online, the same for both teams.", "rows": [
		{"key": "chat_all", "name": "Chat to everyone", "says": "Type, then press Enter to send it."},
		{"key": "chat_team", "name": "Chat to your team", "says": "Only your own team reads it."},
		{"key": "vote_yes", "name": "Vote yes", "says": "While the host is away, the players can vote on kicking somebody: they go."},
		{"key": "vote_no", "name": "Vote no", "says": "The same vote: they stay."},
	]},
	"creative": {"name": "Creative", "says": "Building maps.", "rows": [
		{"set": "shared_maps", "name": "Shared maps folder", "kind": "folder", "says": "A folder that OneDrive, Dropbox or Google Drive keeps the same on your friends' PCs. Its maps show up next to yours."},
		{"words": "These keys can't be changed."},
		{"list": [
			["Getting around", [["Right mouse", "hold it to look around"], ["W A S D", "fly"], ["Space", "up"], ["Ctrl", "down (with right mouse)"],
				["Shift", "faster"], ["Shift + wheel", "flying speed, while flying"], ["Wheel", "closer, farther"], ["F", "fly to what's selected"]]],
			["Placing", [["Click", "place it, or select it"], ["Shift + click", "place several"], ["Page Up / Down", "higher, lower"], ["Shift + wheel", "turn it"],
				["Alt + wheel", "bigger, smaller"], ["Ctrl + wheel", "another look"], ["Esc", "let go of it"]]],
			["Selecting", [["Ctrl + click", "select more than one"], ["Ctrl + G", "group"], ["Ctrl + Shift + G", "ungroup"], ["Alt + click", "one piece of a group"],
				["K", "lock or unlock"], ["Del", "remove"]]],
			["Linking and powering", [["Ctrl + L", "link a switch to what it powers"], ["Ctrl + Shift + L", "unlink"]]],
			["Changing", [["G", "move"], ["R", "rotate"], ["T", "resize"], ["V", "make it longer"], ["C", "its corners"], ["X  Y  Z", "one direction only"],
				["L", "its own directions"], ["Shift or Alt", "hold: no snapping"], ["Enter", "done"]]],
			["Nudging", [["Arrows", "a step"], ["Alt + arrows", "1 cm"], ["Shift + arrows", "up to the next piece"]]],
			["Copying and saving", [["Ctrl + D", "duplicate"], ["Ctrl + C / V", "copy, paste"], ["Ctrl + Z / Y", "undo, redo"], ["Ctrl + S", "save"]]],
		]},
	]},
	"help": {"name": "Help & version", "says": "When something goes wrong, and what is new.", "rows": [
		{"help": "report", "name": "Save a report", "says": "One file with your PC, the frame rate and the logs, for when something goes wrong."},
		{"help": "version"},
		{"help": "credits", "name": "Credits", "says": "Who made this game, what AI made of it, and whose recordings, letters and engine are in it."},
	]},
}


static func ids() -> Array:
	return PAGES.keys()


static func rows(page: String) -> Array:
	return PAGES[page]["rows"]


# The other names an action goes by on other pages ("Throw a blessing" is "Become a prop" on the demons').
static func other_names(action: String, page: String, but: String) -> Array:
	var out := []
	for id in ids():
		for r in rows(id):
			if id != page and r.get("key", "") == action and r["name"] != but and not r["name"] in out:
				out.append(r["name"])
	return out


static func shared(action: String) -> bool:
	return ids().filter(func(id): return rows(id).any(func(r): return r.get("key", "") == action)).size() > 1


# How loud a first start is, on the two sliders (Dec 28: it was 0.6 and 1.0, and the title came in as loud as a finished record, 15 to 20 dB
# over most sounds of a round). By the squared curve (main._apply_volumes) that is 12 dB less music and 9 dB less of the rest. Whoever
# has a settings file has both numbers in it, and keeps them.
const MUSIC := 0.3
const SOUND := 0.6


# What a setting is before anyone touches it. (Graphics: what the game would pick for this PC.)
static func default_of(id: String) -> Variant:
	match id:
		"graphics": return Perf.suits()["preset"]
		"render_scale": return Perf.suits()["scale"]
		"music": return MUSIC
		"sound": return SOUND
		"ui_scale", "mouse_speed": return 1.0
		"chat_size": return 22
		"tutorial_voice": return true
		"fullscreen", "show_fps", "invert_look", "soft_flashes": return false
	return null   # (the shared folder: it is never put back by itself)


static func same(a: Variant, b: Variant) -> bool:
	return absf(float(a) - float(b)) < 0.004 if (a is float or b is float) else a == b


static func written(row: Dictionary, value: float) -> String:
	if row["shown"] == "%":
		return "Off" if value < 0.005 else "%d%%" % roundi(value * 100.0)
	return "%d pt" % roundi(value)
