# Every skill in the game, and loadouts (each player picks 2 per team).
# Keys (both teams): Q = skill 1, right click = skill 2. Angels also have F = melee.
# "Hold" skills (Fly) work while their key is held down.
# Numbers here are first guesses, meant to be tuned in playtests.
extends RefCounted

const GameRules = preload("res://scripts/game_rules.gd")   # (Custom rules scale most of these: Nov 27)

const SKILLS := {
	# ---- angels ----
	"dash": {"team": "angel", "label": "Flying Dash", "cooldown": 4.0,
		"desc": "Dash any way you like, fist first: where you're looking (up into the air too), or the way your movement keys point. Run into a demon mid-dash and you punch it. Dash at the edge of a roof and you pull yourself up the last couple of metres. You keep the speed afterwards - until you turn. Wide, slow turns cost a little; a quick 180 or a strafe kills it."},
	"cherub": {"team": "angel", "label": "Alarm Cherub", "cooldown": 10.0,
		"desc": "Throw a cherub that stays for 9 seconds. It hovers there tooting its little horn; if a demon comes close it blasts the horn and shows its detection bubble. Hit it with a blessing to send it flying off to check further away."},
	"vacuum": {"team": "angel", "label": "Vacuum Orb", "cooldown": 8.0,
		"desc": "Throw into a pile of props: a vortex that sucks for 3 seconds, dragging props in and yanking any hidden demon back to its middle again and again, draining Hatred. Caught demons can't use skills until 2 seconds after it ends."},
	"leap": {"team": "angel", "label": "Leap of Faith", "cooldown": 3.0,
		"desc": "Having it picked makes all your jumps MUCH higher, and you steer hard in the air. Press its key while you're in the air to Cloud Stomp: slam straight down wherever you are and hurt every demon around where you land (most in the middle). The higher you came down from, the harder it hits, the wider it reaches and the louder it lands; from less than 3 m it does nothing."},
	"scripture": {"team": "angel", "label": "Holy Scripture", "cooldown": 7.0,   # (nerfed Nov 25: was 5)
		"desc": "Hurl a heavy holy book that heat-seeks the nearest demon ahead of it (a Minion fools it too). Wherever it lands it SMITES: a pillar of holy light that hurts every demon within 4 m, knocks them back, locks their skills for a moment and scatters the props. Lob it into a suspicious pile! A direct hit hurts even more."},
	"word": {"team": "angel", "label": "Holy Word", "cooldown": 8.0,
		"desc": "Shout a holy word down your crosshair. Any demon it hits while flying (more than 2 m up) is struck out of the sky: it drops like a stone, can't fly again until it lands, and is stunned stiff for half a second."},
	"kick": {"team": "angel", "label": "Holy Kick", "cooldown": 4.0,
		"desc": "Boot a demon (or a demon-possessed prop) away from you, so it can't rush you up close."},
	# Not pickable: the second half of Holy Leap.
	"stomp": {"team": "angel", "label": "Cloud Stomp", "cooldown": 0.0, "part_of": "leap"},
	# ---- demons ----
	"fly": {"team": "demon", "label": "Fly", "cooldown": 0.0, "hold": true,
		"desc": "Hold the key to rise, spending Hatred (about 5-6 seconds from full). Let go and you fall. No fall damage."},
	"minion": {"team": "demon", "label": "Minion", "cooldown": 2.0, "hatred": 30.0,
		"desc": "Press to quietly make a decoy of yourself (or the prop you're disguised as) where your crosshair is. Hold the key to steer it: it walks to the ground under your crosshair. It moves like a real player and bumps into things; hits on it look and sound like hits on a demon, but it's flimsy and pops after a hit or two (or 20 seconds). One at a time."},
	"teleport": {"team": "demon", "label": "Teleport", "cooldown": 12.5, "hatred": 60.0,
		"desc": "Blink to where your crosshair points, up to 20 m away (further than that: as far as you can go that way). Very expensive."},
	"fire": {"team": "demon", "label": "Hellfire", "cooldown": 2.0, "hatred": 35.0,
		"desc": "Fling a fireball from your hands; where it lands, fire burns for 6 seconds and splashes out into a few more pools around it. Angels caught in it are slowed, stagger about, can barely see straight and their blessings burn away. Costs Hatred, and the fireball shows where it came from."},
	"fear": {"team": "demon", "label": "Fear", "cooldown": 7.5, "hatred": 55.0,
		"desc": "Let out a hellish shriek. Every angel within 10 m who can see you panics for 2 seconds: they run off in a blind scatter, away from you, and their aim shakes all over the place (they can still throw, swing and use skills, good luck hitting anything)."},
	"possess": {"team": "demon", "label": "Possess", "cooldown": 1.5,
		"desc": "Become a real prop instead of a copy (press its key while aiming at the prop). The one you leave behind slowly dissolves."},
}

const DEFAULTS := {"angel": ["dash", "cherub"], "demon": ["possess", "fly"]}
const SLOT_KEYS := ["Q", "Right click"]

# Tuning
const CHERUB_THROW_SPEED := 11.0 # thrown from the angel's hands: lands and skids ~10-14 m away
const CHERUB_THROW_UP := 3.0
const CHERUB_RADIUS := 6.0       # detection radius
const CHERUB_LIFETIME := 9.0
const CHERUB_KICK_SPEED := 16.0  # how fast a blessing sends it skidding
const CHERUB_KICK_UP := 3.5
const CHERUB_CREEP_SPEED := 0.4 # m/s it drifts toward a demon it has noticed (very slowly: ~3 m in its whole life)
const CHERUB_CREEP_STOP := 1.2  # ...and it stops this close, rather than bumping into them
const CHERUB_FRICTION := 9.0     # m/s lost per second while sliding on the ground (~14 m per kick)
const LEAP_AIR_ACCEL := 40.0      # steering while leaping (normal air steering is much weaker)
const SCRIPTURE_DAMAGE := 28       # a direct hit (a blessing does 25)... (nerfed Nov 25: was 40; Nov 26: was 34)
const WORD_RANGE := 45.0           # Holy Word reaches this far down the crosshair... (first guesses, Nov 19)
const WORD_WIDTH := 1.6            # ...and catches anyone within this of the line (a shout, not a sniper shot)
const WORD_MIN_HEIGHT := 2.0       # only fliers this high off the ground get struck down
const WORD_STUN := 0.5             # seconds they're frozen stiff
const WORD_DROP_SPEED := 12.0      # they get slammed downward this fast
const SEEK_RANGE := 14.0           # Holy Scripture heat-seeks the nearest demon (or Minion!) this close to the book...
const SEEK_CONE := 1.2             # ...and within this many radians (~70 degrees) of where it's heading
const SMITE_RADIUS := 4.0          # ...and wherever it lands, a holy blast hurts every demon this close (first guesses, Nov 18)
const SMITE_DAMAGE := 20           # ...this much in the middle (nerfed Nov 25: was 30; Nov 26: was 25)
const SMITE_MIN_DAMAGE := 6        # ...at least this much at the edge (was 10, then 8)
const SMITE_LOCKOUT := 1.5         # ...and their skills (and flying) are locked this long
const SMITE_PUSH := 2.5            # m it shoves them outward
const SCRIPTURE_SPEED := 24.0
const SCRIPTURE_GRAVITY := 14.0
const KICK_RANGE := 2.8
const FEAR_RADIUS := 10.0
const FEAR_TIME := 2.0
const FEAR_SHAKE := 1.6           # how hard a panicking angel's aim shakes (radians/second)
const KICK_PUSH := 7.0            # how far a kicked demon flies
const KICK_DAMAGE := 20           # (melee is 34)
# Flying Dash (Ted, Nov 28: "a little weak": further, and it hurts a demon you run into). First guesses.
const DASH_DAMAGE := 20           # a punch on the way through (melee is 34, a blessing 25)
const DASH_HIT_REACH := 1.5       # how near your chest must pass to a demon's middle
const DASH_HIT_TIME := 0.65       # seconds after the dash starts in which it can land
const DASH_PUSH := 3.0            # ...and how far it knocks the demon on
const STOMP_SPEED := 30.0
const STOMP_RADIUS := 6.0        # everything within this of where you land gets hurt (from an ordinary leap)...
# (Ted, Nov 28: "the further the fall, the more damage, louder noise, and bigger radius of effect", and "you
# should have to be at a minimum height before it does any damage at all, so the angel can't just hop stomp".
# Damage and noise already grew with the drop; the reach was fixed and any hop counted. First guesses.)
const STOMP_MIN_DROP := 3.0       # come down less than this and it hurts nobody
const STOMP_MIN_RADIUS := 3.5     # the reach from the lowest drop that counts...
const STOMP_MAX_RADIUS := 9.0     # ...and from STOMP_FULL_HEIGHT or higher
const STOMP_DAMAGE := 25          # ...this much right in the middle, from an ordinary leap
const STOMP_MIN_DAMAGE := 5       # ...at least this much at the very edge
const STOMP_BASE_HEIGHT := 5.0    # an ordinary leap comes down from about this high
const STOMP_FULL_HEIGHT := 15.0   # from this high up (or more): double damage
const LEAPER_JUMP := 12.0         # every jump with Holy Leap picked (normal: 5.6; Ted, Nov 18: "MUCH higher")
const LEAPER_AIR_ACCEL := 40.0    # ...and steering in the air (normal: 12)
# Hatred for naughtiness (handed out by the host)
const NAUGHTY_FIRE_PER_SEC := 4.0   # per angel standing in your fire
const NAUGHTY_MINION_HIT := 8.0     # an angel wasted a hit on your minion
const NAUGHTY_TAUNT := 4.0          # taunting with an angel within 12 m (at most every 6 s)
const NAUGHTY_TAUNT_RANGE := 12.0
const VANISH_TIME := 6.5          # the Invisibility power-up
const TELEPORT_RANGE := 20.0
const MINION_LIFETIME := 20.0
const MINION_RANGE := 30.0        # how far away you can make one appear
const MINION_HEALTH := 0.4        # share of the copied form's health (a demon body: 2 blessings)
const FIRE_THROW_SPEED := 16.0   # flung from the demon's hands...
const FIRE_THROW_UP := 2.5
const FIRE_GRAVITY := 14.0        # ...in an arc: lands roughly 8-15 m away
const FIRE_LINGER := 2.0          # seconds you keep burning (and staggering) after stepping out
const FIRE_RADIUS := 1.8
const FIRE_LIFETIME := 6.0
const FIRE_SPLASH_MIN := 2.5      # Hellfire splashes into extra pools (how many: Settings) this far out...
const FIRE_SPLASH_MAX := 5.0
const FIRE_SPLASH_HOP := 0.5      # ...each blob takes this long to hop there
const FIRE_SLOW := 0.6            # angels in fire move at 60% speed
const FIRE_BLESSING_BURN := 45.0  # blessing stamina burned per second while standing in fire
const CHERUB_BURN_TIME := 1.5     # an Alarm Cherub left in Hellfire this long burns up (playtest, Nov 26; first guess)
const VACUUM_RADIUS := 5.5         # reach when it bursts open (Nov 18: 6 "does very little", then 8; Ted, Nov 26: about 2/3-3/4 of 8)
const VACUUM_RADIUS_END := 2.0     # ...shrinking to this by the end while the suction gets stronger (Ted, Nov 24)
const VACUUM_TIME := 3.0           # the vortex keeps sucking this long (was a single tug at impact)
const VACUUM_PULSE := 0.4          # how often it yanks every demon in range toward its middle
const VACUUM_HATRED_DRAIN := 40.0  # the first time it catches a demon...
const VACUUM_PULSE_DRAIN := 5.0    # ...and every yank after that
const VACUUM_LOCKOUT := 2.0        # seconds a vacuumed demon can't use skills or fly, after the vortex lets go
const MELEE_RANGE := 2.6
const MELEE_DAMAGE := 34          # three hits on a full-health demon
const MELEE_COOLDOWN := 0.6


# Cloud Stomp: how much it hurts a demon this far (sideways) from where it landed,
# after coming down from this high up.
static func stomp_damage(dist: float, drop: float) -> int:
	if drop < STOMP_MIN_DROP:
		return 0   # (a hop: no stomp)
	var radius := stomp_radius(drop)
	if dist > radius:
		return 0
	var near := 1.0 - dist / radius
	var high := 1.0 + clampf((drop - STOMP_BASE_HEIGHT) / (STOMP_FULL_HEIGHT - STOMP_BASE_HEIGHT), 0.0, 1.0)
	return roundi(maxi(STOMP_MIN_DAMAGE, roundi(STOMP_DAMAGE * near * high)) * GameRules.f("stomp_damage"))


# The numbers the Custom rules change (each is the constant above as standard).
# How far a stomp reaches, coming down from this high (an ordinary leap if not said).
static func stomp_radius(drop := STOMP_BASE_HEIGHT) -> float:
	var r := STOMP_RADIUS
	if drop < STOMP_BASE_HEIGHT:
		r = lerpf(STOMP_MIN_RADIUS, STOMP_RADIUS, clampf((drop - STOMP_MIN_DROP) / (STOMP_BASE_HEIGHT - STOMP_MIN_DROP), 0.0, 1.0))
	else:
		r = lerpf(STOMP_RADIUS, STOMP_MAX_RADIUS, clampf((drop - STOMP_BASE_HEIGHT) / (STOMP_FULL_HEIGHT - STOMP_BASE_HEIGHT), 0.0, 1.0))
	return r * GameRules.f("stomp_radius")


static func teleport_range() -> float:
	return TELEPORT_RANGE * GameRules.f("teleport_range")


static func cherub_radius() -> float:
	return CHERUB_RADIUS * GameRules.f("cherub_radius")


static func cherub_lifetime() -> float:
	return CHERUB_LIFETIME * GameRules.f("cherub_time")


static func smite_radius() -> float:
	return SMITE_RADIUS * GameRules.f("smite_radius")


static func fear_radius() -> float:
	return FEAR_RADIUS * GameRules.f("fear_radius")


static func fear_time() -> float:
	return FEAR_TIME * GameRules.f("fear_time")


static func fire_linger() -> float:
	return FIRE_LINGER * GameRules.f("fire_linger")


static func vacuum_radius() -> float:
	return VACUUM_RADIUS * GameRules.f("vacuum_radius")


static func vacuum_radius_end() -> float:
	return VACUUM_RADIUS_END * GameRules.f("vacuum_radius")


static func minion_lifetime() -> float:
	return MINION_LIFETIME * GameRules.f("minion_time")


static func minion_health() -> float:
	return MINION_HEALTH * GameRules.f("minion_health")


static func label(id: String) -> String:
	return SKILLS[id]["label"] if SKILLS.has(id) else "-"


static func hatred_cost(id: String) -> float:
	return SKILLS[id].get("hatred", 0.0) * GameRules.hatred_mult(id) if SKILLS.has(id) else 0.0


static func cooldown(id: String) -> float:
	return SKILLS[id]["cooldown"] * GameRules.cooldown_mult(id) if SKILLS.has(id) else 0.0


static func for_team(team: String) -> Array:
	var ids := []
	for id in SKILLS:
		if SKILLS[id]["team"] == team and not SKILLS[id].has("part_of"):
			ids.append(id)
	return ids


# Exactly 2 slots, each a real skill of that team or "" (empty), no duplicates.
static func clean_loadout(team: String, wanted) -> Array:
	var out := ["", ""]
	if typeof(wanted) != TYPE_ARRAY:
		return DEFAULTS[team].duplicate()
	for i in mini(2, wanted.size()):
		var id = wanted[i]
		if id == "chicken":
			id = "cherub"   # renamed in 0.4
		if id == "grapple":
			id = "dash"     # the hook became the Flying Dash
		if id == "vanish":
			id = "minion"   # Invisibility became a power-up in 0.5.2
		if typeof(id) == TYPE_STRING and SKILLS.has(id) and SKILLS[id]["team"] == team \
				and not SKILLS[id].has("part_of") and not id in out:
			out[i] = id
	return out
