# Game rules (Ted, Nov 26: "a standard settings, and then custom settings, for things like gravity, stamina
# refresh rate, damage, range of effects, number of hellfire pools, and even whether those powerups can
# spawn... Each power-up should be toggleable"). Picked in the lobby by the host (or from the main menu for
# practice): Standard is the game as tuned; Custom is whatever's set in the Game rules panel (saved).
# Online, the host's rules are sent to everyone at the start of each round (s_rules), so all the games
# agree; anything from the network goes through clean() first.
#
# Nov 27 (Ted: "it will need multiple tabs... General... Demons only... Angels... every Skill as well as each
# Power-Up"): every rule lives in RULES, tagged with its tab and section, and main.gd builds the tabs from it.
# To add a rule: add a line here, then use GameRules.f("key") where the number is used (a multiplier rule is
# 1.0 as standard, so standard play never changes). Every standard value is the game as tuned; the ranges are
# first guesses. One exception: demon_size is 1.1 as standard (Ted, Dec 16: testers wanted to see the demon skins
# better; 1.1 keeps demons through the gaps angels can't use, which stop fitting past about 1.18).
extends RefCounted

const POWERUP_KINDS := ["sense", "quick_throw", "quick_skills", "quick_run", "fast_hatred", "fire_burst", "heal", "vanish"]
# The skills a host can switch off for the room (Dec 28: "skills_off"). skills.gd has them all, but it loads this script, so they
# are written down here as well; tests/test_rules.gd compares the two.
const SKILL_IDS := ["dash", "cherub", "vacuum", "leap", "scripture", "word", "kick", "neutralize", "hover", "chains",
		"fly", "minion", "teleport", "fire", "fear", "pour", "powder", "hound", "guise", "possess"]

# Dec 13 (Ted: "I want that to be very customizable... damage, radius, cooldowns, how long effects remain"): the
# skills got their own two tabs, every skill a fold-open section (main.gd), and many more numbers each.
const TABS := [["general", "General"], ["demons", "Demons"], ["angels", "Angels"], ["skills", "Angel skills"],
		["dskills", "Demon skills"], ["powerups", "Power-ups"]]

# How a number shows: "x" a multiplier (x1 = standard), "s" seconds, "m" metres, "n" a plain count,
# "%" a share, "check" an on/off box (standard: RULES[k][6], true or false).
# key -> [tab, section, label, min, max, step, standard, unit, help]
# A "choice" rule's min/max/step are unused: its standard is an index into CHOICES[key].
const RULES := {
	# ---------------- General ----------------
	"gravity": ["general", "World", "Gravity", 0.4, 2.0, 0.1, 1.0, "x", "How hard everyone falls (x1 = standard). Lower: floaty, high jumps."],
	"weather": ["general", "World", "Weather", 0, 0, 0, 0, "choice", "Use each map's own weather, or force one for every map."],
	"time": ["general", "World", "Time of day", 0, 0, 0, 0, "choice", "Use each map's own time of day, or force one."],
	"cycle": ["general", "World", "Day / night cycle", 0, 0, 0, 0, "choice", "Use each map's own setting, or force the cycle off or to a length."],
	# (Dec 28: the host says how many. net_game.gd angels_for; never everybody, and not when somebody plays alone)
	"angels": ["general", "Teams", "Angels at the start", 0, 8, 1, 0, "n", "How many players start the round as angels. By itself: about one for every three. At least one always starts as a demon."],
	"blast": ["general", "Everyone", "Blast range", 0.5, 2.5, 0.25, 1.0, "x", "Multiplies how far blasts reach (x1 = standard): an explosive prop going off (a TNT crate, dynamite or a powder keg dazes angels within 6 m, and shoves props and breaks windows a little further), the Fire Burst power-up (7 m), and how far Hellfire's extra splash pools hop from the first one (2.5 to 5 m)."],
	"brush": ["general", "Everyone", "Pushing through plants", 0.0, 1.5, 0.1, 1.0, "x", "How much bushes, ferns, reeds and other leafy things slow you down as you push through them (x0: not at all). Hedges are solid."],
	"lava_slow": ["general", "Everyone", "Lava slows angels", 0.0, 0.8, 0.05, 0.4, "%", "The share of their speed lava takes from angels who run through it (standard: 40%. 0: lava is just ground)."],
	"holy_slow": ["general", "Everyone", "Holy water slows demons", 0.0, 0.8, 0.05, 0.4, "%", "The share of their speed holy water takes from demons who run through it, as themselves or as a prop (standard: 40%. 0: just ground)."],
	"knock": ["general", "Everyone", "Prop shoves", 0.25, 3.0, 0.25, 1.0, "x", "How far bumping into props and blasts send them sliding."],
	# (team ahead, Dec 13: team_lean.gd; the help sizes there are x1 here)
	"lean_on": ["general", "Team ahead", "Help the team that's behind", 0, 0, 0, true, "check", "From halfway through the exorcising the game says which team is ahead (Angels' Grace or Demonic Presence) and gives the team that's behind 1 to 3 small helps (more the further behind). Untimed test rounds never do."],
	"lean_helps": ["general", "Team ahead", "...most helps at once", 0, 3, 1, 3, "n", "The most helps the team that's behind can have at once (0: none, just the sky and the line that says who's ahead)."],
	"lean_boost": ["general", "Team ahead", "...help strength", 0.25, 3.0, 0.25, 1.0, "x", "How big each help is (x1: +10% running stamina refill, 10% shorter skill cooldowns, +5% speed, +15% Blessing or Hatred refill)."],
	"lean_sky": ["general", "Team ahead", "Sky shows who's ahead", 0, 0, 0, true, "check", "The sky slowly warms to gold while the angels are ahead, or dims to an ember haze while the demons are."],
	# (Ted, Dec 17: full sets give their team a small bonus, on as standard: set_bonuses.gd)
	"set_bonuses": ["general", "Set bonuses", "Full sets give team bonuses", 0, 0, 0, true, "check", "A player wearing a whole matching set with its own crown and blessing or flame (the sets that show an aura) gives their team that set's small bonus for as long as it's worn, or weakens one of the other team's skills. The same set worn twice counts once; different sets add up. The bonuses are listed by set name as the round starts and under the roster (Tab)."],
	# ---------------- Demons ----------------
	"demon_health": ["demons", "Body", "Starting health", 0.5, 3.0, 0.1, 1.0, "x", "How much a demon can take before it's exorcised (x2: twice the hits)."],
	"demon_size": ["demons", "Body", "Size", 0.6, 1.6, 0.05, 1.1, "x", "How big a demon is out of disguise (x1.1, the standard: 66% of an angel; above about 1.18 a demon no longer fits the gaps only demons can use). Disguises keep the prop's size."],
	# (Ted: "make it adjustable, how long it takes to convert back to a demon from a prop"; it was 0.6 s, and 0.54 is 90 % of that)
	"hold_back": ["demons", "Body", "Hold to change back", 0.2, 2.0, 0.02, 0.54, "s", "How long a demon holds left click to turn back from a prop into themselves (standard: 0.54 s)."],
	"demon_speed": ["demons", "Movement", "Speed", 0.5, 1.8, 0.05, 1.0, "x", "How fast demons move, as themselves and as props."],
	"demon_jump": ["demons", "Movement", "Jump height", 0.5, 2.0, 0.1, 1.0, "x", "How high demons jump."],
	"demon_sprint": ["demons", "Movement", "Running stamina refill", 0.25, 4.0, 0.25, 1.0, "x", "How fast a demon's running stamina comes back."],
	"hatred_regen": ["demons", "Hatred", "Hatred refill", 0.25, 4.0, 0.25, 1.0, "x", "How fast Hatred comes back (it pays for flying and skills)."],
	"fly_drain": ["demons", "Flying", "Hatred used flying", 0.25, 3.0, 0.25, 1.0, "x", "How fast flying burns Hatred (x0.5: twice as long in the air)."],
	# (Ted, Dec 20: "Sprint mixed with Hatred for flying is probably a bit OP... it should burn through the Sprint much
	# faster if you're flying too". x3 is a first guess: 1.5 s of it from full, 4.5 s on the ground)
	"fly_sprint": ["demons", "Flying", "Running stamina used flying", 1.0, 6.0, 0.5, 3.0, "x", "How much faster running stamina goes when a demon runs and flies at once (x1: no faster than on the ground)."],
	"fly_lift": ["demons", "Flying", "Lift-off strength", 0.5, 2.0, 0.1, 1.0, "x", "How hard flying pushes up against gravity (higher: quicker lift-off, gravity matters less)."],
	"fly_rise": ["demons", "Flying", "Top climbing speed", 0.5, 2.0, 0.1, 1.0, "x", "How fast a demon can climb while flying."],
	"demon_pitch": ["demons", "Voice", "Voice pitch", 0.6, 1.6, 0.05, 1.0, "x", "Demons' taunts, higher or deeper (x0.7: a big deep voice)."],
	"still_taunt": ["demons", "Voice", "Forced taunt after sitting still", 10.0, 120.0, 5.0, 30.0, "s", "A demon that doesn't move for this long while the angels are exorcising taunts anyway, and again every time this passes."],
	# ---------------- Angels ----------------
	"damage": ["angels", "Blessings", "All angel damage", 0.25, 3.0, 0.25, 1.0, "x", "How much every angel hit on a demon does (blessings, skills, melee), on top of each one's own damage rule."],
	"blessing_damage": ["angels", "Blessings", "Blessing damage", 0.0, 3.0, 0.25, 1.0, "x", "How much a thrown blessing hurts a demon (x1: 20, five hits exorcise a demon)."],
	"throw_cost": ["angels", "Blessings", "Stamina per throw", 0.25, 3.0, 0.25, 1.0, "x", "How much blessing stamina each throw uses (x1: 10 throws from full)."],
	"throw_regen": ["angels", "Blessings", "Throwing stamina refill", 0.25, 4.0, 0.25, 1.0, "x", "How fast blessing stamina comes back."],
	"throw_speed": ["angels", "Blessings", "Blessing speed", 0.4, 2.0, 0.1, 1.0, "x", "How fast thrown blessings fly."],
	"throw_drop": ["angels", "Blessings", "Blessing drop", 0.0, 4.0, 0.25, 1.0, "x", "How much thrown blessings arc down (0: dead straight, higher: a lob)."],
	"angel_speed": ["angels", "Movement", "Speed", 0.5, 1.8, 0.05, 1.0, "x", "How fast angels move."],
	"angel_jump": ["angels", "Movement", "Jump height", 0.5, 2.0, 0.1, 1.0, "x", "How high angels jump (Leap of Faith jumps too)."],
	"angel_sprint": ["angels", "Movement", "Running stamina refill", 0.25, 4.0, 0.25, 1.0, "x", "How fast an angel's running stamina comes back."],
	"angel_size": ["angels", "Body", "Size", 0.7, 1.4, 0.05, 1.0, "x", "How big angels are."],
	"bonk_bonus": ["angels", "Body", "Whack-an-Imp bonus", 0.0, 3.0, 0.5, 1.0, "x", "How long a good game of Whack-an-Imp helps that angel as the exorcising begins (x1: 10 s of Endless Sprint, and of Quick Blessings for a really good one. x0: no bonus)."],
	"angel_pitch": ["angels", "Voice", "Voice pitch", 0.6, 1.6, 0.05, 1.0, "x", "Angels' taunts, higher or deeper."],
	# ---------------- Skills (angels) ----------------
	"cd_dash": ["skills", "Flying Dash", "Cooldown", 0.25, 3.0, 0.25, 1.0, "x", "Time before it can be used again."],
	"dash_speed": ["skills", "Flying Dash", "Dash speed", 0.5, 2.0, 0.1, 1.0, "x", "How fast (and so how far) the dash goes."],
	"dash_damage": ["skills", "Flying Dash", "Punch damage", 0.0, 3.0, 0.25, 1.0, "x", "How much it hurts a demon you dash into (x1: 16)."],
	"dash_push": ["skills", "Flying Dash", "Punch knock-back", 0.0, 3.0, 0.25, 1.0, "x", "How far the punch knocks the demon on (x1: 3 m)."],
	"cd_cherub": ["skills", "Alarm Cherub", "Cooldown", 0.25, 3.0, 0.25, 1.0, "x", "Time before it can be used again."],
	"cherub_radius": ["skills", "Alarm Cherub", "Detection range", 0.5, 2.5, 0.1, 1.0, "x", "How close a demon has to be to set it off (x1: 6 m)."],
	"cherub_time": ["skills", "Alarm Cherub", "Lasts", 0.5, 3.0, 0.25, 1.0, "x", "How long it stays (x1: 9 s)."],
	"cd_vacuum": ["skills", "Vacuum Orb", "Cooldown", 0.25, 3.0, 0.25, 1.0, "x", "Time before it can be used again."],
	"vacuum_radius": ["skills", "Vacuum Orb", "Reach", 0.5, 2.0, 0.1, 1.0, "x", "How far the vortex sucks from (x1: 4.5 m, shrinking to 1.75 m)."],
	"vacuum_time": ["skills", "Vacuum Orb", "Sucks for", 0.4, 3.0, 0.1, 1.0, "x", "How long the vortex keeps sucking (x1: 2.5 s)."],
	"vacuum_pull": ["skills", "Vacuum Orb", "Pull strength", 0.25, 2.0, 0.05, 1.0, "x", "How hard it drags demons (and props) to its middle (x1: a demon up to 7 or 8 m/s near the middle, about 1 at the rim)."],
	"vacuum_drain": ["skills", "Vacuum Orb", "Hatred drained", 0.0, 3.0, 0.25, 1.0, "x", "How much Hatred it drains from a demon caught in it."],
	"vacuum_lock": ["skills", "Vacuum Orb", "Skill lock afterwards", 0.0, 3.0, 0.25, 1.0, "x", "How long a vacuumed demon can't use skills or fly after it lets go (x1: 2 s)."],
	"cd_leap": ["skills", "Leap of Faith", "Stomp cooldown", 0.25, 3.0, 0.25, 1.0, "x", "Time before Cloud Stomp can be used again."],
	"leap_jump": ["skills", "Leap of Faith", "Jump height", 0.5, 1.6, 0.05, 1.0, "x", "How high Leap of Faith jumps go."],
	"stomp_min_drop": ["skills", "Leap of Faith", "Cloud Stomp lowest drop", 0.0, 10.0, 0.5, 3.0, "m", "Come down from less than this and the stomp does nothing (no hop-stomping)."],
	"stomp_damage": ["skills", "Leap of Faith", "Cloud Stomp damage", 0.0, 3.0, 0.25, 1.0, "x", "How much Cloud Stomp hurts (x1: 20 in the middle from an ordinary leap)."],
	"stomp_damage_grow": ["skills", "Leap of Faith", "...damage growth with height", 0.0, 3.0, 0.25, 1.0, "x", "How much more it hurts from higher up (x1: double from 15 m; 0: the same from any height)."],
	"stomp_radius": ["skills", "Leap of Faith", "Cloud Stomp damage reach", 0.5, 2.0, 0.1, 1.0, "x", "How far from where you land Cloud Stomp hurts (x1: 5 m from an ordinary leap)."],
	"stomp_radius_grow": ["skills", "Leap of Faith", "...reach growth with height", 0.0, 3.0, 0.25, 1.0, "x", "How much the damage reach grows from higher up (x1: 3 m from the lowest drop, 7.5 m from 15 m; 0: always 5 m)."],
	"stomp_props": ["skills", "Leap of Faith", "Prop bump reach", 0.0, 2.5, 0.1, 1.0, "x", "How far the landing bumps props (x1: a little past the damage reach; 0: no bumping)."],
	"stomp_props_grow": ["skills", "Leap of Faith", "...prop reach growth with height", 0.0, 3.0, 0.25, 1.0, "x", "How much the prop bump reach grows from higher up."],
	"stomp_sound": ["skills", "Leap of Faith", "Landing sound reach", 0.25, 2.5, 0.25, 1.0, "x", "How far off the landing is heard (x2: as loud twice as far away)."],
	"stomp_sound_grow": ["skills", "Leap of Faith", "...sound growth with height", 0.0, 3.0, 0.25, 1.0, "x", "How much louder it lands from higher up."],
	"stomp_push": ["skills", "Leap of Faith", "Cloud Stomp knock-back", 0.0, 3.0, 0.25, 1.0, "x", "How far it shoves the demons it hurts (x1: 2 m)."],
	"stomp_stun": ["skills", "Leap of Faith", "Cloud Stomp skill lock", 0.0, 3.0, 0.25, 1.0, "x", "How long the demons it hurts can't use skills or fly (x1: 1 s)."],
	"cd_scripture": ["skills", "Holy Scripture", "Cooldown", 0.25, 3.0, 0.25, 1.0, "x", "Time before it can be used again."],
	"scripture_damage": ["skills", "Holy Scripture", "Direct hit damage", 0.0, 3.0, 0.25, 1.0, "x", "How much the book hurts a demon it hits."],
	"smite_damage": ["skills", "Holy Scripture", "Smite damage", 0.0, 3.0, 0.25, 1.0, "x", "How much the blast where it lands hurts."],
	"smite_radius": ["skills", "Holy Scripture", "Smite reach", 0.5, 2.5, 0.1, 1.0, "x", "How far the blast reaches (x1: 4 m)."],
	"smite_lock": ["skills", "Holy Scripture", "Smite skill lock", 0.0, 3.0, 0.25, 1.0, "x", "How long smitten demons can't use skills or fly (x1: 1.5 s)."],
	"cd_word": ["skills", "Holy Word", "Cooldown", 0.25, 3.0, 0.25, 1.0, "x", "Time before it can be used again."],
	"word_range": ["skills", "Holy Word", "Range", 0.5, 2.0, 0.1, 1.0, "x", "How far the shout reaches (x1: 45 m)."],
	"word_stun": ["skills", "Holy Word", "Stun", 0.0, 4.0, 0.25, 1.0, "x", "How long a struck demon is frozen (x1: half a second)."],
	"cd_kick": ["skills", "Holy Kick", "Cooldown", 0.25, 3.0, 0.25, 1.0, "x", "Time before it can be used again."],
	"kick_range": ["skills", "Holy Kick", "Range", 0.5, 2.0, 0.1, 1.0, "x", "How close a demon (or a prop) has to be (x1: 3.3 m)."],
	"kick_damage": ["skills", "Holy Kick", "Damage", 0.0, 3.0, 0.25, 1.0, "x", "How much a kick hurts (x1: 20)."],
	"kick_slam": ["skills", "Holy Kick", "Wall damage", 0.0, 3.0, 0.25, 1.0, "x", "How much more it hurts when the demon is kicked into a wall, a tree or anything else that stands fast (x1: 12 more)."],
	"kick_push": ["skills", "Holy Kick", "Push", 0.25, 3.0, 0.25, 1.0, "x", "How far a kicked demon flies (x1: 7 m)."],
	"cd_neutralize": ["skills", "Hatred Neutralizer", "Cooldown", 0.25, 3.0, 0.25, 1.0, "x", "Time before it can be used again."],
	"neutralize_range": ["skills", "Hatred Neutralizer", "Range", 0.5, 2.0, 0.1, 1.0, "x", "How far the pulse reaches (x1: 10 m)."],
	"neutralize_exhaust": ["skills", "Hatred Neutralizer", "Exhausted afterwards", 0.0, 3.0, 0.25, 1.0, "x", "How long the angel who used it has no blessing stamina and can't throw (x1: 2 s; 0: not at all)."],
	"cd_hover": ["skills", "Wing and a Prayer", "Cooldown", 0.25, 3.0, 0.25, 1.0, "x", "Time before it can be used again."],
	"hover_time": ["skills", "Wing and a Prayer", "Hovers for", 0.25, 3.0, 0.25, 1.0, "x", "How long the wings hold an angel up there (x1: 2.5 s)."],
	"hover_rise": ["skills", "Wing and a Prayer", "Height", 0.5, 2.0, 0.1, 1.0, "x", "How high up it takes an angel (x1: 3.5 m)."],
	"cd_chains": ["skills", "Righteous Chains", "Cooldown", 0.25, 3.0, 0.25, 1.0, "x", "Time before it can be used again."],
	"chains_reach": ["skills", "Righteous Chains", "Range", 0.5, 2.0, 0.1, 1.0, "x", "How far away the chains can come up (x1: 18 m)."],
	"chains_radius": ["skills", "Righteous Chains", "Size", 0.5, 2.0, 0.1, 1.0, "x", "How far around their middle they have hold of demons (x1: 3.5 m)."],
	"chains_time": ["skills", "Righteous Chains", "Lasts", 0.25, 3.0, 0.25, 1.0, "x", "How long the chains stay (x1: 4 s)."],
	"chains_slow": ["skills", "Righteous Chains", "Slowing", 0.25, 1.4, 0.05, 1.0, "x", "How much they slow a demon down (x1: it loses 65 % of its speed)."],
	"melee_damage": ["skills", "Melee (F)", "Damage", 0.0, 3.0, 0.25, 1.0, "x", "How much an angel's melee swing hurts (x1: four hits exorcise a demon)."],
	# ---------------- Skills (demons) ----------------
	"cd_minion": ["dskills", "Minion", "Cooldown", 0.25, 3.0, 0.25, 1.0, "x", "Time before it can be used again."],
	"hc_minion": ["dskills", "Minion", "Hatred cost", 0.0, 3.0, 0.25, 1.0, "x", "How much Hatred it costs."],
	"minion_time": ["dskills", "Minion", "Lasts", 0.25, 3.0, 0.25, 1.0, "x", "How long a minion lasts (x1: 20 s)."],
	"minion_health": ["dskills", "Minion", "Health", 0.25, 4.0, 0.25, 1.0, "x", "How many hits a minion takes."],
	"cd_teleport": ["dskills", "Teleport", "Cooldown", 0.25, 3.0, 0.25, 1.0, "x", "Time before it can be used again."],
	"hc_teleport": ["dskills", "Teleport", "Hatred cost", 0.0, 3.0, 0.25, 1.0, "x", "How much Hatred it costs."],
	"teleport_range": ["dskills", "Teleport", "Range", 0.5, 2.0, 0.1, 1.0, "x", "How far you can blink (x1: 20 m)."],
	"cd_fire": ["dskills", "Hellfire", "Cooldown", 0.25, 3.0, 0.25, 1.0, "x", "Time before it can be used again."],
	"hc_fire": ["dskills", "Hellfire", "Hatred cost", 0.0, 3.0, 0.25, 1.0, "x", "How much Hatred it costs."],
	"fire_radius": ["dskills", "Hellfire", "Pool size", 0.5, 2.0, 0.1, 1.0, "x", "How wide each pool of fire is (x1: 1.8 m from the middle to the edge)."],
	"fire_time": ["dskills", "Hellfire", "Fire lasts", 0.25, 3.0, 0.25, 1.0, "x", "How long the fire burns (x1: 6 s)."],
	"splashes": ["dskills", "Hellfire", "Extra splash pools", 0, 8, 1, 3, "n", "How many extra pools of fire a Hellfire splashes into around where it lands."],
	"splash_size": ["dskills", "Hellfire", "Splash pool size", 0.25, 2.0, 0.25, 1.0, "x", "How big each extra splash pool is, next to the main one."],
	"splash_time": ["dskills", "Hellfire", "Splash pools last", 0.25, 2.0, 0.25, 1.0, "x", "How long the extra splash pools burn, next to the main one."],
	"fire_linger": ["dskills", "Hellfire", "Burning after stepping out", 0.0, 3.0, 0.25, 1.0, "x", "How long an angel keeps burning after leaving the fire (x1: 2 s)."],
	"fire_slow": ["dskills", "Hellfire", "Slowing", 0.0, 2.0, 0.25, 1.0, "x", "How much fire slows angels (x1: down to 60% speed; 0: not at all)."],
	"fire_hatred": ["dskills", "Hellfire", "Hatred from roasting angels", 0.0, 4.0, 0.25, 1.0, "x", "How much Hatred the demon earns while angels stand in its fire (x1: 4 a second per angel)."],
	"fire_drain": ["dskills", "Hellfire", "Hellfire drains Blessing", 0, 0, 0, false, "check", "Angels burning in Hellfire lose blessing stamina too (off as standard)."],
	"fire_drain_rate": ["dskills", "Hellfire", "...Blessing drained", 0.25, 3.0, 0.25, 1.0, "x", "How fast it drains when that's on (x1: 45 a second, a full bar in about 2 s)."],
	"cd_fear": ["dskills", "Fear", "Cooldown", 0.25, 3.0, 0.25, 1.0, "x", "Time before it can be used again."],
	"hc_fear": ["dskills", "Fear", "Hatred cost", 0.0, 3.0, 0.25, 1.0, "x", "How much Hatred it costs."],
	"fear_radius": ["dskills", "Fear", "Reach", 0.5, 2.5, 0.1, 1.0, "x", "How close angels have to be to panic (x1: 10 m)."],
	"fear_time": ["dskills", "Fear", "Panic lasts", 0.25, 3.0, 0.25, 1.0, "x", "How long angels panic (x1: 2 s)."],
	"cd_pour": ["dskills", "Liquid Fire", "Cooldown", 0.25, 3.0, 0.25, 1.0, "x", "Time before it can be used again."],
	"hc_pour": ["dskills", "Liquid Fire", "Hatred cost", 0.0, 3.0, 0.25, 1.0, "x", "How much Hatred it costs."],
	"pour_time": ["dskills", "Liquid Fire", "Pours for", 0.25, 3.0, 0.25, 1.0, "x", "How long it keeps pouring out, so how long a trail they can run (x1: 4 s)."],
	"pour_size": ["dskills", "Liquid Fire", "Trail width", 0.5, 2.0, 0.1, 1.0, "x", "How wide the puddles are (x1: 0.95 m from the middle to the edge)."],
	"pour_life": ["dskills", "Liquid Fire", "Burns for", 0.25, 3.0, 0.25, 1.0, "x", "How long each puddle lasts (x1: 6 s)."],
	"scald_time": ["dskills", "Liquid Fire", "Slow Blessing afterwards", 0.0, 4.0, 0.25, 1.0, "x", "How long an angel's Blessing comes back slowly after stepping out (x1: 2 s)."],
	"scald_slow": ["dskills", "Liquid Fire", "...how slowly", 0.0, 1.5, 0.1, 1.0, "x", "How much it slows Blessing coming back (x1: to about a third; 0: not at all; x1.5: hardly any comes back)."],
	"cd_powder": ["dskills", "Blinding Powder", "Cooldown", 0.25, 3.0, 0.25, 1.0, "x", "Time before it can be used again."],
	"hc_powder": ["dskills", "Blinding Powder", "Hatred cost", 0.0, 3.0, 0.25, 1.0, "x", "How much Hatred it costs."],
	"powder_size": ["dskills", "Blinding Powder", "Cloud size", 0.5, 2.5, 0.1, 1.0, "x", "How big the cloud is (x1: 2 m from the middle to the edge)."],
	"powder_life": ["dskills", "Blinding Powder", "Cloud lasts", 0.25, 3.0, 0.25, 1.0, "x", "How long it hangs there (x1: 8 s)."],
	"blind_hold": ["dskills", "Blinding Powder", "All white for", 0.0, 4.0, 0.25, 1.0, "x", "How long the angel sees nothing but white (x1: 0.8 s)."],
	"blind_fade": ["dskills", "Blinding Powder", "Sight comes back over", 0.25, 3.0, 0.25, 1.0, "x", "How long the white takes to fade back to full colour (x1: 3 s)."],
	"cd_hound": ["dskills", "Hound Out of Hell", "Cooldown", 0.25, 3.0, 0.25, 1.0, "x", "Time before it can be used again."],
	"hc_hound": ["dskills", "Hound Out of Hell", "Hatred cost", 0.0, 3.0, 0.25, 1.0, "x", "How much Hatred it costs."],
	"hound_time": ["dskills", "Hound Out of Hell", "Lasts", 0.25, 3.0, 0.25, 1.0, "x", "How long a demon runs on all fours (x1: 4 s)."],
	"hound_speed": ["dskills", "Hound Out of Hell", "Extra speed", 0.0, 3.0, 0.25, 1.0, "x", "How much faster it runs (x1: a fifth faster; 0: no faster)."],
	"cd_guise": ["dskills", "Skin Swap", "Cooldown", 0.25, 3.0, 0.25, 1.0, "x", "Time before it can be used again."],
	"hc_guise": ["dskills", "Skin Swap", "Hatred cost", 0.0, 3.0, 0.25, 1.0, "x", "How much Hatred it costs."],
	"guise_time": ["dskills", "Skin Swap", "Lasts", 0.25, 3.0, 0.25, 1.0, "x", "How long a demon looks like an angel (x1: 8 s)."],
	"cd_possess": ["dskills", "Possess", "Cooldown", 0.25, 3.0, 0.25, 1.0, "x", "Time before it can be used again."],
	# ---------------- Power-ups ----------------
	"pu_rate": ["powerups", "All power-ups", "How often they turn up", 0.25, 3.0, 0.25, 1.0, "x", "x2: twice as often (demon drops and the angels' help both)."],
	"pu_life": ["powerups", "All power-ups", "Lying around for", 0.25, 3.0, 0.25, 1.0, "x", "How long a pickup nobody takes stays before it disappears (x1: 40 s)."],
	"pu_time": ["powerups", "All power-ups", "Effects last", 0.25, 3.0, 0.25, 1.0, "x", "How long every timed power-up lasts once picked up."],
	"surge_strength": ["powerups", "Hatred Surge", "Strength", 0.25, 2.0, 0.25, 1.0, "x", "How much faster Hatred refills during a surge (x1: 8 times as fast)."],
	"heal_amount": ["powerups", "Unholy Mending", "Healing", 0.25, 2.0, 0.25, 1.0, "x", "How much it heals (x1: half your starting health)."],
	"vanish_time": ["powerups", "Invisibility", "Lasts", 0.25, 3.0, 0.25, 1.0, "x", "How long a demon stays invisible (x1: 6.5 s)."],
	"burst_radius": ["powerups", "Fire Burst", "Reach", 0.5, 2.0, 0.1, 1.0, "x", "How far the burst reaches (x1: 7 m; Blast range counts too)."],
}

const CHOICES := {
	"weather": [["", "Each map's own"], ["clear", "Clear"], ["sunny_cloudy", "Sunny, some clouds"], ["cloudy", "Cloudy"],
			["fog", "Fog"], ["rain", "Rain"], ["snow", "Snow"]],
	"time": [["", "Each map's own"], ["day", "Day"], ["dusk", "Dusk"], ["night", "Night"]],
	"cycle": [[-1, "Each map's own"], [0, "Off"], [5, "5 minutes"], [10, "10 minutes"], [20, "20 minutes"], [30, "30 minutes"]],
}

static var current := standard()   # the rules in play right now


static func standard() -> Dictionary:
	var d := {}
	for k in RULES:
		d[k] = RULES[k][6]
	var p := {}
	for k in POWERUP_KINDS:
		p[k] = true
	d["powerups"] = p
	d["skills_off"] = {}   # skill id -> true
	return d


static func is_standard(d: Dictionary) -> bool:
	return clean(d) == standard()


static func is_choice(key: String) -> bool:
	return RULES[key][7] == "choice"


static func is_count(key: String) -> bool:
	return RULES[key][7] == "n"


static func is_check(key: String) -> bool:
	return RULES[key][7] == "check"


# Anything from a file or the network: every value in range, every power-up a true/false, nothing extra. What is missing or makes no
# sense is as in `usual`.
static func clean(d, usual := standard()) -> Dictionary:
	var out := usual.duplicate(true)
	if typeof(d) != TYPE_DICTIONARY:
		return out
	for k in RULES:
		var v = d.get(k)
		if is_check(k):
			if typeof(v) == TYPE_BOOL:
				out[k] = v
			elif typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
				out[k] = float(v) != 0.0
			continue
		if typeof(v) != TYPE_INT and typeof(v) != TYPE_FLOAT or not is_finite(v):
			continue   # (missing, e.g. a rule newer than the saved settings: standard)
		var r: Array = RULES[k]
		if is_choice(k):
			out[k] = clampi(int(v), 0, CHOICES[k].size() - 1)
		elif is_count(k):
			out[k] = clampi(roundi(float(v)), int(r[3]), int(r[4]))
		else:
			out[k] = snappedf(clampf(float(v), r[3], r[4]), 0.01)
	var p = d.get("powerups")
	if typeof(p) == TYPE_DICTIONARY:
		for k in POWERUP_KINDS:
			if typeof(p.get(k)) == TYPE_BOOL:
				out["powerups"][k] = p[k]
	var off = d.get("skills_off")
	if typeof(off) == TYPE_DICTIONARY:
		for id in SKILL_IDS:
			if typeof(off.get(id)) == TYPE_BOOL and off[id]:
				out["skills_off"][id] = true
	return out


static func f(key: String) -> float:
	return float(current.get(key, RULES[key][6]))


# An on/off rule.
static func on(key: String) -> bool:
	return bool(current.get(key, RULES[key][6]))


static func splashes() -> int:
	return int(current.get("splashes", 3))


# A choice rule's value ("" / -1: use the map's own).
static func choice(key: String):
	var i := clampi(int(current.get(key, 0)), 0, CHOICES[key].size() - 1)
	return CHOICES[key][i][0]


static func weather_for(map_weather: String) -> String:
	var w: String = choice("weather")
	return map_weather if w == "" else w


static func time_for(map_time: String) -> String:
	var t: String = choice("time")
	return map_time if t == "" else t


static func cycle_for(map_cycle: int) -> int:
	var c: int = choice("cycle")
	return map_cycle if c < 0 else c


# A skill's cooldown / Hatred cost multiplier, if it has one ("cd_<id>", "hc_<id>"; Cloud Stomp is Leap's).
static func cooldown_mult(skill: String) -> float:
	var key := "cd_" + ("leap" if skill == "stomp" else skill)
	return f(key) if RULES.has(key) else 1.0


static func hatred_mult(skill: String) -> float:
	var key := "hc_" + skill
	return f(key) if RULES.has(key) else 1.0


static func powerup_on(kind: String) -> bool:
	return bool(current.get("powerups", {}).get(kind, true))


# May this skill be used in the round that is on? (Cloud Stomp goes with Leap of Faith.)
static func skill_on(id: String, rules := current) -> bool:
	return not rules.get("skills_off", {}).get("leap" if id == "stomp" else id, false)


# Kinds from this list that are switched on (repeats kept, so weighting survives).
static func allowed(kinds: Array) -> Array:
	return kinds.filter(func(k): return powerup_on(k))


static func show_value(key: String, v) -> String:
	if key == "angels" and int(v) == 0:
		return "by itself"
	var unit: String = RULES[key][7]
	match unit:
		"choice":
			return str(CHOICES[key][clampi(int(v), 0, CHOICES[key].size() - 1)][1])
		"check":
			return "on" if bool(v) else "off"
		"x":
			return "x%s" % str(v)
		"s":
			return "%s s" % str(v)
		"m":
			return "%s m" % str(v)
		"%":
			return "%d%%" % roundi(float(v) * 100.0)
	return str(v)


# A rule's name where it stands by itself: "Demon jump height", "Hellfire cooldown", "Gravity".
static func name_of(k: String) -> String:
	var sec: String = RULES[k][1]
	var label: String = RULES[k][2].trim_prefix("...")   # ("...damage growth with height": Leap of Faith's)
	var name: String = label if RULES[k][0] in ["general"] or is_check(k) or sec in ["Body", "Movement", "Hatred", "Flying", "Voice", "Blessings", "All power-ups"] else "%s %s" % [sec, label.to_lower()]
	if RULES[k][0] == "demons":
		name = "Demon " + name.to_lower()
	elif RULES[k][0] == "angels" and k != "damage":
		name = "Angel " + name.to_lower()
	return name


# A short line for the lobby: what's different from standard.
static func summary(d: Dictionary) -> String:
	d = clean(d)
	if d == standard():
		return "Standard rules"
	var parts := []
	for k in RULES:
		if d[k] != RULES[k][6]:
			parts.append("%s %s" % [name_of(k), show_value(k, d[k])])
	var off := POWERUP_KINDS.filter(func(k): return not d["powerups"][k])
	if not off.is_empty():
		parts.append("%d power-up(s) off" % off.size())
	if not d["skills_off"].is_empty():
		parts.append("%d skill(s) off" % d["skills_off"].size())
	if parts.size() > 6:
		return "Custom: %s and %d more" % [", ".join(parts.slice(0, 5)), parts.size() - 5]
	return "Custom: " + ", ".join(parts)
