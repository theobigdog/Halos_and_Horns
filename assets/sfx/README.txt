The game's finished sound effects. scripts/sfx.gd lists them (FILES) and hands them out (Sfx.file); everything else the game plays is
still made in code (scripts/sfx.gd, *_sounds.gd, *_taunts.gd). A file here that isn't in that list, or that nothing plays, fails
tests/test_sounds.gd. They play through "SFX bright", which keeps their highs (Sfx.put sees to it).
44.1 kHz Ogg Vorbis, quality 6, one side where the game plays them at a place in the map, two sides where they play in your own ears.
Made by tools/sound_lab (render.py, level.py, ship.py); each is about as long as the sound it replaced (Fear rings 1 s longer) and at
most as loud, for the same volume in the game (Fear: 6 dB louder; the giggles 4 dB, like the other angel taunts). fire_burn, fly_loop, vacuum_suck, vacuum_caught and train_rattle go round
without a seam.
counter_bell is one stroke of a real bell: "Bike bell 1" by pallen33, freesound.org 405628, public domain (CC0 1.0), cut by
tools/sound_lab/counter_bell.py. https://freesound.org/people/pallen33/sounds/405628/
Most are built (modeled voices, shaped noise, struck metal). angel_laugh_b, distress_b and the angel_giggle_ files were performed by
a voice model from a description, nobody's own voice (Qwen3-TTS VoiceDesign, Apache-2.0). The giggles are several takes of one taunt
("Tee-hee-hee"): the game plays another one each time (tools/sound_lab/giggle_takes.py and giggles.py made them).
closet_gasp (the closet that is caught with its doors open) is by the same voice model from a description, nobody's own voice:
tools/sound_lab/closet_gasp_takes.py and closet_sounds.py.
alarm_bell (the museum's) and great_press (the factory's) are built too: tools/sound_lab/alarm_bell.py and great_press.py.
chapel_bell (the chapels', and the one at the end of Box 27) is built as well, a modeled bronze bell: tools/sound_lab/new_others.py.
The office_ files are the loudspeaker of Take a Number, spoken by the same voice model from a description, nobody's own voice; the
loudspeaker, its room and ticket_buzz (the ticket machine) are built: tools/sound_lab/office_voice_lines.py, office_voice_takes.py, office_voice.py.
Choir Practice: knock_<instrument>_a to _c (somebody bumped into it: three takes each, all equally loud), organ_chord_a to _e (the Great
Organ, one a press; d has a wrong note on purpose, e resolves them all) and curtain_run. One side, quality 7. tools/sound_lab/choir_sounds.py
made them, mostly from the band's recordings (below), bent, damped and knocked about. Built, no recording inside: knock_stand_a to _c,
and the wooden, brass and leather thumps under the others.
curtain_run is a recording of curtains, cut into folds and laid out anew over a built thump.

Real recordings inside some of them, all in the public domain (CC0 1.0, or given to it by whoever made them) but two, the bagpipe drones
and the toy chest's creak (CC BY 4.0, credits below):
bass drum    Versilian Community Sample Library: stomp_1 to 3, fire_ignite, fly_burst, vacuum_open and _close, fear_2, boom, doors, kick,
             knock_bassdrum_a to _c (with its hi-hat)
pipe organ   Versilian Community Sample Library: word_a, caught; organ_chord_a to _e ("Pipe Organ" and "Renaissance Organ");
             knock_organ_a to _c ("Pipe Organ", the same pipes the little organ plays in the band).
             https://github.com/sgossner/VCSL
harp         Versilian Community Sample Library, "Concert Harp": knock_harp_a to _c; throw_harp_a to _c and impact_harp_a to _c (the Harpist's blessing thrown
             and landing, three takes each, taking turns: tools/sound_lab/choir_sounds.py)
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
toy train    freesound.org 850301, "Toy Train" by TILE_SFX: train_rattle. https://freesound.org/people/TILE_SFX/sounds/850301/
garden gate  freesound.org 456763, "Gate door drawbridge wooden creaky opens closes hinge.wav" by WavJunction.com: gate_open, gate_back.
             https://freesound.org/people/WavJunction.com/sounds/456763/
its latch    freesound.org 546160, "gate_OpenClose.wav" by quality83: gate_open, gate_shut. https://freesound.org/people/quality83/sounds/546160/
wooden gate  freesound.org 788015, "Wooden Gate" by RealSquink: gate_shut. https://freesound.org/people/RealSquink/sounds/788015/
duck         freesound.org 517791, "FEMALE DUCK - 2" by SamuelGremaud: ducky_laugh_b. https://freesound.org/people/SamuelGremaud/sounds/517791/
duck call    freesound.org 788306, "Duck Laughing" by RealSquink: ducky_laugh_c. https://freesound.org/people/RealSquink/sounds/788306/
(the kitchen's little train, the privacy fence's gate and the devil ducky: cut by tools/sound_lab/train_gate_duck.py from the site's own previews)
