The game's finished sound effects. scripts/sfx.gd lists them (FILES) and hands them out (Sfx.file); everything else the game plays is
still made in code (scripts/sfx.gd, *_sounds.gd, *_taunts.gd). A file here that isn't in that list, or that nothing plays, fails
tests/test_sounds.gd. They play through "SFX bright", which keeps their highs (Sfx.put sees to it).
44.1 kHz Ogg Vorbis, quality 6, one side where the game plays them at a place in the map, two sides where they play in your own ears.
Made by tools/sound_lab (render.py, level.py, ship.py); each is about as long as the sound it replaced (Fear rings 1 s longer) and at
most as loud, for the same volume in the game (Fear: 6 dB louder; the giggles 4 dB, like the other angel taunts). fire_burn, fly_loop, vacuum_suck and vacuum_caught go round without
a seam.
counter_bell is one stroke of a real bell: "Bike bell 1" by pallen33, freesound.org 405628, public domain (CC0 1.0), cut by
tools/sound_lab/counter_bell.py. https://freesound.org/people/pallen33/sounds/405628/
Most are built (modeled voices, shaped noise, struck metal). angel_laugh_b, distress_b and the angel_giggle_ files were performed by
a voice model from a description, nobody's own voice (Qwen3-TTS VoiceDesign, Apache-2.0). The giggles are several takes of one taunt
("Tee-hee-hee"): the game plays another one each time (tools/sound_lab/giggle_takes.py and giggles.py made them).
closet_gasp (the closet that is caught with its doors open) is by the same voice model from a description, nobody's own voice:
tools/sound_lab/closet_gasp_takes.py and closet_sounds.py.
alarm_bell (the museum's) and great_press (the factory's) are built too: tools/sound_lab/alarm_bell.py and great_press.py.
The office_ files are the loudspeaker of Take a Number, spoken by the same voice model from a description, nobody's own voice; the
loudspeaker, its room and ticket_buzz (the ticket machine) are built: tools/sound_lab/office_voice_lines.py, office_voice_takes.py, office_voice.py.
Choir Practice: knock_<instrument>_a to _c (somebody bumped into it: three takes each, all equally loud), organ_chord_a to _e (the Great
Organ, one a press; d has a wrong note on purpose, e resolves them all) and curtain_run. One side, quality 7. tools/sound_lab/choir_sounds.py
made them, mostly from the band's recordings (below), bent, damped and knocked about. Built, no recording inside: knock_stand_a to _c,
knock_organ_b and _c (a tonewheel organ and its turning speaker, modeled), and the wooden, brass and leather thumps under the others.
curtain_run is a recording of curtains, cut into folds and laid out anew over a built thump.

Real recordings inside some of them, all in the public domain (CC0 1.0, or given to it by whoever made them) but five, the bagpipe drones,
the toy chest's creak, the leap's parachute and the melee's pillow (CC BY 4.0) and the cape of vanish_off (CC BY 3.0; credits below):
bass drum    Versilian Community Sample Library: stomp_1 to 3, fire_ignite, fly_burst, vacuum_open and _close, fear_2, boom, doors, kick,
             knock_bassdrum_a to _c (with its hi-hat)
pipe organ   Versilian Community Sample Library: word_a, caught; organ_chord_a to _e ("Pipe Organ" and "Renaissance Organ").
             https://github.com/sgossner/VCSL
Hammond      "LezlieCabinetSequence" by Wikipedia-ce, public domain: knock_organ_a. https://commons.wikimedia.org/wiki/File:LezlieCabinetSequence.ogg
harp         Versilian Community Sample Library, "Concert Harp": knock_harp_a to _c
xylophone    Versilian Community Sample Library: knock_xylophone_a to _c
tambourine   Versilian Community Sample Library: knock_tambourine_a to _c
harpsichord  Versilian Community Sample Library, "Harpsichord, French": knock_harpsichord_a to _c
contrabass   VSCO 2 Community Edition (Versilian Studios): fear_2, knock_bass_a to _c. https://github.com/sgossner/VSCO-2-CE
trumpet      VSCO 2 Community Edition: angel_trumpet_a, knock_trumpet_a to _c
violin       VSCO 2 Community Edition: knock_violin_a to _c (the bow; the plucks are the guitar's strings, an octave up)
tuba         VSCO 2 Community Edition: knock_tuba_a to _c
snare        Karoryfer Samples, "Frankensnare": stomp_1 to 3, knock_snare_a to _c. https://github.com/sfzinstruments/karoryfer.frankensnare
accordion    FreePats "Button accordion HN": knock_accordion_a to _c. https://github.com/freepats/button-accordion-HN
bagpipes     "Bagpipe Chanter - Low G" by IowaSpaceWizard: knock_bagpipes_a to _c. https://freesound.org/s/527278/
             "Bagpipe Drone - Solo 2" by lonemonk, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), cut, bent and mixed:
             knock_bagpipes_a to _c. https://freesound.org/s/32878/
curtains     "Curtains Heavy" by mephisto_egmont: curtain_run, closet_hangers (its last folds, over wooden hangers built by closet_sounds.py).
             https://freesound.org/s/369926/
guitar       FreePats "Spanish classical guitar" 2019-06-18, by roberto@zenvoid.org: knock_guitar_a to _c, and its strings moved up or down in
             knock_lute, knock_violin and (humming inside) knock_case. https://freepats.zenvoid.org/Guitar/acoustic-guitar.html
bicycle bell freesound.org 405628, "Bike bell 1" by pallen33: bicycle_bell. https://freesound.org/people/pallen33/sounds/405628/
bicycle horn freesound.org 468441, "Honk! (Vintage Bicycle Horn)" by Breviceps: bulb_horn. https://freesound.org/people/Breviceps/sounds/468441/
(both cut by tools/sound_lab/bike_bell_horn.py)
cupboard     freesound.org 144451, "creaky 05.wav" by tim.kahn, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), cut shorter with fades:
             toy_lid_creak. https://freesound.org/people/tim.kahn/sounds/144451/
wooden chest freesound.org 732683, "Wooden Chest Closed Soft" by LewisEmmott5: toy_lid_shut. https://freesound.org/people/LewisEmmott5/sounds/732683/
toy box      freesound.org 52097, "toybox.wav" by gyzhor: toy_lid_tap. https://freesound.org/people/gyzhor/sounds/52097/
wooden truck freesound.org 557272, "wooden truck rolled on wooden floor squeak.wav" by itinerantmonk108: toy_train_roll.
             https://freesound.org/people/itinerantmonk108/sounds/557272/
(the toy chest and the toy train: cut by tools/sound_lab/toy_sounds.py)
gym buzzer   freesound.org 719952, "High school basketball game with crowd noise" by blurry_bear: hoop_buzzer. https://freesound.org/s/719952/
little rocket freesound.org 140726, "tiny_rocket.wav" by j1987: hoop_rocket. https://freesound.org/s/140726/
firework     freesound.org 394174, "Single Firework.wav" by morganpurkis: hoop_pop. https://freesound.org/s/394174/
(a basket at a hoop: all three cut by tools/sound_lab/hoop_sounds.py from the site's own previews)
trunk        freesound.org 271378, "Opening Antique Trunk - Latches and Opening.wav" by OverlookHotelRecords: camera_snap.
             https://freesound.org/people/OverlookHotelRecords/sounds/271378/
toy car      freesound.org 666285, "toy_car.m4a" by meck64: camera_motor. https://freesound.org/people/meck64/sounds/666285/
(the instant camera: both cut by tools/sound_lab/camera_sounds.py from the site's own previews)
matches      freesound.org 256803, "Striking a Match 5" by HunteR4708: teleport_out. https://freesound.org/people/HunteR4708/sounds/256803/
             freesound.org 172146, "Strike a Match" by Kacko282: teleport_out. https://freesound.org/people/Kacko282/sounds/172146/
gas stove    freesound.org 256510, "Gas Start" by HunteR4708: teleport_out, fire_burst. https://freesound.org/people/HunteR4708/sounds/256510/
a hard blow  freesound.org 671503, "short_hard_blow.wav" by Mikes-MultiMedia: teleport_in. https://freesound.org/people/Mikes-MultiMedia/sounds/671503/
firecrackers freesound.org 140710, "rope firecracker" by j1987: fire_burst. https://freesound.org/people/j1987/sounds/140710/
bedsheet     freesound.org 637534, "flap flag throw unfurl dramatically, or laundry sheet or blanket.flac" by kyles: vanish_on.
             https://freesound.org/people/kyles/sounds/637534/
cape         freesound.org 161415, "cape-swoosh" by CosmicEmbers, CC BY 3.0 (https://creativecommons.org/licenses/by/3.0/), cut shorter, a little faster,
             with fades: vanish_off. https://freesound.org/people/CosmicEmbers/sounds/161415/
parachute    freesound.org 72853, "Parachute.wav" by Benboncan, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), cut shorter, a little slower,
             with fades: leap. https://freesound.org/people/Benboncan/sounds/72853/
bamboo       freesound.org 850164, 850165 and 850166, "swoosh_bamboo_01" to "_03" by Evan_McLoud: melee_stick_1 to _3.
             https://freesound.org/people/Evan_McLoud/sounds/850164/
             freesound.org 855844, "Whoosh - Long Bamboo stick - OS ST 13" by Sadiquecat: melee_stick_1 to _3. https://freesound.org/people/Sadiquecat/sounds/855844/
pillow       freesound.org 609353, "Pillow Hits" by CheChoDj, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), cut and mixed with itself,
             with fades: melee_pillow_1 to _3. https://freesound.org/people/CheChoDj/sounds/609353/
soap bubbles freesound.org 507006, "Soap bubbles pop" by bojan_t95: minion_pop. https://freesound.org/people/bojan_t95/sounds/507006/
(Teleport, Fire Burst, Invisibility, the Leap of Faith's jump, the melee and a Minion's end: cut by tools/sound_lab/skill_sounds.py from the site's own previews)
