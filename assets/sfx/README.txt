New versions of the game's sound effects, to be picked by ear. NOTHING LOADS THEM YET (Dec 24): the game still makes its own in code
(scripts/sfx.gd, *_sounds.gd, *_taunts.gd). 44.1 kHz Ogg Vorbis, quality 6, one side where the game plays them at a place in the map,
two sides where they play in your own ears. Made by tools/sound_lab (render.py, level.py, ship.py); each has the length of the sound it would
replace (Fear rings 1 s longer) and is at most as loud as it, heard through "SFX bright" (Fear: 6 dB louder).
<name>_a is built (modeled voices, shaped noise, struck metal), <name>_b was performed by a voice model from a description, nobody's own voice
(Qwen3-TTS VoiceDesign, Apache-2.0). fire_burn, fly_loop, vacuum_suck and vacuum_caught go round without a seam.

Real recordings inside some of them, all in the public domain (CC0 1.0):
bass drum    Versilian Community Sample Library: stomps, fire_ignite, fly_burst, smite, vacuum_open and _close, fear_1 to 3, boom, doors, kick
pipe organ   Versilian Community Sample Library: smite, word_a, caught, fear_3. https://github.com/sgossner/VCSL
cymbal       Versilian Community Sample Library: fear_3
violin       VSCO 2 Community Edition (Versilian Studios): fear_3. https://github.com/sgossner/VSCO-2-CE
contrabass   VSCO 2 Community Edition: fear_2
trumpet      VSCO 2 Community Edition: angel_trumpet_a, cherub_toot, cherub_alarm, sense
snare        Karoryfer Samples, "Frankensnare": stomps. https://github.com/sfzinstruments/karoryfer.frankensnare
bagpipes     FreePats "Bagpipe", recorded by Gilles Sadowski: fear_3. https://freepats.zenvoid.org/Ethnic/bagpipe.html
