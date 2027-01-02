# Every skill in the game, and loadouts (each player picks 2 per team).
# Keys (both teams): Q = skill 1, right click = skill 2. Angels also have F = melee.
# "Hold" skills (Fly) work while their key is held down.
# Numbers here are first guesses, meant to be tuned in playtests.
extends RefCounted

const GameRules = preload("res://scripts/game_rules.gd")   # (Custom rules scale most of these: Nov 27)
const TeamLean = preload("res://scripts/team_lean.gd")   # (team ahead: Dec 13)
const SetBonuses = preload("res://scripts/set_bonuses.gd")   # (full-set team bonuses: Dec 17)

const SKILLS := {
	# ---- angels ----
	"dash": {"team": "angel", "label": "Flying Dash", "cooldown": 4.0,
		"desc": "Dash any way you like, fist first: where you're looking (up into the air too), or the way your movement keys point. Run into a demon mid-dash and you punch it. Dash at the edge of a roof and you pull yourself up the last couple of meters. You keep three quarters of the speed afterwards. It fades by itself, slower in the air than on the ground, and turning costs you more of it: a wide, slow turn a little, a quick 180 or a strafe the most."},
	"cherub": {"team": "angel", "label": "Alarm Cherub", "cooldown": 10.0,
		"desc": "Throw a cherub that stays for 9 seconds. It hovers there tooting its little horn; if a demon comes close it blasts the horn and shows its detection bubble. Hit it with a blessing to send it flying off to check further away."},
	"vacuum": {"team": "angel", "label": "Vacuum Orb", "cooldown": 8.0,
		"desc": "Throw into a pile of props: a vortex that sucks for 2.5 seconds, dragging props and any hidden demon to its middle, draining Hatred. Caught demons can't use skills until 2 seconds after it ends."},
	"leap": {"team": "angel", "label": "Leap of Faith", "cooldown": 3.0,
		"desc": "Having it picked makes all your jumps MUCH higher, and you steer hard in the air. Press its key while you're in the air to Cloud Stomp: slam straight down wherever you are and hurt every demon around where you land (most in the middle), shove them outward and lock their skills for a second. The higher the top of your jump was, the harder it hits, the wider it reaches and the louder it lands; from less than 3 m it does nothing."},
	"scripture": {"team": "angel", "label": "Holy Scripture", "cooldown": 7.0,   # (nerfed Nov 25: was 5)
		"desc": "Hurl a heavy holy book that heat-seeks the nearest demon ahead of it (a Minion fools it too). Wherever it lands it SMITES: a pillar of holy light that hurts every demon within 4 m, knocks them back, locks their skills for a moment and scatters the props. Lob it into a suspicious pile! A direct hit hurts even more."},
	"word": {"team": "angel", "label": "Holy Word", "cooldown": 8.0,
		"desc": "Shout a holy word down your crosshair, up to 45 m away. Any demon it hits while flying (more than 2 m up) is struck out of the sky: it drops like a stone, can't fly again until it lands, and is stunned stiff for half a second."},
	"kick": {"team": "angel", "label": "Holy Kick", "cooldown": 4.0,
		"desc": "Boot a demon, disguised or not, away from you for 20 damage, so it can't rush you up close. Kick it into something solid and it takes 12 more. With no demon in reach, the nearest loose prop goes flying instead."},
	# (Ted's wife, Dec 14: "a hatred neutralizer skill for angels that completely wipes out the demon's hatred... When an
	# angel uses this new skill, he incurs a two second exhausted debuff". Numbers are first guesses.)
	"neutralize": {"team": "angel", "label": "Hatred Neutralizer", "cooldown": 12.0,
		"desc": "Fire a short pulse of quenching holy light down your crosshair (about 10 m). Every demon it washes over loses ALL its Hatred: no flying, no Hatred skills until it fills back up (at the usual rate, or fast if it has a Hatred Surge). It costs you: for 2 seconds afterwards you're exhausted, with no blessing stamina and no throwing."},
	# (Ted, Dec 31: "desperately flapping its fairly useless wings to hover for a couple seconds and get a good look around", "need a better name")
	"hover": {"team": "angel", "label": "Wing and a Prayer", "cooldown": 9.0,
		"desc": "Jump higher than you should and flap for dear life: your wings hold you up there for 2.5 seconds, long enough for a good look around, and you can throw from up there. Press it in mid-air for one more push up. Crouch to give up early. Everybody near can hear you flap."},
	# (Ted, Dec 31: "might replace the vacuum orb"; both are in until he has tried them)
	"chains": {"team": "angel", "label": "Righteous Chains", "cooldown": 9.0,
		"desc": "Golden chains shoot up out of the ground where you aim, up to 18 m away, and stay for 4 seconds. Every demon within 3.5 m of the middle, disguised or not, drags along at a third of its speed and can't fly off. They never tell you whether they have hold of one: watch for something crawling away."},
	# Not pickable: the second half of Holy Leap.
	"stomp": {"team": "angel", "label": "Cloud Stomp", "cooldown": 0.0, "part_of": "leap"},
	# ---- demons ----
	"fly": {"team": "demon", "label": "Fly", "cooldown": 0.0, "hold": true,
		"desc": "Hold the key to rise, spending Hatred (about 5-6 seconds from full). Let go and you fall. No fall damage."},
	"minion": {"team": "demon", "label": "Minion", "cooldown": 2.0, "hatred": 30.0,
		"desc": "Press to quietly put a decoy where your crosshair is: a copy of you, or, while you're disguised, some other prop from this map. Hold the key to steer it: it walks to the ground under your crosshair. It moves like a real player and bumps into things; hits on it look and sound like hits on a demon, but it's flimsy and pops after a hit or two (or 20 seconds). One at a time."},
	"teleport": {"team": "demon", "label": "Teleport", "cooldown": 12.5, "hatred": 60.0,
		"desc": "Blink to where your crosshair points, up to 20 m away (further than that: as far as you can go that way). Very expensive."},
	"fire": {"team": "demon", "label": "Hellfire", "cooldown": 2.0, "hatred": 35.0,
		"desc": "Fling a fireball from your hands; where it lands, fire burns for 6 seconds and splashes out into a few more pools around it. Angels caught in it are slowed, stagger about and can barely see straight. Costs Hatred, and the fireball shows where it came from."},
	"fear": {"team": "demon", "label": "Fear", "cooldown": 7.5, "hatred": 55.0,
		"desc": "Let out a hellish shriek. Every angel within 10 m panics for 2 seconds, whichever way they're looking, unless there's a wall between you: they run off in a blind scatter, away from you, and their aim shakes all over the place (they can still throw, swing and use skills, good luck hitting anything)."},
	# (Ted, Dec 17: "The demon pours out liquid fire wherever they're standing, or running"; "a cloud of dust floating above
	# the ground". Every number of both is a first guess.)
	"pour": {"team": "demon", "label": "Liquid Fire", "cooldown": 9.0, "hatred": 40.0,
		"desc": "Pour liquid fire out from under you for 4 seconds: it pools where you stand and leaves a burning trail wherever you run. An angel who sets foot in it loses ALL their Blessing at once, and it comes back slowly until 2 seconds after they're out. It burns for 6 seconds, and angels can jump over it."},
	"powder": {"team": "demon", "label": "Blinding Powder", "cooldown": 10.0, "hatred": 35.0,
		"desc": "Leave a cloud of glittering dust hanging in the air where you are, for 8 seconds. It goes off in the face of any angel who walks into it: a fiery flash, and their whole screen goes white, then slowly comes back. Each cloud gets each angel once."},
	# (Ted, Dec 31: "converts to a hellhound and crawls on all fours", "need a better name", "a decent cd since this could create an imbalance")
	"hound": {"team": "demon", "label": "Hound Out of Hell", "cooldown": 14.0, "hatred": 30.0,
		"desc": "Drop on all fours and bolt: for 4 seconds you run a fifth faster, and you're so low that most of what they throw goes over your back. Disguised, you turn back into yourself first. No flying on four legs. Become a prop and it's over."},
	# (Ted, Dec 31: "Change into the exact skin of a random Angel in the lobby. You can shoot blessings, but you can't do any damage, but you certainly hide
	# well! It should last 8 seconds maybe?")
	"guise": {"team": "demon", "label": "Skin Swap", "cooldown": 20.0, "hatred": 35.0,
		"desc": "For 8 seconds you look exactly like one of the angels, picked at random: their outfit, their name over your head, their blessing in your hand. Left click throws it, and it hurts nobody. Your own side still sees you. Any other demon trick and it's over. What they throw still hurts."},
}

# What somebody new starts with: the first key, then right click (Ted, Dec 29; until then dash and cherub, the old Possess and fly). Whoever has played has picks of their own.
const DEFAULTS := {"angel": ["cherub", "dash"], "demon": ["minion", "fly"]}

# Tuning
const CHERUB_THROW_SPEED := 11.0 # thrown from the angel's hands: lands and skids ~10-14 m away
const CHERUB_THROW_UP := 3.0
# What everything an angel hits a demon with does now, of what it did until Dec 28 (a round was over too soon for the demons). This one number for all of
# them, the numbers below are the old ones. First guess, one clear step: a demon in their own body takes five blessings, not four, and four swings, not three.
const ANGEL_DAMAGE := 0.8
const BLESSING_DAMAGE := int(25 * ANGEL_DAMAGE + 0.5)   # (projectile.gd)
const CHERUB_RADIUS := 6.0       # detection radius
const CHERUB_LIFETIME := 9.0
const CHERUB_KICK_SPEED := 16.0  # how fast a blessing sends it skidding
const CHERUB_KICK_UP := 3.5
const CHERUB_CREEP_SPEED := 0.4 # m/s it drifts toward a demon it has noticed (very slowly: ~3 m in its whole life)
const CHERUB_CREEP_STOP := 1.2  # ...and it stops this close, rather than bumping into them
const CHERUB_FRICTION := 9.0     # m/s lost per second while sliding on the ground (~14 m per kick)
const LEAP_AIR_ACCEL := 40.0      # steering while leaping (normal air steering is much weaker)
const SCRIPTURE_DAMAGE := int(28 * ANGEL_DAMAGE + 0.5)   # a direct hit... (nerfed Nov 25: was 40; Nov 26: was 34)
const WORD_RANGE := 45.0           # Holy Word reaches this far down the crosshair... (first guesses, Nov 19)
const WORD_WIDTH := 2.2            # ...and catches anyone within this of the line (a shout, not a sniper shot; 1.6 was too exact: Ted, Jan 1. A guess)
const WORD_MIN_HEIGHT := 2.0       # only fliers this high off the ground get struck down
const WORD_STUN := 0.5             # seconds they're frozen stiff
const WORD_DROP_SPEED := 12.0      # they get slammed downward this fast
const SEEK_RANGE := 14.0           # Holy Scripture heat-seeks the nearest demon (or Minion!) this close to the book...
const SEEK_CONE := 1.2             # ...and within this many radians (~70 degrees) of where it's heading
const SMITE_RADIUS := 4.0          # ...and wherever it lands, a holy blast hurts every demon this close (first guesses, Nov 18)
const SMITE_DAMAGE := int(20 * ANGEL_DAMAGE + 0.5)      # ...this much in the middle (nerfed Nov 25: was 30; Nov 26: was 25)
const SMITE_MIN_DAMAGE := int(6 * ANGEL_DAMAGE + 0.5)   # ...at least this much at the edge (was 10, then 8)
const SMITE_LOCKOUT := 1.5         # ...and their skills (and flying) are locked this long
const SMITE_PUSH := 2.5            # m it shoves them outward
const SCRIPTURE_SPEED := 24.0
const SCRIPTURE_GRAVITY := 14.0
const KICK_RANGE := 3.3           # (Ted: "the range is not great, so please slightly increase": it was 2.8)
const FEAR_RADIUS := 10.0
const FEAR_TIME := 2.0
const FEAR_SHAKE := 1.6           # how hard a panicking angel's aim shakes (radians/second)
const KICK_PUSH := 7.0            # how far a kicked demon flies
const KICK_DAMAGE := int(25 * ANGEL_DAMAGE + 0.5)   # (Ted: "it doesn't do enough damage": it was 20, so 16)
const KICK_SLAM := int(15 * ANGEL_DAMAGE + 0.5)     # ...and this much more when it ends against something solid (Ted). First guesses
# Flying Dash (Ted, Nov 28: "a little weak": further, and it hurts a demon you run into). First guesses.
const DASH_DAMAGE := int(20 * ANGEL_DAMAGE + 0.5)   # a punch on the way through
const DASH_HIT_REACH := 1.5       # how near your chest must pass to a demon's middle
const DASH_HIT_TIME := 0.65       # seconds after the dash starts in which it can land
const DASH_PUSH := 3.0            # ...and how far it knocks the demon on
const STOMP_SPEED := 30.0
const STOMP_RADIUS := 5.0        # everything within this of where you land gets hurt (from an ordinary leap; Dec 13, "a bit too large": was 6)...
# (Ted, Nov 28: "the further the fall, the more damage, louder noise, and bigger radius of effect", and "you
# should have to be at a minimum height before it does any damage at all, so the angel can't just hop stomp".
# Damage and noise already grew with the drop; the reach was fixed and any hop counted. First guesses.)
const STOMP_MIN_DROP := 3.0       # come down less than this and it hurts nobody
const STOMP_MIN_RADIUS := 3.0     # the reach from the lowest drop that counts... (Dec 13: was 3.5)
const STOMP_MAX_RADIUS := 7.5     # ...and from STOMP_FULL_HEIGHT or higher (Dec 13: was 9)
const STOMP_DAMAGE := int(25 * ANGEL_DAMAGE + 0.5)      # ...this much right in the middle, from an ordinary leap
const STOMP_MIN_DAMAGE := int(5 * ANGEL_DAMAGE + 0.5)   # ...at least this much at the very edge
const STOMP_BASE_HEIGHT := 5.0    # an ordinary leap comes down from about this high
const STOMP_FULL_HEIGHT := 15.0   # from this high up (or more): double damage
const STOMP_PUSH := 2.0           # m it shoves the demons it hurts (moved from main.gd for the Custom rules)
const STOMP_STUN := 1.0           # s they can't use skills ("STUNNED!")
# Skin Swap (Dec 31; Ted's guess)
const GUISE_TIME := 8.0           # s
# Hound Out of Hell (Dec 31; first guesses)
const HOUND_TIME := 4.0           # s on all fours
const HOUND_SPEED := 1.2          # times as fast as on two legs
# Righteous Chains (Dec 31; first guesses)
const CHAINS_REACH := 18.0        # m: how far away they can come up
const CHAINS_RADIUS := 3.5        # m around the middle
const CHAINS_TIME := 4.0          # s they stay
const CHAINS_SLOW := 0.65         # the share of its speed a demon in them loses
# Wing and a Prayer (Dec 31; first guesses)
const HOVER_RISE := 3.5           # m it takes you up, from the ground or from wherever you are
const HOVER_TIME := 2.5           # s it holds you there, once up
const HOVER_SINK := 0.25          # m/s you come down meanwhile, for all your flapping
const HOVER_BOB := 0.6            # m/s up and down with every beat
const HOVER_STEER := 0.5          # of walking speed: all you can do up there is drift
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
const FIRE_SPLASH_OFF_WALL := 0.4 # ...or lights this far short of the wall in its way (first guess)
const FIRE_SLOW := 0.6            # angels in fire move at 60% speed
const FIRE_BLESSING_BURN := 45.0  # blessing stamina burned per second while burning: only with the Custom rule "Hellfire
                                  # drains Blessing" on (Ted, Dec 13: off as standard; the Hatred and slowing stay)
# Liquid Fire and Blinding Powder (Dec 18; first guesses)
const POUR_TIME := 4.0            # seconds it keeps pouring out of them
const POUR_STEP := 0.8            # m between the puddles of a trail
const POUR_RADIUS := 0.95         # a puddle, middle to edge...
const POUR_FIRST := 1.4           # ...the one where they stood when it began is this much wider
const POUR_LIFETIME := 6.0
const POUR_MAX_DROP := 3.0        # flying higher than this above the ground, it burns out before it lands
const POUR_REACH_UP := 0.6        # feet higher than this above a puddle are clear of it (so it can be jumped)
const SCALD_TIME := 2.0           # Blessing comes back slowly for this long after stepping out...
const SCALD_REGEN := 0.35         # ...at this share of the usual rate
const SCALD_HOST_SLACK := 0.2     # the host's own copy of it ends this much early (the angel hears of it a moment late)
const POWDER_RADIUS := 2.0
const POWDER_HEIGHT := 1.2        # its middle hangs this high above the ground
const POWDER_LIFETIME := 8.0
const POWDER_ARM := 0.3           # seconds before a fresh cloud can go off
const BLIND_HOLD := 0.8           # seconds of nothing but white...
const BLIND_FADE := 3.0           # ...and then this long for the world to come back
const CHERUB_BURN_TIME := 1.5     # an Alarm Cherub left in Hellfire this long burns up (playtest, Nov 26; first guess)
# (Ted, Dec 13: "Vacuum ball is op": reach, pull and time each a notch down; first guesses)
const VACUUM_RADIUS := 4.5         # reach when it bursts open (Nov 18: 6 "does very little", then 8; Ted, Nov 26: about 2/3-3/4 of 8; Dec 13: was 5.5)
const VACUUM_RADIUS_END := 1.75    # ...shrinking to this by the end while the suction gets stronger (Ted, Nov 24; Dec 13: was 2)
const VACUUM_TIME := 2.5           # the vortex keeps sucking this long (was a single tug at impact; Dec 13: was 3)
const VACUUM_PULL := 7.0           # m/s it drags a demon with near its middle... (Dec 29: it was hardest at its rim, and nobody got out)
const VACUUM_PULL_GROW := 1.0      # ...plus this much more by the end, as it tightens
const VACUUM_EDGE := 0.15          # ...and this share of it at the rim of its reach: "weakest at the edges, so yes, you can power through one" (Ted, Dec 29; the numbers are first guesses)
const VACUUM_PULSE := 0.4          # how often the host looks which demons it has hold of
const VACUUM_HATRED_DRAIN := 40.0  # the first time it catches a demon...
const VACUUM_PULSE_DRAIN := 5.0    # ...and every yank after that
const VACUUM_LOCKOUT := 2.0        # seconds a vacuumed demon can't use skills or fly, after the vortex lets go
# Hatred Neutralizer (Dec 14; first guesses): a short pulse down the crosshair from the angel's chest.
const NEUTRALIZE_RANGE := 10.0     # how far it reaches...
const NEUTRALIZE_WIDTH := 1.5      # ...and how near the line a demon's middle must be (a wash of light, not a needle)
const NEUTRALIZE_EXHAUST := 2.0    # seconds the angel is exhausted afterwards: no blessing stamina, no throwing
const NEUTRALIZE_HOST_SLACK := 0.2 # the host's own copy of the exhaustion ends this much early (its clock starts late)
const MELEE_RANGE := 2.6
const MELEE_DAMAGE := int(34 * ANGEL_DAMAGE + 0.5)   # four hits on a full-health demon
const MELEE_COOLDOWN := 0.45   # (Ted: "cut the melee cooldown to about 75% of where it is": it was 0.6 from the start)


# Cloud Stomp: how much it hurts a demon this far (sideways) from where it landed,
# after coming down from this high up.
static func stomp_damage(dist: float, drop: float) -> int:
	if drop < stomp_min_drop():
		return 0   # (a hop: no stomp)
	var radius := stomp_radius(drop)
	if dist > radius:
		return 0
	var near := 1.0 - dist / radius
	var high := 1.0 + clampf((drop - STOMP_BASE_HEIGHT) / (STOMP_FULL_HEIGHT - STOMP_BASE_HEIGHT), 0.0, 1.0) * GameRules.f("stomp_damage_grow")
	return roundi(maxi(STOMP_MIN_DAMAGE, roundi(STOMP_DAMAGE * near * high)) * GameRules.f("stomp_damage") * SetBonuses.mult("stomp_damage"))


# The numbers the Custom rules change (each is the constant above as standard).
# The stomp's reach from this high, before its size rule: STOMP_RADIUS from an ordinary leap, growing (or shrinking)
# with the drop as tuned, 'grow' times as much (0: the same from any height; Ted, Dec 13).
static func _stomp_reach(drop: float, grow: float) -> float:
	var r := STOMP_RADIUS
	if drop < STOMP_BASE_HEIGHT:
		r = lerpf(STOMP_MIN_RADIUS, STOMP_RADIUS, clampf((drop - STOMP_MIN_DROP) / (STOMP_BASE_HEIGHT - STOMP_MIN_DROP), 0.0, 1.0))
	else:
		r = lerpf(STOMP_RADIUS, STOMP_MAX_RADIUS, clampf((drop - STOMP_BASE_HEIGHT) / (STOMP_FULL_HEIGHT - STOMP_BASE_HEIGHT), 0.0, 1.0))
	return maxf(STOMP_RADIUS + (r - STOMP_RADIUS) * grow, 0.5)


# How far a stomp hurts, coming down from this high (an ordinary leap if not said).
static func stomp_radius(drop := STOMP_BASE_HEIGHT) -> float:
	return _stomp_reach(drop, GameRules.f("stomp_radius_grow")) * GameRules.f("stomp_radius")


# How far it bumps props (a little past where it hurts, as standard).
static func stomp_prop_radius(drop := STOMP_BASE_HEIGHT) -> float:
	return _stomp_reach(drop, GameRules.f("stomp_props_grow")) * 1.2 * GameRules.f("stomp_props")


# How loud it lands (dB on top of the landing sound): louder from higher up; the reach rule moves how far off
# it's heard (x2: as loud twice as far away).
static func stomp_sound_db(drop: float) -> float:
	var k := clampf(drop / STOMP_FULL_HEIGHT, 0.0, 1.0)
	return 1.0 + 5.0 * k * GameRules.f("stomp_sound_grow") + linear_to_db(GameRules.f("stomp_sound"))


static func stomp_min_drop() -> float:
	return GameRules.f("stomp_min_drop")


static func stomp_push() -> float:
	return STOMP_PUSH * GameRules.f("stomp_push")


static func stomp_stun() -> float:
	return STOMP_STUN * GameRules.f("stomp_stun")


static func dash_damage() -> int:
	return roundi(DASH_DAMAGE * GameRules.f("dash_damage") * SetBonuses.mult("dash_damage"))


# How fast (and so how far) the Flying Dash goes, x standard.
static func dash_speed_mult() -> float:
	return GameRules.f("dash_speed") * SetBonuses.mult("dash_travel")


# How near the dasher's chest must pass a demon's middle to punch it.
static func dash_hit_reach() -> float:
	return DASH_HIT_REACH * SetBonuses.mult("dash_reach")


static func melee_damage() -> int:
	return roundi(MELEE_DAMAGE * GameRules.f("melee_damage") * SetBonuses.mult("melee_damage"))


static func kick_range() -> float:
	return KICK_RANGE * GameRules.f("kick_range")


static func kick_damage(slammed := false) -> int:
	return roundi(KICK_DAMAGE * GameRules.f("kick_damage") + (KICK_SLAM * GameRules.f("kick_slam") if slammed else 0.0))


static func guise_time() -> float:
	return GUISE_TIME * GameRules.f("guise_time")


static func hound_time() -> float:
	return HOUND_TIME * GameRules.f("hound_time")


static func hound_speed() -> float:
	return 1.0 + (HOUND_SPEED - 1.0) * GameRules.f("hound_speed")


static func chains_reach() -> float:
	return CHAINS_REACH * GameRules.f("chains_reach")


static func chains_radius() -> float:
	return CHAINS_RADIUS * GameRules.f("chains_radius")


static func chains_time() -> float:
	return CHAINS_TIME * GameRules.f("chains_time")


static func chains_slow() -> float:
	return clampf(CHAINS_SLOW * GameRules.f("chains_slow"), 0.0, 0.95)


static func hover_time() -> float:
	return HOVER_TIME * GameRules.f("hover_time")


# How fast you leave the ground for it (m/s), with things falling at `pull` m/s2: as high up, whatever the rules make of gravity.
static func hover_launch(pull: float) -> float:
	return sqrt(2.0 * maxf(pull, 0.01) * HOVER_RISE * GameRules.f("hover_rise"))


static func word_range() -> float:
	return WORD_RANGE * GameRules.f("word_range") * SetBonuses.mult("word_range")


static func word_stun() -> float:
	return WORD_STUN * GameRules.f("word_stun") * SetBonuses.mult("word_stun")


# How long a Hellfire pool burns (before a splash pool's own rule).
static func fire_lifetime() -> float:
	return FIRE_LIFETIME * GameRules.f("fire_time") * SetBonuses.mult("fire_time")


# How long a vacuumed demon stays locked after the vortex lets go.
static func vacuum_lockout() -> float:
	return VACUUM_LOCKOUT * GameRules.f("vacuum_lock") * SetBonuses.mult("vacuum_lock")


static func dash_push() -> float:
	return DASH_PUSH * GameRules.f("dash_push")


static func smite_lockout() -> float:
	return SMITE_LOCKOUT * GameRules.f("smite_lock")


# Hatred a demon earns each second an angel stands in its fire (Ted, Dec 13: "the hatred surge... is still good").
static func fire_hatred() -> float:
	return NAUGHTY_FIRE_PER_SEC * GameRules.f("fire_hatred")


# Blessing stamina burned per second while burning: none unless the Custom rule is on (Ted, Dec 13).
static func fire_blessing_burn() -> float:
	return FIRE_BLESSING_BURN * GameRules.f("fire_drain_rate") if GameRules.on("fire_drain") else 0.0


static func vacuum_time() -> float:
	return VACUUM_TIME * GameRules.f("vacuum_time") * SetBonuses.mult("vacuum_time")


# How hard it drags a demon near its middle, m/s, 'power' 0 (just opened) .. 1 (the end). (Less further out: vortex.gd _demon_speed.)
static func vacuum_pull(power: float) -> float:
	return (VACUUM_PULL + VACUUM_PULL_GROW * power) * GameRules.f("vacuum_pull")


static func pour_time() -> float:
	return POUR_TIME * GameRules.f("pour_time")


static func pour_radius() -> float:
	return POUR_RADIUS * GameRules.f("pour_size")


static func pour_lifetime() -> float:
	return POUR_LIFETIME * GameRules.f("pour_life")


static func scald_time() -> float:
	return SCALD_TIME * GameRules.f("scald_time") * SetBonuses.mult("scald_time")


# Share of the usual rate Blessing comes back at while scalded (the rule scales how much is taken off it).
static func scald_regen() -> float:
	return clampf(1.0 - (1.0 - SCALD_REGEN) * GameRules.f("scald_slow") * SetBonuses.mult("scald_slow"), 0.0, 1.0)


static func powder_radius() -> float:
	return POWDER_RADIUS * GameRules.f("powder_size")


static func powder_lifetime() -> float:
	return POWDER_LIFETIME * GameRules.f("powder_life")


static func blind_hold() -> float:
	return BLIND_HOLD * GameRules.f("blind_hold") * SetBonuses.mult("blind_hold")


static func blind_fade() -> float:
	return BLIND_FADE * GameRules.f("blind_fade") * SetBonuses.mult("blind_fade")


# What a blinded angel sees with `left` seconds to go, the last `fade` of them the coming back: x how white (1: nothing
# else), y how grey what's behind it is. The white thins first; the colours are the last thing to return.
static func blind_look(left: float, fade: float) -> Vector2:
	if left <= 0.0:
		return Vector2.ZERO
	var k := clampf(left / maxf(fade, 0.01), 0.0, 1.0)
	return Vector2(smoothstep(0.1, 1.0, k), smoothstep(0.0, 0.6, k))


static func neutralize_range() -> float:
	return NEUTRALIZE_RANGE * GameRules.f("neutralize_range") * SetBonuses.mult("neutralize_range")


static func exhaust_time() -> float:
	return NEUTRALIZE_EXHAUST * GameRules.f("neutralize_exhaust")


# Is a demon's middle `mid` caught by a Hatred Neutralizer pulse from `from` along `aim` (normalized)?
static func in_neutralize_beam(from: Vector3, aim: Vector3, mid: Vector3) -> bool:
	var along := (mid - from).dot(aim)
	if along < -0.5 or along > neutralize_range():
		return false
	# (the pulse widens a little as it goes: 60% of its width at the hand, all of it at the far end)
	var w := NEUTRALIZE_WIDTH * lerpf(0.6, 1.0, clampf(along / neutralize_range(), 0.0, 1.0))
	return (from + aim * along).distance_to(mid) <= w


static func teleport_range() -> float:
	return TELEPORT_RANGE * GameRules.f("teleport_range") * SetBonuses.mult("teleport_range")


static func cherub_radius() -> float:
	return CHERUB_RADIUS * GameRules.f("cherub_radius")


static func cherub_lifetime() -> float:
	return CHERUB_LIFETIME * GameRules.f("cherub_time")


static func smite_radius() -> float:
	return SMITE_RADIUS * GameRules.f("smite_radius")


static func fear_radius() -> float:
	return FEAR_RADIUS * GameRules.f("fear_radius") * SetBonuses.mult("fear_radius")


static func fear_time() -> float:
	return FEAR_TIME * GameRules.f("fear_time") * SetBonuses.mult("fear_time")


# The longest panic an angel's game accepts (player.scare): room for any set's longer panic, whoever sends it.
static func fear_time_most() -> float:
	return FEAR_TIME * GameRules.f("fear_time") * SetBonuses.most("fear_time")


static func fire_linger() -> float:
	return FIRE_LINGER * GameRules.f("fire_linger")


# The longest burning an angel's game accepts (net_game.gd s_burn): a Fire Burst's, twice as long as Hellfire's.
static func burn_time_most() -> float:
	return fire_linger() * 2.0


static func vacuum_radius() -> float:
	return VACUUM_RADIUS * GameRules.f("vacuum_radius")


static func vacuum_radius_end() -> float:
	return VACUUM_RADIUS_END * GameRules.f("vacuum_radius")


static func minion_lifetime() -> float:
	return MINION_LIFETIME * GameRules.f("minion_time") * SetBonuses.mult("minion_time")


static func minion_health() -> float:
	return MINION_HEALTH * GameRules.f("minion_health")


static func label(id: String) -> String:
	return SKILLS[id]["label"] if SKILLS.has(id) else "-"


const FULL_BAR := 100.0   # (player.gd's HATRED_MAX)


# Never more than the whole bar, whatever the rules say: a skill nobody can ever pay for only looked broken.
static func hatred_cost(id: String) -> float:
	return minf(SKILLS[id].get("hatred", 0.0) * GameRules.hatred_mult(id), FULL_BAR) if SKILLS.has(id) else 0.0


# (team ahead, Dec 13: the team that's behind may have shorter cooldowns; `lenient` is the host's check, which also
# allows a help that went a moment ago)
static func cooldown(id: String, lenient := false) -> float:
	if not SKILLS.has(id):
		return 0.0
	var team: String = SKILLS[id].get("team", "")
	return SKILLS[id]["cooldown"] * GameRules.cooldown_mult(id) * SetBonuses.cooldown_mult(id) * (TeamLean.allow_cooldown(team) if lenient else TeamLean.cooldown_mult(team))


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
		if typeof(id) != TYPE_STRING:
			continue   # (anything can be in a file, or come from a changed game)
		if id == "possess":
			id = _for_possess(wanted)
		if id == "chicken":
			id = "cherub"   # renamed in 0.4
		if id == "grapple":
			id = "dash"     # the hook became the Flying Dash
		if id == "vanish":
			id = "minion"   # Invisibility became a power-up in 0.5.2
		if SKILLS.has(id) and SKILLS[id]["team"] == team \
				and not SKILLS[id].has("part_of") and not id in out:
			out[i] = id
	return out


# Possess is gone, and Skin Swap has its place (Ted, Jan 1 2027): on the same key for whoever had it picked. With Skin Swap on the other key already,
# it is the first of what everybody starts with that isn't picked as well.
static func _for_possess(wanted: Array) -> String:
	for id: String in ["guise"] + DEFAULTS["demon"]:
		if not id in wanted:
			return id
	return ""


# Two of `pool` by chance, on whichever key (fewer, if there are fewer): not the same pair as `last` again, where there is another.
static func draw(pool: Array, last: Array, rng: RandomNumberGenerator) -> Array:
	var out := ["", ""]
	for tries in 30:
		var left := pool.duplicate()
		for i in mini(2, pool.size()):
			out[i] = left.pop_at(rng.randi_range(0, left.size() - 1))
		if pool.size() < 3 or not out.all(func(id): return id in last):
			break
	return out


# ---------- skills the host has switched off for the room (Dec 28: game_rules.gd "skills_off") ----------

# What somebody has of their two picks in a room with these off: an empty place for each that is.
static func without(picks: Array, off: Dictionary) -> Array:
	return picks.map(func(id): return "" if off.get(id, false) else id)


# Picked anew in such a room (`now_picked`, the shrine). A pick of theirs that is off here stays theirs, in the place it had, unless
# something else was put there: only this room goes without it.
static func with_own(own: Array, now_picked: Array, off: Dictionary) -> Array:
	var out := now_picked.duplicate()
	for i in mini(own.size(), out.size()):
		if out[i] == "" and off.get(own[i], false) and not own[i] in out:
			out[i] = own[i]
	return out
