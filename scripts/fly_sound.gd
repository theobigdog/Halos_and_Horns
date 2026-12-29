# A demon's flight sound (Ted, Dec 13: "a more robust, rich sound. And, more importantly, it needs to make the
# sound no matter how briefly/little you press the fly button"). Two finished files (sfx.gd):
#   - the BURST, played whole on every take-off however short;
#   - the LOOP for sustained flight, seamless: it fades in under the burst and fades out smoothly on release.
# One FlySound node per flier: main.gd's own (plain AudioStreamPlayers; `source` polled every physics tick so even a
# one-tick flight is heard) and remote_player.gd's (3D players; `on` set from the flying flag already in each state
# update: no new network traffic).
extends Node3D

const Sfx = preload("res://scripts/sfx.gd")

const FADE_IN := 0.55          # seconds for the loop to come up to full under the burst
const FADE_OUT := 0.6          # ... and to die away after letting go
# How loud (dB). Dec 28: 5 m from a flying demon the roar was 7 dB louder than the angels' Flying Dash and the take-off 11 dB (measured
# as they are heard, through the game's channels), and the roar goes on and on. Now the roar is about as loud as a dash and the take-off 3 to 6 dB
# louder, near and far. It still dies out at REACH, and is the same for everybody. What it was at 20 m it now is at 16 m.
const OWN := [-14.0, -10.0]        # our own flight: the loop, the burst (they were -10 and -6)
const THEIRS := [-6.0, -5.0]       # somebody else's, 10 m away (they were -3 and -1)
const NEAR := [-4.0, -6.0]         # ...and never louder than this, however near (both +3)
const REACH := 60.0                # (metres)
const REARM := 0.18            # off at least this long before the next take-off bursts again (an empty Hatred
                               # bar flips flying on and off every few frames: that must not machine-gun bursts)

var on := false                # remote fliers: set from the network's flying flag
var source := Callable()       # our own flier: returns whether we fly (polled each physics tick)
var _loop_player: Node
var _burst_player: Node
var _gain := 0.0
var _off_for := 99.0
var _was_on := false
var _base_loop: float = OWN[0]
var _base_burst: float = OWN[1]


# spatial: 3D players heard from where this node is (other people's demons); otherwise plain ones (our own).
func setup(spatial: bool, loudness_db := 0.0) -> void:
	_base_loop = (THEIRS if spatial else OWN)[0] + loudness_db
	_base_burst = (THEIRS if spatial else OWN)[1] + loudness_db
	for i in 2:
		var p: Node
		if spatial:
			var p3 := AudioStreamPlayer3D.new()
			p3.unit_size = 10.0
			p3.max_distance = REACH
			p3.max_db = NEAR[i] + loudness_db
			p3.max_polyphony = 2 if i == 1 else 1
			p = p3
		else:
			var p2 := AudioStreamPlayer.new()
			p2.max_polyphony = 2 if i == 1 else 1   # (a quick second take-off layers over the first's tail)
			p = p2
		add_child(p)
		if i == 0:
			_loop_player = p
		else:
			_burst_player = p
	_loop_player.set("volume_db", -80.0)
	_burst_player.set("volume_db", _base_burst)


func _physics_process(delta: float) -> void:
	if _loop_player == null:
		return
	var now_on := on
	if source.is_valid():
		now_on = bool(source.call())
	if now_on and not _was_on and _off_for >= REARM:
		_ready_streams()
		_burst_player.call("play")
	if now_on:
		_off_for = 0.0
		if not _loop_player.get("playing"):
			_ready_streams()
			_loop_player.call("play")
		_gain = minf(_gain + delta / FADE_IN, 1.0)
	else:
		_off_for += delta
		_gain = maxf(_gain - delta / FADE_OUT, 0.0)
	_was_on = now_on
	if _gain <= 0.0:
		if _loop_player.get("playing"):
			_loop_player.call("stop")
		_loop_player.set("volume_db", -80.0)
	else:
		var g := _gain * _gain * (3.0 - 2.0 * _gain)   # (an S-curve: no step at either end)
		_loop_player.set("volume_db", _base_loop + linear_to_db(maxf(g, 0.0001)))


func _ready_streams() -> void:
	if _loop_player.get("stream") == null:
		Sfx.put(_loop_player, Sfx.file("fly_loop"))
		Sfx.put(_burst_player, Sfx.file("fly_burst"))

