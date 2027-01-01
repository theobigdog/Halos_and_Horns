# "Team ahead" (Dec 13; Drew's idea, Ted approved): from halfway through the hunt the game works out which team is
# ahead, tints the sky a little toward it, and quietly helps the team that's behind (more helps the further behind).
#
# The host (or the practice game) decides; joined games only show what the host sent. What goes out is one number
# (the lean) plus the helps' names and the team they're for: nothing about any one player, so nothing that could give
# a disguised demon away. The lean is in [-1, 1]: +1 the angels well ahead (catching faster than expected for the team
# sizes and the time gone), -1 the demons well ahead. Untimed hunts (a Creative test) never lean.
#
# Every number here is a first guess. Custom rules (General tab, "Team ahead") switch it off, cap the helps, scale
# them, or keep the sky as it is.
# (No class_name: use it through `const TeamLean = preload("res://scripts/team_lean.gd")`.)
extends RefCounted

const GameRules = preload("res://scripts/game_rules.gd")

const START_AT := 0.5             # share of the hunt gone before anything leans (before: lean 0, no helps)
const EXPECT_BY_END := 0.6        # share of the starting demons an even angel team catches by time's up
const EVEN_RATIO := 0.5           # angels per demon at the start that counts as even (about one angel per three players)
const RATIO_MIN := 0.6            # how far the team sizes can move that expectation (by the square root of the ratio)
const RATIO_MAX := 1.5
const SPAN := 0.35                # this far ahead of (or behind) the expected share of catches is a full lean...
const SMALL_SPAN := 0.5           # ...but never less than half a demon's worth (small games move in whole demons)
const DAMAGE_CREDIT := 0.5        # online: a demon worn down to nothing counts as this much of a catch
const SMOOTH := 20.0              # seconds: the lean eases toward the score this slowly
const HELP_AT := [0.25, 0.5, 0.75]   # |lean| past each mark: one more help for the team behind
const HELP_HYSTERESIS := 0.06     # a help goes again only once |lean| drops this far under its mark (no flip-flopping)
const SHOW_AHEAD := 0.15          # |lean| from which the HUD says who's ahead
const SEND_EVERY := 12.0          # host: the lean goes out at most this often (a few times a minute)...
const SEND_SOONEST := 3.0         # ...but a change of helps goes out once at least this long has passed
const GRACE := 15.0               # host checks keep allowing a help this long after it went (packets on their way)
const COOLDOWN_FLOOR := 0.5       # a cooldown help never takes more than half off, whatever the strength rule says
const HUD_FADE := 1.0             # the HUD line fades in and out at this much alpha a second (no blinking)

# id -> [name, team ("" both), size (x1 strength), what it does (%d: the size in percent)]
const HELPS := {
	"stamina": ["Second Wind", "", 0.10, "+%d%% running stamina refill"],
	"cooldown": ["Swift Skills", "", 0.10, "%d%% shorter skill cooldowns"],
	"speed": ["Fleet Feet", "", 0.05, "+%d%% speed"],
	"blessing": ["Steady Grace", "angel", 0.15, "+%d%% blessing refill"],
	"hatred": ["Simmering Hatred", "demon", 0.15, "+%d%% Hatred refill"],
}

static var lean := 0.0            # in play now (host / practice: worked out here; joined games: as the host sent it)
static var helped := ""           # "angel" / "demon" / "": the team the helps are for (the one behind)
static var helps: Array = []      # help ids in play, in the order they came

static var _order := {"angel": [], "demon": []}   # each team's helps in the round's order (from its seed)
static var _start_demons := 0
static var _start_angels := 0
static var _clock := 0.0          # seconds of hunt seen (for GRACE)
static var _gone := {}            # "team:id" -> _clock when that help went
static var _since_send := 0.0
static var _sent_lean := 0.0
static var _sent_team := ""
static var _sent_helps: Array = []
static var _was_hunting := false  # practice: to spot a new hunt starting
static var _hud: Label
static var _hud_side := 0         # the line's color as last set: 1 angels ahead, -1 not (0: a new label)


static func enabled() -> bool:
	return GameRules.on("lean_on")


# A help's size with the strength rule in (0.10 = 10%).
static func size(id: String) -> float:
	return float(HELPS[id][2]) * GameRules.f("lean_boost")


static func has_help(team: String, id: String) -> bool:
	return team != "" and team == helped and helps.has(id)


# What the numbers use: x(1 + size) when this team has the help, else 1.
static func mult(team: String, id: String) -> float:
	return 1.0 + size(id) if has_help(team, id) else 1.0


static func cooldown_mult(team: String) -> float:
	return maxf(1.0 - size("cooldown"), COOLDOWN_FLOOR) if has_help(team, "cooldown") else 1.0


# Host checks: as generous as a help in play now, or one that went less than GRACE ago (its owner may not know yet).
static func _allowed(team: String, id: String) -> bool:
	return has_help(team, id) or _clock - float(_gone.get(team + ":" + id, -1.0e9)) < GRACE


static func allow(team: String, id: String) -> float:
	return 1.0 + size(id) if _allowed(team, id) else 1.0


static func allow_speed() -> float:
	return maxf(allow("angel", "speed"), allow("demon", "speed"))


static func allow_cooldown(team: String) -> float:
	return maxf(1.0 - size("cooldown"), COOLDOWN_FLOOR) if _allowed(team, "cooldown") else 1.0


# ---------------- working it out (host / practice) ----------------

static func reset() -> void:
	lean = 0.0
	helped = ""
	helps = []
	_gone = {}
	_clock = 0.0
	_since_send = 0.0


# A new round: who started on each side, and the order each team's helps come in (from the round's seed, so the
# picks are the same all round).
static func begin(start_demons: int, start_angels: int, seed_value: int) -> void:
	reset()
	_start_demons = maxi(start_demons, 0)
	_start_angels = maxi(start_angels, 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for team in ["angel", "demon"]:
		var pool := []
		for id in HELPS:
			if HELPS[id][1] == "" or HELPS[id][1] == team:
				pool.append(id)
		for i in range(pool.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var keep = pool[i]
			pool[i] = pool[j]
			pool[j] = keep
		_order[team] = pool


# The score: the share of the starting demons caught so far against what an even match would have caught by now.
# frac: share of the hunt gone. caught: demons caught (a worn-down demon may count part of one).
static func raw_lean(frac: float, caught: float, start_demons: int, start_angels: int) -> float:
	if start_demons <= 0 or start_angels <= 0 or frac < START_AT:
		return 0.0
	var adj := clampf(sqrt(float(start_angels) / float(start_demons) / EVEN_RATIO), RATIO_MIN, RATIO_MAX)
	var expected := minf(EXPECT_BY_END * adj * clampf(frac, 0.0, 1.0), 0.95)
	var span := maxf(SPAN, SMALL_SPAN / float(start_demons))
	return clampf((caught / float(start_demons) - expected) / span, -1.0, 1.0)


# Every frame of a hunt (host / practice). frac < 0: an untimed hunt, never leans.
static func update(delta: float, frac: float, caught: float) -> void:
	_clock += delta
	if not enabled() or frac < START_AT or _start_demons <= 0 or _start_angels <= 0:
		lean = 0.0
		_pick_helps()
		return
	var target := raw_lean(frac, caught, _start_demons, _start_angels)
	lean = clampf(lean + (target - lean) * (1.0 - exp(-delta / SMOOTH)), -1.0, 1.0)
	_pick_helps()


static func _pick_helps() -> void:
	var team := "angel" if lean < 0.0 else "demon"   # (the side that's behind)
	var a := absf(lean)
	var held := helps.size() if team == helped else 0
	var want := 0
	for i in HELP_AT.size():
		if a > float(HELP_AT[i]) - (HELP_HYSTERESIS if i < held else 0.0):
			want = i + 1
	want = mini(want, clampi(int(GameRules.f("lean_helps")), 0, HELP_AT.size()))
	if not enabled():
		want = 0
	var order: Array = _order.get(team, [])
	var new_helps: Array = order.slice(0, mini(want, order.size()))
	var new_team := team if not new_helps.is_empty() else ""
	if new_team == helped and new_helps == helps:
		return
	for id in helps:
		if new_team != helped or not new_helps.has(id):
			_gone[helped + ":" + str(id)] = _clock
	helped = new_team
	helps = new_helps


# Host (net_game._host_tick): works the lean out during a timed hunt. True when it should go out to everyone now.
static func host_tick(net, delta: float) -> bool:
	if net.phase != "hunting" or net.test_round or net.hunt_time <= 0.0:
		if lean == 0.0 and helped == "" and _sent_lean == 0.0 and _sent_team == "":
			return false
		lean = 0.0   # (the round's over: everything back to normal, and everyone told once)
		helped = ""
		helps = []
		_mark_sent()
		return true
	var frac := clampf(1.0 - float(net.phase_time) / float(net.hunt_time), 0.0, 1.0)
	var left := 0
	var worn := 0.0
	for id in net.peers:
		var rec: Dictionary = net.peers[id]
		if rec["in_round"] and rec["role"] == "demon":
			left += 1
			worn += 1.0 - clampf(float(rec.get("hp", 1.0)), 0.0, 1.0)
	update(delta, frac, maxf(float(_start_demons - left), 0.0) + DAMAGE_CREDIT * worn)
	_since_send += delta
	var changed := helped != _sent_team or helps != _sent_helps
	if (changed and _since_send >= SEND_SOONEST) or (_since_send >= SEND_EVERY and absf(lean - _sent_lean) > 0.01):
		_mark_sent()
		return true
	return false


static func _mark_sent() -> void:
	_since_send = 0.0
	_sent_lean = lean
	_sent_team = helped
	_sent_helps = helps.duplicate()


# A joined game: what the host sent (cleaned: in range, known helps that fit the team, at most three).
static func from_host(v, team, ids) -> void:
	lean = clampf(float(v), -1.0, 1.0) if (typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT) and is_finite(float(v)) else 0.0
	helped = team if typeof(team) == TYPE_STRING and team in ["angel", "demon"] else ""
	helps = []
	if helped != "" and typeof(ids) == TYPE_ARRAY:
		for id in ids:
			if typeof(id) == TYPE_STRING and HELPS.has(id) and (HELPS[id][1] == "" or HELPS[id][1] == helped) \
					and not helps.has(id) and helps.size() < HELP_AT.size():
				helps.append(id)
	if helps.is_empty():
		helped = ""


# ---------------- every screen (main._process) ----------------

# Practice works its own lean out here; a joined game drops the host's once the hunt is over; then the sky and the
# HUD line follow whatever's in play.
static func main_tick(main, delta: float) -> void:
	var hunting: bool = main.state == main.State.HUNTING
	if main.mode == "practice":
		if hunting and not _was_hunting:
			# (the practice round's seed, as _reset_round_props set it: reading .seed draws nothing, and the global
			# RNG is never touched here: it would shift seeded test layouts)
			begin(main.bots_left, 1 if main.role == "angel" else 0, int(main.rng.seed))
		if hunting and main.time_left >= 0.0:
			update(delta, 1.0 - main.time_left / main.HUNT_TIME, float(maxi(_start_demons - main.bots_left, 0)))
		elif lean != 0.0 or helped != "":
			reset()
	elif main.mode == "online":
		if not hunting and not (main.net != null and main.net.is_host) and (lean != 0.0 or helped != ""):
			reset()   # (the host's "all clear" may still be on its way: don't wait for it)
	elif lean != 0.0 or helped != "":
		reset()
	_was_hunting = hunting
	if main.graphics != null:
		main.graphics.set_team_lean(lean if GameRules.on("lean_sky") and hunting else 0.0)
	_tick_hud(main, delta, hunting)


static func hud_text(role: String) -> String:
	var parts := []
	if absf(lean) >= SHOW_AHEAD:
		parts.append("Angels' Grace" if lean > 0.0 else "Demonic Presence")
	if role != "" and role == helped and not helps.is_empty():
		var bits := []
		for id in helps:
			bits.append("%s (%s)" % [HELPS[id][0], HELPS[id][3] % roundi(size(id) * 100.0)])
		parts.append("Catching up: " + ", ".join(bits))
	return "   |   ".join(parts)


static func _tick_hud(main, delta: float, hunting: bool) -> void:
	if main.hud_layer == null:
		return
	if not is_instance_valid(_hud) or _hud.get_parent() != main.hud_layer:
		_hud = main._make_label(18)
		_hud.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_hud.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_hud.position.y = 54   # (just under the status line)
		_hud.modulate.a = 0.0
		main.hud_layer.add_child(_hud)
		_hud_side = 0
	var text := hud_text(main.role) if hunting and main.mode != "menu" else ""
	if text != "":
		_hud.text = text
		var side := 1 if lean > 0.0 else -1
		if side != _hud_side:   # (an override set again, even the same, lays the label out again)
			_hud_side = side
			_hud.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55) if side > 0 else Color(1.0, 0.6, 0.48))
	_hud.modulate.a = move_toward(_hud.modulate.a, 0.85 if text != "" else 0.0, HUD_FADE * delta)
	_hud.visible = _hud.modulate.a > 0.0
