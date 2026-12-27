The game's finished sound effects. scripts/sfx.gd lists them (FILES) and hands them out (Sfx.file); everything else the game plays is
still made in code (scripts/sfx.gd, *_sounds.gd, *_taunts.gd). A file here that isn't in that list, or that nothing plays, fails
tests/test_sounds.gd. They play through "SFX bright", which keeps their highs (Sfx.put sees to it).
44.1 kHz Ogg Vorbis, quality 6, one side where the game plays them at a place in the map, two sides where they play in your own ears.
Made by tools/sound_lab (render.py, level.py, ship.py); each is about as long as the sound it replaced (Fear rings 1 s longer) and at
most as loud, for the same volume in the game (Fear: 6 dB louder; the giggles 4 dB, like the other angel taunts). fire_burn, fly_loop, vacuum_suck and vacuum_caught go round without
a seam.
Most are built (modeled voices, shaped noise, struck metal). angel_laugh_b, distress_b and the angel_giggle_ files were performed by
a voice model from a description, nobody's own voice (Qwen3-TTS VoiceDesign, Apache-2.0). The giggles are several takes of one taunt
("Tee-hee-hee"): the game plays another one each time (tools/sound_lab/giggle_takes.py and giggles.py made them).
alarm_bell (the museum's) and great_press (the factory's) are built too: tools/sound_lab/alarm_bell.py and great_press.py.
The office_ files are the loudspeaker of Take a Number, spoken by the same voice model from a description, nobody's own voice; the
loudspeaker, its room and ticket_buzz (the ticket machine) are built: tools/sound_lab/office_voice_lines.py, office_voice_takes.py, office_voice.py.

Real recordings inside some of them, all in the public domain (CC0 1.0):
bass drum    Versilian Community Sample Library: stomp_1 to 3, fire_ignite, fly_burst, vacuum_open and _close, fear_2, boom, doors, kick
pipe organ   Versilian Community Sample Library: word_a, caught. https://github.com/sgossner/VCSL
contrabass   VSCO 2 Community Edition (Versilian Studios): fear_2. https://github.com/sgossner/VSCO-2-CE
trumpet      VSCO 2 Community Edition: angel_trumpet_a
snare        Karoryfer Samples, "Frankensnare": stomp_1 to 3. https://github.com/sfzinstruments/karoryfer.frankensnare
bicycle bell freesound.org 405628, "Bike bell 1" by pallen33: bicycle_bell. https://freesound.org/people/pallen33/sounds/405628/
bicycle horn freesound.org 468441, "Honk! (Vintage Bicycle Horn)" by Breviceps: bulb_horn. https://freesound.org/people/Breviceps/sounds/468441/
(both cut by tools/sound_lab/bike_bell_horn.py)
