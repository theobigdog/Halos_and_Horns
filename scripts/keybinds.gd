# Every action's key (or mouse button), rebindable, saved in the settings file.
# Esc always opens the menu and can't be rebound.
extends RefCounted

# [action, its name, default ("key:<code>" or "mouse:<button>"), whose it is ("" = both teams), when it does something
# ("" = always, "online", "practice")]. The words that explain them, and where each stands in Settings: settings_pages.gd.
const ACTIONS := [
	["move_forward", "Move forward", "key:%d" % KEY_W, "", ""],
	["move_back", "Move back", "key:%d" % KEY_S, "", ""],
	["move_left", "Move left", "key:%d" % KEY_A, "", ""],
	["move_right", "Move right", "key:%d" % KEY_D, "", ""],
	["jump", "Jump", "key:%d" % KEY_SPACE, "", ""],
	["run", "Run", "key:%d" % KEY_SHIFT, "", ""],
	["sneak", "Sneak", "key:%d" % KEY_CTRL, "", ""],
	["shoot", "Throw / become a prop", "mouse:%d" % MOUSE_BUTTON_LEFT, "", ""],
	["skill_1", "Skill 1", "key:%d" % KEY_Q, "", ""],
	["rmb", "Skill 2", "mouse:%d" % MOUSE_BUTTON_RIGHT, "", ""],
	["melee", "Melee", "key:%d" % KEY_F, "angel", ""],
	["shrine", "Swap skills", "key:%d" % KEY_G, "", ""],
	["free_look", "Look around", "key:%d" % KEY_ALT, "angel", ""],
	["minion_jump", "Make your Minion jump", "key:%d" % KEY_ALT, "demon", ""],
	["toggle_view", "First / third person", "key:%d" % KEY_T, "", ""],
	["taunt_random", "Taunt", "key:%d" % KEY_1, "", ""],
	["animate", "Open doors / animate your prop", "key:%d" % KEY_E, "", ""],
	["power", "Work a switch", "key:%d" % KEY_X, "", ""],   # (powerables: power_links.gd)
	["chat_all", "Chat to everyone", "key:%d" % KEY_ENTER, "", "online"],
	["chat_team", "Chat to your team", "key:%d" % KEY_BACKSPACE, "", "online"],
	["scoreboard", "Roster", "key:%d" % KEY_TAB, "", ""],
	["vote_yes", "Vote yes", "key:%d" % KEY_F5, "", "online"],   # (a vote to kick somebody: kick_vote_bar.gd)
	["vote_no", "Vote no", "key:%d" % KEY_F6, "", "online"],
	["switch_role", "Switch sides", "key:%d" % KEY_F2, "", "practice"],
	["restart", "Start over", "key:%d" % KEY_R, "", "practice"],
	["skip_hiding", "Skip the wait", "key:%d" % KEY_ENTER, "", "practice"],
]


static func row(action: String) -> Array:
	for a in ACTIONS:
		if a[0] == action:
			return a
	return []


# Can two actions share a key? Yes if they are never both wanted: one team's and the other's (free look and the Minion's
# jump are both on Alt), or one online and one in Practice (chat and skipping the wait are both on Enter).
static func can_share(a: String, b: String) -> bool:
	var x := row(a)
	var y := row(b)
	return a == b or [3, 4].any(func(i): return x[i] != "" and y[i] != "" and x[i] != y[i])


# The actions that have this key now and can't share it with `action`.
static func clashes(action: String, code: String) -> Array:
	if code == "":
		return []
	return ACTIONS.map(func(a): return a[0]).filter(func(o): return current(o) == code and not can_share(o, action))


static func code_for(action: String) -> String:
	var a := row(action)
	return "" if a.is_empty() else a[2]


static func make_event(code: String) -> InputEvent:
	var parts := code.split(":")
	if parts.size() != 2 or not parts[1].is_valid_int():
		return null
	if parts[0] == "mouse":
		var m := InputEventMouseButton.new()
		m.button_index = int(parts[1]) as MouseButton
		return m
	var k := InputEventKey.new()
	k.physical_keycode = int(parts[1]) as Key
	return k


# The code for a pressed key / mouse button (or "" if it can't be bound).
static func code_of(event: InputEvent) -> String:
	if event is InputEventKey:
		var kc: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		if kc == KEY_ESCAPE or kc == KEY_NONE:
			return ""
		return "key:%d" % kc
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			return "mouse:%d" % event.button_index
		return "mouse:%d" % event.button_index
	return ""


static func bind(action: String, code: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	InputMap.action_erase_events(action)
	var ev := make_event(code)
	if ev:
		InputMap.action_add_event(action, ev)


# Set up every action, using saved choices where there are any.
static func setup(saved: Dictionary) -> void:
	for a in ACTIONS:
		bind(a[0], saved.get(a[0], a[2]))
	# (Settings saved before Dec 25 can also have "taunt_signature", the second taunt key. It is nobody's now, but if that
	# was the only one of the two with a key, the one taunt key there is gets it.)
	if saved.get("taunt_random") == "" and clashes("taunt_random", str(saved.get("taunt_signature", ""))).is_empty():
		bind("taunt_random", str(saved.get("taunt_signature", "")))


static func current(action: String) -> String:
	if not InputMap.has_action(action):
		return ""
	for ev in InputMap.action_get_events(action):
		var c := code_of(ev)
		if c != "":
			return c
	return ""


# What to show for a key on screen: "Q", "Right click", "Shift"...
static func text_for(code: String) -> String:
	var parts := code.split(":")
	if parts.size() != 2:
		return "-"
	if parts[0] == "mouse":
		match int(parts[1]):
			MOUSE_BUTTON_LEFT: return "Left click"
			MOUSE_BUTTON_RIGHT: return "Right click"
			MOUSE_BUTTON_MIDDLE: return "Middle click"
			MOUSE_BUTTON_WHEEL_UP: return "Wheel up"
			MOUSE_BUTTON_WHEEL_DOWN: return "Wheel down"
			MOUSE_BUTTON_XBUTTON1: return "Mouse 4"
			MOUSE_BUTTON_XBUTTON2: return "Mouse 5"
		return "Mouse %s" % parts[1]
	var name := OS.get_keycode_string(int(parts[1]) as Key)
	return name if name != "" else "Key %s" % parts[1]


static func key_name(action: String) -> String:
	return text_for(current(action))
