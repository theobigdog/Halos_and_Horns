# The vote for the next map (Dec 25), over the lobby while the countdown to the next round runs: three cards, how many
# votes each has, the clock. Only a picture of what the host says (map_vote.gd): it sends the cards, the counts and how it
# ended, and never who voted for what.
#   main.vote_screen = VoteScreen.open(main, hud_layer, cards, counts)     null if the cards make no sense
#   .told(counts)    .done(card, end, counts)    it is gone by itself soon after, and when a round begins or the lobby is left
# Back or Escape puts it aside, the countdown's panel brings it back (next_round.gd). While the Wardrobe, the Settings or
# anything else lies over the lobby it waits.
extends Control

const Art = preload("res://scripts/realm_art.gd")
const MapVote = preload("res://scripts/map_vote.gd")
const LEAST := Vector2(980, 620)     # everything is laid out for at least this much room; a smaller screen gets it smaller
const READY_PX := 26                 # the Ready button's letters; the other one has 15 (first guess)
const READY_PAD := Vector2(34, 11)
const CLICK_GAP := 0.25              # (the host takes no more than one every MapVote.GAP)

var main
var over := false                    # the voting is closed
var mine := -1
var aside := false
var _cards: Array = []               # RealmData.card
var _on: Array = []                  # Art.Card
var _shelf := Art.Shelf.new()
var _k := 1.0
var _full := 30.0                    # the longest the clock has been
var _click_after := 0.0
var _all: Control
var _title: Art.Words
var _sub: Label
var _clock: Control
var _says: Label
var _ready_button: Button
var _was_ready := false
var _back: Button


static func open(on_main, layer: Node, sent: Array, counts: Array) -> Control:
	var cards := MapVote.read_cards(sent)
	if cards.is_empty():
		return null
	var s := new()
	s.main = on_main
	s._cards = cards
	layer.add_child(s)
	s.told(counts)
	return s


func names() -> Array:
	return _cards.map(func(c): return c["name"])


func _ready() -> void:
	name = "VoteScreen"
	set_meta("over_menus", true)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_shelf.want(["world"], 500)
	_shelf.want(Art.frames("tall"), 400)
	_shelf.want(_cards.map(func(c): return c["pic"]).filter(func(p): return p != ""), 500)
	_all = Control.new()
	_all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_all)
	add_child(Art.Keeper.make(func(): return _all if visible else null))
	_title = Art.Words.make("Round over. Where to next?", 58)
	_all.add_child(_title)
	_sub = Art.label("Everybody gets one vote. Click a card, and click another one if you change your mind.", 18)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_all.add_child(_sub)
	_clock = Control.new()
	_clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock.draw.connect(_draw_clock)
	_all.add_child(_clock)
	for i in _cards.size():
		var c: Dictionary = _cards[i]
		var b := Art.Card.make(_shelf, c["land"], c["name"], c["under"], c["pic"])
		b.pressed.connect(pick.bind(i))
		_all.add_child(b)
		_on.append(b)
		b.flip(0.25 + 0.19 * i)
	_says = Art.label("", 19, Color("ffe6ae"), true)
	_says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_all.add_child(_says)
	_ready_button = Art.button("Ready", func(): main.next_round.press(), true, READY_PX)   # (gold and big: Ted, Jan 1, "a little bigger and more obvious")
	_ready_button.tooltip_text = "When everybody is ready the voting closes at once, and the round starts as soon as the map is there."
	Art.dress(_ready_button, true, READY_PX, READY_PAD)
	_all.add_child(_ready_button)
	_back = Art.button("Back to the lobby", put_aside)
	_back.tooltip_text = "Your vote stays. \"Vote for the next map\", under the countdown, brings this back."
	_all.add_child(_back)
	resized.connect(_fit)
	_fit()
	visibility_changed.connect(_menus_below)
	tree_exiting.connect(_menus_below.bind(true))
	visible = _wanted()
	_menus_below()


# The lobby under this has parts with a z of their own ("If you're an angel", the horns and halos of its buttons): they stood on the cards
# (Ted, Jan 1: "it shouldn't say anything about your look as a demon or angel"). All of it goes down while this is there; the menus' own
# windows (20 and up) still come over it.
const BELOW := -10

func _menus_below(gone := false) -> void:
	if is_instance_valid(main) and main.menus is CanvasItem:
		main.menus.z_index = BELOW if visible and not gone else 0


func close() -> void:
	if main.vote_screen == self:
		main.vote_screen = null
	queue_free()


func put_aside() -> void:
	aside = true
	visible = false


func come_back() -> void:
	aside = false


func _in_lobby() -> bool:
	return main.mode == "online" and main.state == main.State.LOBBY and not main.building_online


func _wanted() -> bool:
	return not aside and main.menus.at("lobby") and main.menus.shows("lobby")   # (not over another page, nor over the Wardrobe or Settings)


# ---------------------------------------------------------------- what the host says, and what we say

func told(counts: Array) -> void:
	var n := MapVote.read_counts(counts, _on.size())
	for i in n.size():
		_on[i].put_count(n[i])


# Was it taken? (Not while the card is still face down.)
func pick(i: int) -> bool:
	var t := Time.get_ticks_msec() / 1000.0
	if over or i < 0 or i >= _on.size() or i == mine or t < _click_after or main.net == null or not _on[i].face_up():
		return false
	_click_after = t + CLICK_GAP
	mine = i
	for j in _on.size():
		_on[j].mine = j == i
		_on[j].queue_redraw()
	main.net.send_vote(i)
	return true


# How it ended. After a tie, or no votes, the draw: the host picked before it began, this only makes it exciting.
func done(card: int, end: int, counts: Array) -> void:
	if over:
		return
	over = true
	told(counts)
	if card < 0 or card >= _on.size():
		close()
		return
	var n := MapVote.read_counts(counts, _on.size())
	var called: String = _cards[card]["name"]
	if end == MapVote.WON or n.is_empty():
		var got: int = n[card] if not n.is_empty() else 0
		_won(card, "%s wins with %d vote%s." % [called, got, "" if got == 1 else "s"] if got > 0 else "%s it is." % called)
		return
	_says.text = "Nobody voted. Chance picks." if end == MapVote.NOBODY else "It's a tie! Chance picks."
	var most: int = n.max()
	var tied := range(n.size()).filter(func(i): return n[i] == most)
	var steps := draw_steps(tied, card)
	var t := create_tween()
	for s in steps:
		t.tween_callback(_flash.bind(s[0]))
		t.tween_interval(s[1])
	t.tween_callback(_won.bind(card, "%s it is. Democracy, eh?" % called if end == MapVote.NOBODY else "%s wins the draw." % called))


# [which card lights up, for how long]: three times round and on to the winner, slower and slower, MapVote.DRAW seconds in all.
static func draw_steps(tied: Array, winner: int) -> Array:
	var many := tied.size() * 3 + maxi(tied.find(winner), 0) + 1
	var out := []
	var sum := 0.0
	for i in many:
		var w := 1.0 + pow(float(i) / many, 2.0) * 4.0
		sum += w
		out.append([tied[i % tied.size()], w])
	for s in out:
		s[1] *= MapVote.DRAW / sum
	return out


func _flash(i: int) -> void:
	for j in _on.size():
		_on[j].flash = j == i
		_on[j].queue_redraw()


func _won(card: int, words: String) -> void:
	_says.text = words
	for j in _on.size():
		_on[j].over("won" if j == card else "lost")
	var t := create_tween()
	t.tween_interval(MapVote.SHOW + 0.6)
	t.tween_callback(close)


# ---------------------------------------------------------------- drawing

func _process(_delta: float) -> void:
	if not _in_lobby():
		close()
		return
	var want := _wanted()
	if want != visible:
		visible = want
	if not want:
		return
	if _shelf.tick():
		queue_redraw()
		for c in _on:
			c.queue_redraw()
	var left: float = main.next_round.seconds_left()
	if left > _full:
		_full = left
	if not over:
		_says.text = "Somebody's game is still loading the map. The clock waits." if left < 0.0 else "Voting is open. It closes when the clock says %d." % MapVote.CLOSES
	var ready: Array = main.next_round.ready_names
	var me: bool = main.next_round.is_ready_now()
	_ready_button.text = "%s   (%d of %d)" % ["You're ready!" if me else "Ready", ready.size(), main.lobby_names.size()]
	if me != _was_ready:   # (ready: the gold has done its work)
		_was_ready = me
		Art.dress(_ready_button, not me, READY_PX, READY_PAD)
	_clock.queue_redraw()
	_row()


func _draw_clock() -> void:
	var r := _clock.size.x * 0.5
	var mid := Vector2(r, r)
	var left: float = main.next_round.seconds_left()
	_clock.draw_circle(mid, r, Color(0.04, 0.02, 0.05, 0.55), true, -1, true)
	_clock.draw_arc(mid, r * 0.88, 0, TAU, 64, Color(1.0, 0.886, 0.667, 0.16), r * 0.155, true)
	if left > 0.0:
		_clock.draw_arc(mid, r * 0.88, -PI / 2, -PI / 2 + TAU * clampf(left / _full, 0.0, 1.0), 64, Color("ffb14d"), r * 0.155, true)
	var px := roundi(r * 0.8)
	var words := str(ceili(left)) if left >= 0.0 else "..."
	var f := Art.TitleArt.logo_font()
	_clock.draw_string(f, Vector2(0, r + px * 0.36), words, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, px, Art.IVORY)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("120d14"))
	var t := _shelf.of("world")
	if t != null:
		Art.fill(self, t, Rect2(Vector2.ZERO, size))
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
			PackedColorArray([Color("0d0a16d4"), Color("0d0a16d4"), Color("0d0a16e8"), Color("0d0a16e8")]))


func _fit() -> void:
	_k = minf(1.0, minf(size.x / LEAST.x, size.y / LEAST.y))
	_all.scale = Vector2(_k, _k)
	_all.size = size / _k
	var w := _all.size.x
	var h := _all.size.y
	var low := h <= 800.0
	var y := 14.0 if low else maxf(26.0, h * 0.035)
	_title.put("Round over. Where to next?", roundi(clampf(w * 0.04, 32, 34 if low else 58)))
	_title.position = Vector2(roundf((w - _title.size.x) * 0.5), y)
	y += _title.size.y + (4.0 if low else 8.0)
	_sub.add_theme_font_size_override("font_size", 16 if low else 18)
	_sub.size = Vector2(minf(w - 40.0, 860.0), 0)
	_sub.position = Vector2(roundf((w - _sub.size.x) * 0.5), y)
	# (a label only knows its own height once it has been laid out)
	y += Art.TitleArt.ui_font().get_multiline_string_size(_sub.text, HORIZONTAL_ALIGNMENT_CENTER, _sub.size.x, 16 if low else 18).y + (8.0 if low else 14.0)
	var face := 70.0 if low else 104.0
	_clock.size = Vector2(face, face)
	_clock.position = Vector2(roundf((w - face) * 0.5), y)
	y += face
	var foot := (26.0 + 60.0 + 12.0) if low else (28.0 + 62.0 + 44.0)
	var k := minf(1.5, minf((h - y - foot) / (470.0 + 28.0 + 108.0), (w - 40.0) / (3.0 * 396.0)))
	lay(_on, w * 0.5, y + 108.0 * k, k)   # (the winner grows, horns and all)
	y += (108.0 + 470.0 + 28.0) * k + (4.0 if low else 18.0)
	_says.size = Vector2(w, 26)
	_says.position = Vector2(0, y)
	y += 26.0 + (6.0 if low else 14.0)
	_ready_button.position.y = y
	_row()
	queue_redraw()


func _row() -> void:
	for b in [_ready_button, _back]:
		b.size = b.get_combined_minimum_size()
	var x := roundf((_all.size.x - _ready_button.size.x - _back.size.x - 14.0) * 0.5)
	_ready_button.position.x = x
	_back.position.y = _ready_button.position.y + roundf((_ready_button.size.y - _back.size.y) * 0.5)
	_back.position.x = x + _ready_button.size.x + 14.0


# Cards side by side round `mid`, their upper edge at `y`, `k` times as big as they were drawn for.
static func lay(cards: Array, mid: float, y: float, k: float) -> void:
	var step := (Art.TALL.x + 56.0) * k
	for i in cards.size():
		cards[i].size = Art.TALL * k
		cards[i].position = Vector2(mid + (i - (cards.size() - 1) * 0.5) * step - cards[i].size.x * 0.5, y).round()
		cards[i].queue_redraw()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		put_aside()
		get_viewport().set_input_as_handled()
