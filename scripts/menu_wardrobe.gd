# The Wardrobe and the Inventory on the menus' frame, a voucher's three choices, a special voucher's one and the box for a code (Dec 28). What is on them is made
# by wardrobe.gd, owned_page.gd and voucher_panel.gd; this file puts them up, opens the windows over them, and lets go of them.
# menu_frame.gd says how a page is made.
#   - From the main menu only: in the lobby one picks a finished outfit (menu_lobby.gd), in a round the shrine has its own screen.
#   - The Wardrobe's page is made anew with the window's size. What was looked at stays, and so does the big figure (`_rest`), which
#     would take a moment to build again. It is shut when its page goes, whichever way that is: back, home, the plate, a round or a
#     lobby that opens over it. Then main.gd puts the new look on you and tells the others, once (_wardrobe_shut).
extends RefCounted

const Kit = preload("res://scripts/menu_kit.gd")
static var Wardrobe: GDScript:   # (no round needs it)
	get:
		if Wardrobe == null:
			Wardrobe = load("res://scripts/wardrobe.gd")
		return Wardrobe
const OwnedPage = preload("res://scripts/owned_page.gd")
const ChoicePage = preload("res://scripts/choice_page.gd")
const VoucherPanel = preload("res://scripts/voucher_panel.gd")
const WardrobeTiers = preload("res://scripts/wardrobe_tiers.gd")
const LookBackups = preload("res://scripts/look_backups.gd")
const CardFrame = preload("res://scripts/card_frame.gd")
const LootTable = preload("res://scripts/loot_table.gd")
const Characters = preload("res://scripts/characters.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const Progress = preload("res://scripts/progress.gd")
const Facts = preload("res://scripts/menu_facts.gd")
const OutfitThumbs = preload("res://scripts/outfit_thumbs.gd")

var m           # menu_frame.gd
var main
var shown: HBoxContainer              # the Wardrobe while its page is up, else null
var _figure: SubViewportContainer    # the big one, kept from one visit to the next
var _rest: Rest                  # ...here in between
var _team := "angel"             # what was looked at last
var _tab := Facts.SETS_TAB
var _put_on := {}                # an item to put on as the page opens (_wear)
var _kept := {}                  # what the Inventory shows (owned_page.gd's)
var _picked := ""                # the voucher's choice clicked, not kept yet
var _code_said := ""
var _spent := Callable()         # who wants to know what a special voucher went on


# Always there, never seen: the big figure's place while the Wardrobe is shut.
class Rest extends Control:
	var thumbs
	func _process(_delta: float) -> void:
		OutfitThumbs.pace(thumbs)


func setup(frame) -> void:
	m = frame
	main = frame.main
	var p: Dictionary = m.pages
	p["wardrobe"] = {"title": "Wardrobe", "crumb": "Wardrobe", "bg": [14, 4, 1.9, 0.8, 0.8], "lit": "L", "make": _wardrobe, "reads": "wardrobe"}
	p["inventory"] = {"title": "Inventory", "crumb": "Inventory", "bg": [-14, 4, 1.9, 0.8, 0.8], "lit": "R", "make": _inventory}


# (main.gd, once the pictures' maker is there)
func ready_up(thumbs) -> Control:
	_rest = Rest.new()
	_rest.name = "WardrobeRest"
	_rest.thumbs = thumbs
	_rest.visible = false
	_rest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return _rest


# ---------------------------------------------------------------- the Wardrobe

func _wardrobe(ui: Control, _arg) -> void:
	if shown == null:
		main._wardrobe_opened()
	var w: HBoxContainer = Wardrobe.new()
	w.main = main
	w.thumbs = main.outfit_thumbs
	w.team = _team
	w.tab = _tab
	w.room = Vector2(minf(m.wide() - 120.0, 2040.0), m.high() - 270.0)
	w.asks = _asked
	if is_instance_valid(_figure):
		if _figure.get_parent() != null:
			_figure.get_parent().remove_child(_figure)
		w.figure = _figure
	w.moved.connect(func():
		_team = w.team
		_tab = w.tab
		m.pages["wardrobe"]["lit"] = "L" if _team == "angel" else "R"
		m._lamp(""))
	w.tree_exiting.connect(_gone.bind(w))
	shown = w
	m.body(ui, w, 190.0, 80.0)
	_figure = w.figure
	w.open(main.outfits, main.wardrobe_presets)
	if not _put_on.is_empty():
		var it := _put_on
		_put_on = {}
		w._pick(_slot_of(it), it["value"])


# Its page goes: made anew, or left for good.
func _gone(w: HBoxContainer) -> void:
	if is_instance_valid(_rest) and _rest.is_inside_tree() and is_instance_valid(_figure):   # (not when the whole game goes)
		if _figure.get_parent() != null:
			_figure.get_parent().remove_child(_figure)
		_rest.add_child(_figure)
	if w != shown or m.at("wardrobe"):
		return
	shown = null
	w.leave()
	main._wardrobe_shut()


func _asked(what: String) -> void:
	match what:
		"save": _save_look()
		"look": _about_look()
		"more": m.window("More", _more, 1000.0)
		"restore": m.window("Bring Back Older Looks", _restore, 900.0)
		"code": code()


func _save_look() -> void:
	if shown.is_saved():
		shown.ask_about(shown.worn_look())
		return
	m.window("Save This Look", func(box: VBoxContainer):
		if shown == null:
			return
		var says := Kit.label("Give it a name, if you like. It needs none.", 28.0, Kit.CREAM, true)
		says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(says)
		var typed := [null]
		var keep := func():
			var called: String = typed[0].text
			m._drop_top()
			shown._save_preset(called)
		typed[0] = Kit.field("", "No name", func(_t): keep.call())
		typed[0].name = "LookName"
		typed[0].max_length = 26
		typed[0].alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(typed[0])
		_type_in.call_deferred(typed[0])
		var line := Kit.row(34)
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_child(Kit.btn("Save it", keep, "go"))
		line.add_child(Kit.btn("Never mind", m.shut))
		box.add_child(line))


# One saved look: which one (its picture: it may have no name), what it is called, and away with it.
func _about_look() -> void:
	m.window("This Look", func(box: VBoxContainer):
		if shown == null:
			return
		var look: Dictionary = shown.about
		var o: Dictionary = shown._saved(look, look["team"])
		var line := Kit.row(34)
		box.add_child(line)
		line.add_child(_look_picture(look["team"], o))
		var side := Kit.col(24)
		side.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_child(Kit.fill(side))
		side.add_child(Kit.label("Its name, if you want it to have one:", 28.0, Kit.CREAM, true))
		var typed := [null]
		typed[0] = Kit.field(LookBackups.called(look), "No name", func(to):
			m._drop_top()
			shown.name_look(look, to))
		typed[0].name = "LookName"
		typed[0].max_length = 26
		typed[0].select_all_on_focus = true
		side.add_child(typed[0])
		_type_in.call_deferred(typed[0])
		box.add_child(m.answers([["Keep the name", func(): shown.name_look(look, typed[0].text), "go"], ["Delete this look", _sure.bind(look), "hl"], ["Never mind"]])), 980.0)


# Before a saved look goes: which one it is, by its picture and its name. Esc and "Keep it" leave it alone.
func _sure(look: Dictionary) -> void:
	m.window("Delete This Look?", func(box: VBoxContainer):
		if shown == null:
			return
		var p := _look_picture(look["team"], shown._saved(look, look["team"]))
		p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(p)
		var called := LookBackups.called(look)
		for words in [["\"%s\"" % called if called != "" else "This one has no name.", 34.0, Kit.GOLD], ["Are you sure? It goes from your saved looks, the lobby and the shrine.", 28.0, Kit.CREAM]]:
			var l := Kit.label(words[0], words[1], words[2], true)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(l)
		var foot: Control = m.answers([["Keep it", Callable(), "go"], ["Yes, delete it", func(): shown.delete_look(look), "hl"]])
		foot.name = "Foot"
		box.add_child(foot), 840.0, "hl")


func _look_picture(team: String, o: Dictionary) -> Control:
	var p := Kit.picture(null, Vector2(250, 330))
	p.name = "LookPicture"
	if not Kit.plain:
		var all = main.outfit_thumbs
		p.texture = all.texture(team, o, "body")
		var k: String = all.key(team, o, "body")
		var keep: WeakRef = weakref(p)
		all.made.connect(func(which, t):
			if which == k and keep.get_ref() != null:
				keep.get_ref().texture = t)
	return p


func _type_in(e: LineEdit) -> void:
	if is_instance_valid(e) and e.is_inside_tree():
		e.grab_focus()


func _more(box: VBoxContainer) -> void:
	if shown != null:
		shown.more(box, m.again)
	box.add_child(m.answers([["Done"]]))


func _restore(box: VBoxContainer) -> void:
	var all := LookBackups.list()
	if all.is_empty() or shown == null:
		box.add_child(Kit.label("There are none yet. The first is made the day you save a look.", 28.0, Kit.CREAM, true))
	else:
		box.add_child(Kit.label("They come back beside the looks you have. Nothing of yours is replaced.", 26.0, Kit.DIM, true))
	for b in (all if shown != null else []):
		var have: int = LookBackups.restore(b["path"], shown.presets)[1]
		var back := Kit.btn("Bring back", func():
			shown.restore_backup(b["path"])
			m.again())
		back.disabled = have == 0
		box.add_child(Kit.setting(_day(b["day"]), "%d look%s, %s" % [b["count"], "" if b["count"] == 1 else "s", "all of them here now" if have == 0 else "%d not here" % have], back))
	box.add_child(m.answers([["Done"]]))


# "2026-12-14" -> "December 14"
static func _day(d: String) -> String:
	const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
	var n := int(d.get_slice("-", 1))
	return "%s %d" % [MONTHS[n - 1], int(d.get_slice("-", 2))] if n >= 1 and n <= 12 else d


# ---------------------------------------------------------------- the Inventory

func _inventory(ui: Control, _arg) -> void:
	var page := OwnedPage.new(Vector2(minf(m.wide() - 120.0, 2040.0), m.high() - 270.0), _kept)
	page.voucher = voucher
	page.special = special
	if m.base == "main":
		page.wear = _wear
	m.body(ui, page, 190.0, 80.0)
	page._say()   # (it knows now whether things can be put on from here)


# The slot whose card puts this item on (a whole body: any of its three).
static func _slot_of(it: Dictionary) -> String:
	return "head" if it["kind"] == "body" else str(it["kind"])


# Puts something of yours on, and shows it in the Wardrobe. (Main menu only.)
func _wear(it: Dictionary) -> void:
	var slot := _slot_of(it)
	var on := Characters.with_body(main.outfits[it["role"]], slot, str(it["value"]), it["role"])
	if Unlocks.card_locked(it["role"], slot, it["value"], on):
		m.say("That is for another body, and the rest of its outfit isn't yours yet.")
		return
	_team = it["role"]
	for t in Wardrobe.SLOTS.size():
		if Wardrobe.SLOTS[t][0] == slot:
			_tab = t
	_put_on = it
	m.go("wardrobe")


# ---------------------------------------------------------------- vouchers and codes

# The three things a voucher lets you pick from. (The strip after a round has a button for it as well: over the game, if no menu is up.)
func voucher() -> void:
	if m.base == "":
		m.open("esc")
	_picked = ""
	m.window("Pick one, and keep it", _voucher, 1240.0)


func _voucher(box: VBoxContainer) -> void:
	Unlocks.ensure_started()
	var d := Progress.data()
	var offer := Unlocks.voucher_offer()
	if int(d["vouchers"]) <= 0 or offer.is_empty():
		var none := Kit.label("Nothing to offer right now. Your voucher keeps for whatever comes next." if int(d["vouchers"]) > 0
				else "No voucher right now: the next one comes with level %d." % (int(d["level"]) + 1), 28.0, Kit.CREAM, true)
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(none)
		box.add_child(m.answers([["Done"]]))
		return
	var line := Kit.row(30)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var room := MarginContainer.new()   # (the halo of the one pointed at)
	room.add_theme_constant_override("margin_top", roundi(Kit.r(30)))
	room.add_child(line)
	box.add_child(room)
	var keep := Kit.btn("Click one of the three", _keep)
	keep.name = "Keep"
	keep.disabled = true
	keep.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	keep.custom_minimum_size = Vector2(Kit.r(420), Kit.r(70))
	var cards := []
	var light := func():
		for c in cards:
			c.set_pressed_no_signal(c.get_meta("id") == _picked)
			c.choose(c.button_pressed)
			if c.button_pressed:
				keep.disabled = false
				keep.text = "Keep %s" % c.get_meta("label")
				# (Ted, Dec 19: "it isn't clear that you need to click the 'keep' button... Make it highlight when you need to confirm your choice")
				if not keep.has_meta("glow"):
					keep.set_meta("glow", true)
					Kit.dress(keep, "go", 14.0, Vector2(26, 9), 30.0)
					Kit.glow(keep)
	for it in offer:
		var c := VoucherPanel.choice_card(it)
		c.set_meta("id", it["id"])
		c.set_meta("label", VoucherPanel.named(it))
		c.pressed.connect(func():
			_picked = it["id"]
			light.call())
		line.add_child(c)
		cards.append(c)
	light.call()
	var says := Kit.label(("" if int(d["vouchers"]) == 1 else "You have %d vouchers. " % int(d["vouchers"]))
			+ "Nothing disappears if you wait: the same three stay until you choose.", 26.0, Kit.DIM, true)
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(says)
	box.add_child(keep)


func _keep() -> void:
	var it := Unlocks.item(_picked)
	if it.is_empty() or not Unlocks.pick(_picked):
		return
	_picked = ""
	m._drop_top()
	_mine_changed()
	m.window(it["label"], _won.bind(it), 760.0)


# The special voucher (progress.gd give_choice; Box 27's first stamp earns one): any single piece you don't own yet. With none to spend it
# is the ordinary one. `spent` gets the id of what it went on.
func special(spent := Callable()) -> void:
	if Progress.choices_left() == 0:
		voucher()
		return
	if m.base == "":
		m.open("esc")
	_spent = spent
	m.window("Special Voucher", _special, 1700.0)


func _special(box: VBoxContainer) -> void:
	Unlocks.ensure_started()
	if ChoicePage.all_owned():
		for words in [["You already own every single piece there is. Show-off.", 30.0, Kit.GOLD], ["Your voucher keeps until there is something new to spend it on.", 26.0, Kit.CREAM]]:
			var l := Kit.label(words[0], words[1], words[2], true)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(l)
		box.add_child(m.answers([["Fair enough"]]))
		return
	# (the window's own height, without its title and what is around the page: menu_frame.gd _make_window)
	var page := ChoicePage.new(Vector2(minf(m.wide() - 160.0, 1700.0) - 26.0, m.high() - 220.0 - 38.0), _keep_special)
	box.add_child(page)
	box.add_child(page.foot)


func _keep_special(id: String) -> void:
	if not Unlocks.pick_choice(id):
		return
	var it := Unlocks.item(id)
	m._drop_top()
	_mine_changed()
	m.window(it["label"], _won.bind(it, true), 760.0)
	if _spent.is_valid():
		_spent.call(id)


# It's yours. `chosen`: by a special voucher.
func _won(box: VBoxContainer, it: Dictionary, chosen := false) -> void:
	var card := Kit.Btn.new()   # (a frame for its picture: the live ones need a card round them)
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size = Vector2(Kit.r(400), Kit.r(440))
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	WardrobeTiers.dress(card, LootTable.tier_of(str(it["id"])))
	WardrobeTiers.shade(card)
	var pic := VoucherPanel.picture_rect(it, card)
	card.add_child(pic)
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, roundi(Kit.r(12)))
	CardFrame.behind(card, pic)
	box.add_child(card)
	var what := Kit.label(VoucherPanel.kind_text(it), 26.0, Kit.DIM)   # (the window's title is only its name)
	what.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(what)
	var n := Unlocks.copies(str(it["id"]))
	var line := Kit.row(16)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(WardrobeTiers.pill(LootTable.tier_of(str(it["id"]))))
	line.add_child(Kit.label("It's yours." if n == 1 else "That makes %d of them." % n, 28.0))
	box.add_child(line)
	var body := Unlocks.waits_for_body(it) if chosen else ""
	if body != "":
		var says := Kit.label("It can go on once you own a whole outfit for %s." % Characters.body_label(body), 26.0, Kit.DIM, true)
		says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(says)
	var can := []
	if m.base == "main" and body == "" and not m.at("box27"):   # (from the desk one doesn't leave for the Wardrobe)
		can.append(["Wear it now", _wear.bind(it), "go"])
	if chosen and Progress.choices_left() > 0:
		can.append(["Another special voucher", special.bind(_spent)])
	elif not chosen and int(Progress.data()["vouchers"]) > 0:
		can.append(["Use the next voucher", voucher])
	can.append(["Lovely" if chosen and can.is_empty() else "Later" if m.base == "main" else "Done"])
	box.add_child(m.answers(can))


# Something new is yours: whatever page is up shows it.
func _mine_changed() -> void:
	if shown != null:
		shown._fill_tab()
	elif m.at("inventory"):
		m.redraw()
	m.refresh()


# A tester's code (Unlocks.redeem_code).
func code() -> void:
	_code_said = ""
	m.window("Got a code?", _code, 900.0)


func _code(box: VBoxContainer) -> void:
	var says := Kit.label("Paste it here to unlock what it holds.", 28.0, Kit.CREAM, true)
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(says)
	var said := Kit.label(_code_said, 26.0, Kit.GOLD, true)
	said.name = "CodeSaid"
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var typed := [null]
	var redeem := func():
		var r := Unlocks.redeem_code(typed[0].text)
		_code_said = r[1]
		said.text = r[1]
		if r[0]:
			typed[0].text = ""
			_mine_changed()
	typed[0] = Kit.field("", "Your code", func(_t): redeem.call())
	typed[0].name = "RewardCode"
	box.add_child(typed[0])
	_type_in.call_deferred(typed[0])
	box.add_child(said)
	var line := Kit.row(34)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(Kit.btn("Redeem it", redeem, "go"))
	line.add_child(Kit.btn("Done", m.shut))
	box.add_child(line)
