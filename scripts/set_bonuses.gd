# Team set bonuses (Ted, Dec 17: "give the full outfits with auras... buffs or other status effects applied to their
# same team", then his picks: a lobby rule on as standard, the extreme numbers softened, his 24 sets for now).
#   - **Who gives one:** a player whose outfit is a FULL set (SetAuras.full_set: head, upper, lower, the set's own
#     crown and its own blessing/flame; skin ignored) of a character listed in BONUSES, worn on that character's team.
#   - **Never stacks:** five players in the Infernal Dragon set give its bonus once. Different sets combine
#     (their numbers multiply / add).
#   - **What is worn now** (Ted, Dec 20: "the effects should always stay current with who is wearing which outfit.
#     Otherwise, people could stack buffs easily"; it used to be fixed for the round as it started): worked out as the
#     round starts and again whenever somebody changes outfit, is caught, joins or leaves.
#   - **The host decides** (`compute` in net_game._sets_worn, or the practice game from the player's own outfit) and
#     sends the list of set ids with the round start (net_game `s_set_bonuses`, right after `s_rules`) and at each
#     change, so every game uses the same numbers. Nothing in it says who wears what: just which sets are in play.
#   - **Where the numbers go:** through the helpers that already carry the Custom rules (Skills.cooldown,
#     Skills.<reach>(), PowerUps.duration / burst_radius / vanish_time / heal_amount): `mult(key)` and `plus(key)`.
#     A bonus on the other team's skill (Water Elemental: angels' dash punch) is just a number on that skill.
#   - **Two bonuses act from where their wearer is** (host only): the Stained-glass Saint's wearer sees a faint
#     shimmer where an invisible demon (in its own form, never a disguised one) is within SAINT_RANGE, sent to that
#     player alone as rough places, no ids (`shimmer_plan`); and demons' minions that come within LANTERN_RADIUS of a
#     Lantern Guide's wearer dissipate (`lantern_spots`).
#   - The HUD lists the bonuses by set name for a few seconds as the round starts and when they change (`main_tick`).
# Every number is a first guess (Ted: "Every number is a first guess"). Rule: GameRules "set_bonuses" (General tab).
# (No class_name: use it through `const SetBonuses = preload("res://scripts/set_bonuses.gd")`.)
extends RefCounted

const GameRules = preload("res://scripts/game_rules.gd")

# character -> team that wears it, what it changes (`mult`: key -> factor, `plus`: key -> amount added), and the
# line the HUD shows after the set's name. Keys are the ones Skills / PowerUps / main / net_game ask for.
const BONUSES := {
	# ---- angel sets ----
	"PrismaticSeraph": {"team": "angel", "mult": {"blind_hold": 0.75, "blind_fade": 0.75}, "text": "the demons' Blinding Powder blinds for 25% less time"},   # (she and the Master Crafter have swapped: Ted, Dec 29)
	"RisingPhoenix": {"team": "angel", "mult": {"fire_time": 0.75}, "text": "the demons' Hellfire burns 25% shorter"},
	"StormSeraph": {"team": "angel", "mult": {"pu_sense": 1.5}, "text": "Cherub Sense lasts 50% longer"},
	"Alchemist": {"team": "angel", "mult": {"neutralize_range": 1.5}, "text": "Hatred Neutralizer reaches 50% further"},
	"PegasusKnight": {"team": "angel", "mult": {"pu_quick_run": 1.25}, "text": "Endless Sprint lasts 25% longer"},
	"RainbowKeeper": {"team": "angel", "mult": {"dash_travel": 1.25, "dash_reach": 1.25}, "text": "Flying Dash goes 25% further and punches from 25% further"},
	"GlassSaint": {"team": "angel", "wearer": "saint", "text": "whoever wears it sees invisible demons shimmer nearby"},
	"DoomHerald": {"team": "angel", "mult": {"melee_damage": 1.25}, "text": "melee hits 25% harder"},
	"SugarwingSeraph": {"team": "angel", "plus": {"pu_quick_throw": 2.0}, "text": "Quick Blessings lasts 2 s longer"},
	"VeiledWarden": {"team": "angel", "mult": {"word_stun": 1.5}, "text": "Holy Word stuns 50% longer"},
	"SquirrelAngel": {"team": "angel", "mult": {"pu_quick_skills": 1.5}, "text": "Quick Skills lasts 50% longer"},
	"LanternGuide": {"team": "angel", "wearer": "lantern", "text": "demons' minions near whoever wears it fade away"},
	# (Dec 22, the six new angels: first guesses for Ted to judge)
	"Harpist": {"team": "angel", "mult": {"fear_time": 0.75}, "text": "the demons' Fear panic lasts 25% shorter"},
	"MoonPriestess": {"team": "angel", "plus": {"vanish_time": -1.5}, "text": "the demons' Invisibility lasts 1.5 s shorter"},
	"NightGuardian": {"team": "angel", "mult": {"cd_dash": 0.75}, "text": "Flying Dash cooldown 25% shorter"},
	"RoadCaptain": {"team": "angel", "mult": {"cd_kick": 0.75}, "text": "Holy Kick cooldown 25% shorter"},
	"DiscoAngel": {"team": "angel", "mult": {"stomp_damage": 1.25}, "text": "Cloud Stomp does 25% more damage"},
	"SnowAngel": {"team": "angel", "mult": {"burst_radius": 0.75}, "text": "the demons' Fire Burst reaches 25% less far"},
	# (Dec 23. Liquid Fire instead: "mult": {"scald_time": 0.75}, or {"scald_slow": 0.75} for how much slower Blessing comes back)
	"TheoAngel": {"team": "angel", "mult": {"cd_cherub": 0.75}, "text": "Alarm Cherub cooldown 25% shorter"},
	"CadetAngel": {"team": "angel", "mult": {"cd_word": 0.75}, "text": "Holy Word cooldown 25% shorter"},   # (Dec 26: a first guess, as is the demon's)
	# (Dec 31: first guesses, as are the two demons')
	"DjinnAngel": {"team": "angel", "mult": {"scald_time": 0.75}, "text": "the demons' Liquid Fire slows Blessing for 25% less time"},
	"Valkyrie": {"team": "angel", "mult": {"fear_radius": 0.75}, "text": "the demons' Fear reaches 25% less far"},
	# ---- demon sets ----
	"InfernalDragon": {"team": "demon", "mult": {"cd_fire": 0.75}, "text": "Hellfire cooldown 25% shorter"},
	"MagmaGolem": {"team": "demon", "mult": {"burst_radius": 1.5}, "text": "Fire Burst reaches 50% further"},
	"PrismaticFiend": {"team": "demon", "mult": {"pu_fast_hatred": 1.5}, "text": "Hatred Surge lasts 50% longer"},
	"FoxfireSwindler": {"team": "demon", "plus": {"vanish_time": 2.0}, "text": "Invisibility lasts 2 s longer"},
	"FrostDemon": {"team": "demon", "mult": {"vacuum_time": 0.5, "vacuum_lock": 0.0}, "text": "the angels' Vacuum Orb sucks half as long and locks no skills afterwards"},
	"VenomDemon": {"team": "demon", "mult": {"heal_amount": 1.25}, "text": "Unholy Mending heals 25% more"},
	"SkunkDemon": {"team": "demon", "mult": {"teleport_range": 1.5}, "text": "Teleport reaches 50% further"},
	"ElementalWater": {"team": "demon", "mult": {"dash_damage": 0.5}, "text": "the angels' Flying Dash punch does half damage"},
	"BogBrute": {"team": "demon", "mult": {"fear_time": 1.5}, "text": "Fear's panic lasts 50% longer"},
	"LanternGhost": {"team": "demon", "mult": {"cd_minion": 0.5}, "text": "Minion cooldown halved"},
	"TheoDemon": {"team": "demon", "mult": {"word_range": 0.75}, "text": "the angels' Holy Word reaches 25% less far"},
	"CadetDemon": {"team": "demon", "mult": {"cd_fear": 0.75}, "text": "Fear cooldown 25% shorter"},
	"DjinnDemon": {"team": "demon", "mult": {"blind_hold": 1.25, "blind_fade": 1.25}, "text": "Blinding Powder blinds for 25% longer"},
	"Siren": {"team": "demon", "mult": {"minion_time": 1.5}, "text": "Minion lasts 50% longer"},
	"DeepLure": {"team": "demon", "mult": {"stomp_damage": 0.75}, "text": "the angels' Cloud Stomp does 25% less damage"},
}
const SAINT_RANGE := 8.0          # m: how near an invisible demon the Saint's wearer sees its shimmer
const SAINT_JITTER := 0.5         # m: the host sends a rough place, never the exact spot (fresh every time)
const SAINT_SEND_EVERY := 0.2     # s between the host's shimmer updates
const MAX_SHIMMER := 12           # (a client ignores a longer list)
const LANTERN_RADIUS := 6.0       # m: minions this near a Lantern Guide's wearer dissipate
const HUD_TIME := 10.0            # s the list stays up as a round starts...
const HUD_FADE := 1.5             # ...and fades in / out this fast (alpha a second)

static var active: Array = []     # character ids in play right now (same on every game: the host's list)

static var _hud: Label
static var _hud_left := 0.0
static var _shimmer: Node3D       # the Saint's wearer: the shimmer node (created on the first points)


# (loaded, not preloaded: skills.gd and powerups.gd preload this file, and set_auras.gd brings effects.gd with it)
static func _auras() -> GDScript:
	return load("res://scripts/set_auras.gd")


static func enabled() -> bool:
	return GameRules.on("set_bonuses")


# The set this outfit is a full set of, if it has a bonus on this team ("" none).
static func set_of(o: Dictionary, role: String) -> String:
	if typeof(o) != TYPE_DICTIONARY:
		return ""
	var h: String = _auras().full_set(o, role)
	return h if BONUSES.has(h) and BONUSES[h]["team"] == role else ""


# Host / practice: the round's list from every player's [role, outfit] ([] with the rule off). Each set once, in
# BONUSES order.
static func compute(players: Array) -> Array:
	if not enabled():
		return []
	var seen := {}
	for e in players:
		if typeof(e) == TYPE_ARRAY and e.size() >= 2 and typeof(e[1]) == TYPE_DICTIONARY:
			var s := set_of(e[1], str(e[0]))
			if s != "":
				seen[s] = true
	return BONUSES.keys().filter(func(k): return seen.has(k))


# Anything from the network: known ids only, each once, in BONUSES order.
static func clean(list) -> Array:
	if typeof(list) != TYPE_ARRAY:
		return []
	var seen := {}
	for v in list:
		if typeof(v) == TYPE_STRING and BONUSES.has(v):
			seen[v] = true
	return BONUSES.keys().filter(func(k): return seen.has(k))


static func set_active(list) -> void:
	active = clean(list)
	clear_shimmer()
	_hud_left = HUD_TIME if not active.is_empty() else 0.0


static func has(id: String) -> bool:
	return enabled() and active.has(id)


# What a number is multiplied by this round (1.0 with nothing in play). Different sets multiply together.
static func mult(key: String) -> float:
	var m := 1.0
	if not enabled():
		return m
	for id in active:
		m *= float(BONUSES[id].get("mult", {}).get(key, 1.0))
	return m


# The most a number could ever be multiplied by: every set that raises it, together (1.0 with the rule off). For a
# limit on what the network sends; a limit at the plain number would cut the bonus off.
static func most(key: String) -> float:
	var m := 1.0
	if not enabled():
		return m
	for id in BONUSES:
		m *= maxf(1.0, float(BONUSES[id].get("mult", {}).get(key, 1.0)))
	return m


# ...and the most that could ever be added to it.
static func most_plus(key: String) -> float:
	var a := 0.0
	if not enabled():
		return a
	for id in BONUSES:
		a += maxf(0.0, float(BONUSES[id].get("plus", {}).get(key, 0.0)))
	return a


# What a number has added this round (0 with nothing in play).
static func plus(key: String) -> float:
	var a := 0.0
	if not enabled():
		return a
	for id in active:
		a += float(BONUSES[id].get("plus", {}).get(key, 0.0))
	return a


# A skill's cooldown factor ("cd_<id>"; Cloud Stomp is Leap's).
static func cooldown_mult(skill: String) -> float:
	return mult("cd_" + ("leap" if skill == "stomp" else skill))


# A power-up's duration with the bonuses in (`base` with the Custom rule already in).
static func duration(kind: String, base: float) -> float:
	if base <= 0.0:
		return base
	return base * mult("pu_" + kind) + plus("pu_" + kind)


# Does this player wear the full set with that per-wearer bonus ("saint" / "lantern"), and is it in play?
static func wears(o: Dictionary, role: String, what: String) -> bool:
	var s := set_of(o, role)
	return s != "" and has(s) and str(BONUSES[s].get("wearer", "")) == what


# The HUD's lines, by set name only (never who): "Angels: Prismatic Seraph: Alarm Cherub cooldown 25% shorter".
static func lines() -> Array:
	var out := []
	for r in rows():
		out.append("%s set (%s): %s" % [r[1], "angels" if r[0] == "angel" else "demons", r[2]])
	return out


# The round's bonuses as [team, the set's name, what it does], for the HUD's lines and the Tab roster's list (Ted, Dec
# 18: "an aura effects list, which displays whenever you hit the roster/tab button"). Never who wears one.
static func rows() -> Array:
	var out := []
	for id in active:
		var b: Dictionary = BONUSES[id]
		out.append([b["team"], name_of(id), b["text"]])
	return out


# A set's name as players see it ("Infernal Dragon").
static func name_of(id: String) -> String:
	var C = _auras()._chars()
	return str(C.tall_info(id)[1]) if C.is_tall(id) else id


# What one outfit gives (the Wardrobe writes it under its preview; Ted, Dec 21: "if they do have all the pieces currently
# equipped, it describes the effect"): [the set's name, what it does], or [] when it isn't a full set with a bonus.
static func describe(o, role: String) -> Array:
	var id := set_of(o, role)
	return [] if id == "" else [name_of(id), str(BONUSES[id]["text"])]


# ---------------- host: the two bonuses that act from where their wearer is ----------------

# The Saint's shimmer, worked out from the host's records: {viewer id -> PackedVector3Array of rough places}.
# `people` is [[id, role, outfit, position, in_round], ...]; `hidden` is [[position, own form?], ...] for every demon
# that is invisible right now. Only a wearer of the Saint's full set, on the angels, gets anything; a disguised
# invisible demon never shows (a shimmer must never sit on a prop).
static func shimmer_plan(people: Array, hidden: Array, rng: RandomNumberGenerator) -> Dictionary:
	var out := {}
	if not has("GlassSaint") or hidden.is_empty():
		return out
	for p in people:
		if p[1] != "angel" or not p[4] or not wears(p[2], "angel", "saint"):
			continue
		var pts := PackedVector3Array()
		for h in hidden:
			if not h[1]:
				continue   # (disguised: nothing)
			var at: Vector3 = h[0]
			if at.distance_to(p[3]) > SAINT_RANGE:
				continue
			if pts.size() >= MAX_SHIMMER:
				break
			pts.append(at + Vector3(rng.randf_range(-SAINT_JITTER, SAINT_JITTER), 0.0, rng.randf_range(-SAINT_JITTER, SAINT_JITTER)))
		if not pts.is_empty():
			out[p[0]] = pts
	return out


# Where the Lantern Guide's wearers stand (angels in the round wearing its full set): minions this near go.
static func lantern_spots(people: Array) -> Array:
	var out := []
	if not has("LanternGuide"):
		return out
	for p in people:
		if p[1] == "angel" and p[4] and wears(p[2], "angel", "lantern"):
			out.append(p[3])
	return out


static func near_lantern(spots: Array, at: Vector3) -> bool:
	for s in spots:
		if (s as Vector3).distance_to(at) <= LANTERN_RADIUS:
			return true
	return false


# ---------------- everyone: the HUD list and the shimmer ----------------

# Every frame from main._process.
static func main_tick(main, delta: float) -> void:
	_tick_hud(main, delta)
	if is_instance_valid(_shimmer):
		_shimmer.call("step", delta)


static func _tick_hud(main, delta: float) -> void:
	if _hud_left <= 0.0 and not is_instance_valid(_hud):
		return
	if not is_instance_valid(_hud) or _hud.get_parent() != main.hud_layer:
		_hud = main._make_label(16)
		_hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_hud.position = Vector2(16, 120)
		_hud.modulate.a = 0.0
		_hud.add_theme_color_override("font_color", Color(1.0, 0.92, 0.7))
		main.hud_layer.add_child(_hud)
	var in_round: bool = main.state == main.State.HIDING or main.state == main.State.HUNTING
	if _hud_left > 0.0 and in_round:
		_hud_left -= delta
		_hud.text = "Set bonuses now:\n" + "\n".join(lines())
	var want := 0.9 if _hud_left > 0.0 and in_round and not active.is_empty() else 0.0
	_hud.modulate.a = move_toward(_hud.modulate.a, want, HUD_FADE * delta)
	_hud.visible = _hud.modulate.a > 0.0


# The Saint's wearer: the host's rough places for invisible demons near us (they fade if no update comes).
static func show_shimmer(parent: Node, points: PackedVector3Array) -> void:
	if not is_instance_valid(_shimmer):
		if parent == null:
			return
		_shimmer = load("res://scripts/saint_shimmer.gd").new()
		parent.add_child(_shimmer)
	_shimmer.call("set_points", points)


static func clear_shimmer() -> void:
	if is_instance_valid(_shimmer):
		_shimmer.queue_free()
	_shimmer = null
