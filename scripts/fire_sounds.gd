# Hellfire's sounds (fire.gd plays them), each made or read once and shared.
#   whoosh(): the fireball flung through the air, a filtered-noise rush that sweeps down (doppler) over a roar. Made in
#             code here, with its own RandomNumberGenerator and a fixed seed, never the global randf().
#   ignite(): it lands, "FWOOMP" (a file: sfx.gd).
#   burn():   a seamless loop of rushing, roaring flame (a file).
extends RefCounted

const Sfx = preload("res://scripts/sfx.gd")
const RATE := Sfx.RATE

static var _cache := {}


# The fireball flying through the air (plays once as it's thrown).
static func whoosh() -> AudioStream:
	if not _cache.has("whoosh"):
		_cache["whoosh"] = _make_whoosh()
	return _cache["whoosh"]


# The moment it lands and bursts into flame (plays once).
static func ignite() -> AudioStream:
	return Sfx.file("fire_ignite")


# The fire burning (loops for as long as it burns: fire.gd fades it out at the end).
static func burn() -> AudioStream:
	return Sfx.file("fire_burn")


# ---------- building blocks ----------

# Chamberlin state-variable filter coefficient for a centre frequency (stable well below RATE / 6).
static func _svf_f(hz: float) -> float:
	return 2.0 * sin(PI * minf(hz, 3500.0) / RATE)


# One-pole low-pass coefficient for a cutoff frequency.
static func _lp_a(hz: float) -> float:
	return 1.0 - exp(-TAU * hz / RATE)


static func _to_wav(buf: PackedFloat32Array, gain: float) -> AudioStreamWAV:
	var n := buf.size()
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var s := buf[i] * gain
		if absf(s) > 0.7:   # soft knee above 0.7: rounds off the odd peak, never a hard clip
			s = signf(s) * (0.7 + 0.29 * tanh((absf(s) - 0.7) / 0.29))
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav


# Smooth random wobble: `count` random knots in -1..1, read back with cosine interpolation. Periodic over
# u = 0..1 (the last knot leads back into the first), so it suits loops too.
static func _knots(rng: RandomNumberGenerator, count: int) -> PackedFloat32Array:
	var k := PackedFloat32Array()
	k.resize(count)
	for i in count:
		k[i] = rng.randf_range(-1.0, 1.0)
	return k


static func _wobble(k: PackedFloat32Array, u: float) -> float:
	var c := k.size()
	var p := fposmod(u, 1.0) * c
	var i := int(p) % c
	var f := (1.0 - cos((p - floorf(p)) * PI)) * 0.5
	return lerpf(k[i], k[(i + 1) % c], f)


# ---------- the sounds ----------

static func _make_whoosh() -> AudioStreamWAV:
	var seconds := 0.6
	var n := int(RATE * seconds)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6661
	var lo := 0.0
	var band := 0.0
	var turb_k := _knots(rng, 14)
	var roar1 := 0.0
	var roar2 := 0.0
	var growl := 0.0
	for i in n:
		var t := float(i) / RATE
		var u := float(i) / n
		var white := rng.randf_range(-1.0, 1.0)
		# the rush: band-passed noise whose centre falls as the fireball passes (doppler)
		var fc := lerpf(2600.0, 420.0, pow(u, 0.8))
		var f := _svf_f(fc)
		var hi := white - lo - 0.9 * band
		band += f * hi
		lo += f * band
		# fluttering turbulence on top
		var turb := _wobble(turb_k, u * 0.93)
		# the roaring body: low-passed noise
		roar1 = lerpf(roar1, white, _lp_a(260.0))
		roar2 = lerpf(roar2, roar1, _lp_a(260.0))
		growl += TAU * lerpf(95.0, 58.0, u) / RATE
		# loudness: swells to a peak about 40% in, then trails away
		var env := pow(sin(PI * pow(u, 0.75)), 1.6) * minf(t / 0.01, 1.0)
		var rush := band * 0.95 * (1.0 + turb * 0.45)
		var body := roar2 * 2.6 * (0.85 + turb * 0.35)
		var hell := (sin(growl) + 0.4 * sin(growl * 2.0)) * 0.12 * (1.0 + roar2 * 6.0)
		buf[i] = (rush + body + hell) * env
	return _to_wav(buf, 0.8)

