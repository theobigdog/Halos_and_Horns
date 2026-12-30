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

Real recordings inside some of them, all in the public domain (CC0 1.0, or given to it by whoever made them) but five, the bagpipe drones,
the toy chest's creak, the leap's parachute and the melee's pillow (CC BY 4.0) and the cape of vanish_off (CC BY 3.0), 22 of the props'
and five in the Horn Mill at the end (CC BY 4.0 or 3.0), and the doors' wooden creaks (CC BY 4.0) and iron slam (CC BY 3.0); credits below:
bass drum    Versilian Community Sample Library: stomp_1 to 3, fire_ignite, fly_burst, vacuum_open and _close, fear_2, boom, kick,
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
(the toy chest and the toy train, and the lids of every other chest and trunk: cut by tools/sound_lab/toy_sounds.py)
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
coin machine freesound.org 877551, "ChangeMachine" by jinkybat: change_motor. https://freesound.org/people/jinkybat/sounds/877551/
coins        freesound.org 369856, "Subway ticket machine, insert coins, collect change from tray.wav" by SpliceSound: change_coins.
             https://freesound.org/people/SpliceSound/sounds/369856/
coin slot    freesound.org 711784, "Vending Machine Coin Drop" by Nawer, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), cut:
             coin_slot. https://freesound.org/people/Nawer/sounds/711784/
coin return  freesound.org 29642, "Coin Return.wav" by tweeterdj, CC BY 3.0 (https://creativecommons.org/licenses/by/3.0/), cut: coins_back.
             https://freesound.org/people/tweeterdj/sounds/29642/
coin spill   freesound.org 395824, "spilled coins" by Norman_Hittle: coins_spill. https://freesound.org/people/Norman_Hittle/sounds/395824/
table coins  freesound.org 419469, "11 - coins on a table.wav" by 14G_Panska_Vagnerova_Adela: coin_flick.
             https://freesound.org/people/14G_Panska_Vagnerova_Adela/sounds/419469/
glass coins  freesound.org 326991, "Change in Glass Mug.wav" by yarashaunt: coins_in_glass.
             https://freesound.org/people/yarashaunt/sounds/326991/
old till     freesound.org 633232, "Cash Register,Sale Sound, old shop.stereo.wav" by Dan_AudioFile, CC BY 4.0
             (https://creativecommons.org/licenses/by/4.0/), cut: till_bell, till_shut.
             https://freesound.org/people/Dan_AudioFile/sounds/633232/
vending keys freesound.org 716931, "Vending Machine Buttons" by vhschool2019: vend_key.
             https://freesound.org/people/vhschool2019/sounds/716931/
vending coil freesound.org 245036, "vending machine spinning.wav" by kwahmah_02, CC BY 3.0 (https://creativecommons.org/licenses/by/3.0/),
             cut: vend_coil. https://freesound.org/people/kwahmah_02/sounds/245036/
vending drop freesound.org 547388, "Vending Machine.wav" by theplax, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), cut:
             vend_drop, vend_shut. https://freesound.org/people/theplax/sounds/547388/
vending flap freesound.org 177985, "SlotLoadedCoinTray.wav" by LampEight: vend_flap. https://freesound.org/people/LampEight/sounds/177985/
mallet       freesound.org 427432, "Max mallet hit.mp3" by wormletter: vend_heave. https://freesound.org/people/wormletter/sounds/427432/
rubber duck  freesound.org 350917, "rubber duck -CsG-.wav" by csaszi: duck_squeak_a and _b.
             https://freesound.org/people/csaszi/sounds/350917/
hmm          freesound.org 170768, "Hmm question.wav" by esperar: sock_hm. https://freesound.org/people/esperar/sounds/170768/
dunno        freesound.org 743948, "Male Dunno" by kanyonwyvern: sock_dunno. https://freesound.org/people/kanyonwyvern/sounds/743948/
balloon rub  freesound.org 582748, "Stero baloon rub.wav" by itinerantmonk108: ball_rub_a to _c.
             https://freesound.org/people/itinerantmonk108/sounds/582748/
gym ball     freesound.org 831442, "Gymnastic Ball Bounce" by Sheyvan: ball_bounce_a to _e.
             https://freesound.org/people/Sheyvan/sounds/831442/
cow box      freesound.org 517641, "COW BOX" by SamuelGremaud: teddy_moo. https://freesound.org/people/SamuelGremaud/sounds/517641/
balloon      freesound.org 234208, "Balloon_Creak_Short_Rub_Multiple_1.wav" by Terhen, CC BY 4.0
             (https://creativecommons.org/licenses/by/4.0/), cut: balloon_creak_a to _d. https://freesound.org/people/Terhen/sounds/234208/
water        freesound.org 519006, "Dunking in Water" by Sheyvan: splash_a to _c. https://freesound.org/people/Sheyvan/sounds/519006/
beach ball   freesound.org 656884, "Beach Ball.wav" by 190204, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), cut and pitched up:
             pond_knock_a to _c. https://freesound.org/people/190204/sounds/656884/
steel, wood  freesound.org 386226, "Wood - Steel on Wood 1" by ldezem: striker_mallet, dummy_struck. https://freesound.org/people/ldezem/sounds/386226/
pole ring    freesound.org 850438, "Metal sliding on pole" by brandelthewizard, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/),
             cut: striker_up, striker_down. https://freesound.org/people/brandelthewizard/sounds/850438/
boxing bell  freesound.org 66952, "Boxing Bell 1.wav" by Benboncan, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), cut:
             striker_bell. https://freesound.org/people/Benboncan/sounds/66952/
wood hit     freesound.org 494476, "Hit Wood" by Abacagi: striker_home. https://freesound.org/people/Abacagi/sounds/494476/
coffee cup   freesound.org 181716, "stirring coffee.wav" by keweldog: spoon_stirs, spoon_taps.
             https://freesound.org/people/keweldog/sounds/181716/
bottles      freesound.org 608710, "Bottles 1" by somatik7: bottle_ring_a and _b. https://freesound.org/people/somatik7/sounds/608710/
glass lid    freesound.org 344397, "Glass_Lid_002.wav" by Brokenphono: glass_lid_up, glass_lid_down.
             https://freesound.org/people/Brokenphono/sounds/344397/
spoon, cup   freesound.org 51117, "Sounds For Earthquakes - Spoon Cup Plate.wav" by RutgerMuller: cups_rattle, cup_down.
             https://freesound.org/people/RutgerMuller/sounds/51117/
knife        freesound.org 444023, "knife-chop.mp3" by jstan904: cheese_knife, cheese_out.
             https://freesound.org/people/jstan904/sounds/444023/
cheese cut   freesound.org 87507, "cuttingMozarella.flac" by qubodup: cheese_back. https://freesound.org/people/qubodup/sounds/87507/
metal chair  freesound.org 188219, "Unfolding metal chair.wav" by SpliceSound: chair_folds.
             https://freesound.org/people/SpliceSound/sounds/188219/
casters      freesound.org 371371, "E5_office chair with castors.mp3" by Iamgiorgio: casters.
             https://freesound.org/people/Iamgiorgio/sounds/371371/
office chair freesound.org 736179, "Office Chair" by MaslovyTygr, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), cut:
             casters_click. https://freesound.org/people/MaslovyTygr/sounds/736179/
metal rattle freesound.org 815604, "metal rattle push" by squarfington: cart_rattles.
             https://freesound.org/people/squarfington/sounds/815604/
wicker       freesound.org 561407, "wicker basket creak sound effect" by Garuda1982, CC BY 4.0
             (https://creativecommons.org/licenses/by/4.0/), cut: wicker. https://freesound.org/people/Garuda1982/sounds/561407/
chains       freesound.org 733601, "chains_hang" by C_Sander: scale_chain_a and _b. https://freesound.org/people/C_Sander/sounds/733601/
toy whistle  freesound.org 98853, "train whistle toy with contact mic.wav" by the_toilet_guy, CC BY 4.0
             (https://creativecommons.org/licenses/by/4.0/), cut: train_whistle. https://freesound.org/people/the_toilet_guy/sounds/98853/
hinge        freesound.org 472805, "sqweaker.wav" by cedeo: toolbox_opens, toolbox_swings. https://freesound.org/people/cedeo/sounds/472805/
toolbox      freesound.org 154370, "tool box closing.wav" by semccab: toolbox_shut. https://freesound.org/people/semccab/sounds/154370/
full fridge  freesound.org 403527, "Fridge_Filled_Open_Close_Bottles.wav" by LamaMakesMusic: fridge_opens, fridge_shut.
             https://freesound.org/people/LamaMakesMusic/sounds/403527/
iron gate    freesound.org 729281, "Iron Gate and Hard Stop" by fordps3, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), cut: cage_opens,
             cage_shut. https://freesound.org/people/fordps3/sounds/729281/
shed latch   freesound.org 370731, "Shed door latch.mp3" by Jadester64: outhouse_latch. https://freesound.org/people/Jadester64/sounds/370731/
wooden door  freesound.org 661539, "Wooden door creak and slam" by jmoey139, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), cut:
             outhouse_opens, outhouse_pulled, outhouse_slams. https://freesound.org/people/jmoey139/sounds/661539/
room creaks  freesound.org 590171, "Creaking in Room 8.wav" by Greg_Surr: casks_lean. https://freesound.org/people/Greg_Surr/sounds/590171/
barrel       freesound.org 520146, "Wooden-Barrel_One-Hit_5" by cwmcnutt: casks_land, casks_settle.
             https://freesound.org/people/cwmcnutt/sounds/520146/
wooden chair freesound.org 25925, "chair_sitting_2.wav" by FreqMan, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), cut: dummy_creak_a to
             _c. https://freesound.org/people/FreqMan/sounds/25925/
light wood   freesound.org 481882, "R22-34-Light Wood Creaks.wav" by craigsmith: scarecrow_turns, scarecrow_back.
             https://freesound.org/people/craigsmith/sounds/481882/
old wagon    freesound.org 437086, "G52-23-Old Wagon.wav" by craigsmith: handcart_creak_a and _b.
             https://freesound.org/people/craigsmith/sounds/437086/
lathe        freesound.org 58496, "Treadle Metalworking Lathe.wav" by Benboncan, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), cut:
             wheel_spins. https://freesound.org/people/Benboncan/sounds/58496/
books        freesound.org 403569, "Book_Take_Shelf_PutBack.wav" by LamaMakesMusic: book_tips, books_part, books_close, book_home.
             https://freesound.org/people/LamaMakesMusic/sounds/403569/
sofa bed     freesound.org 735969, "Sofa bed" by MaslovyTygr, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), cut: sofabed_out, sofabed_in.
             https://freesound.org/people/MaslovyTygr/sounds/735969/
recliner     freesound.org 512435, "Recliner Couch Closes" by dbdarby: recliner_up, recliner_down. https://freesound.org/people/dbdarby/sounds/512435/
folding seat freesound.org 553273, "chair creeks 2.wav" by itinerantmonk108: deck_creaks. https://freesound.org/people/itinerantmonk108/sounds/553273/
umbrellas    freesound.org 208890, "umbrella, open, close.wav" by monotraum: deck_canvas_out. https://freesound.org/people/monotraum/sounds/208890/
             freesound.org 181909, "Umbrella Open.wav" by CapsLok: deck_canvas_in. https://freesound.org/people/CapsLok/sounds/181909/
beach chair  freesound.org 863143, "Beach chair (SoundAction 165)" by alexarje, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), cut:
             deck_click. https://freesound.org/people/alexarje/sounds/863143/
swivel chair freesound.org 678400, "chair squeak.wav" by Sweer_Paradox: wait_chair_squeaks.
             https://freesound.org/people/Sweer_Paradox/sounds/678400/
metal chair  freesound.org 411525, "Foldable metal chair falling.wav" by happy_boozer: wait_chair_falls.
             https://freesound.org/people/happy_boozer/sounds/411525/
short creaks freesound.org 158199, "sfx-creaks-1.wav" by davilca, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), cut: board_creak_a to
             _c. https://freesound.org/people/davilca/sounds/158199/
blackboard   freesound.org 719735, "Blackboard_hit" by IliasFlou, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), cut: board_stops,
             board_settles. https://freesound.org/people/IliasFlou/sounds/719735/
garden tap   freesound.org 641598, "Squeaky Outdoor Tap" by iainmccurdy, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), cut and played
             lower: valve_opens, valve_shuts. https://freesound.org/people/iainmccurdy/sounds/641598/
old door     freesound.org 478600, "Door Creak" by brunoboselli: closet_groans. https://freesound.org/people/brunoboselli/sounds/478600/
rocking chair freesound.org 80476, "RockingChair4.aif" by stevelalonde, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), cut: rocker_a to _d.
             https://freesound.org/people/stevelalonde/sounds/80476/
squeaky door freesound.org 620327, "wooden door squeak #1" by marb7e, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), cut: door_wood_opens_a.
             https://freesound.org/people/marb7e/sounds/620327/
             freesound.org 620326, "wooden door squeak #2" by marb7e, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), cut: door_wood_closes_a, door_wood_closes_b.
             https://freesound.org/people/marb7e/sounds/620326/
             freesound.org 620325, "wooden door squeak #3" by marb7e, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), cut: door_wood_opens_b.
             https://freesound.org/people/marb7e/sounds/620325/
wooden slam  freesound.org 393800, "short creaks creek creaky door open close.wav" by HowardV: door_wood_shut.
             https://freesound.org/people/HowardV/sounds/393800/
metal gate   freesound.org 566398, "Foley_Gate_Metal_Squeak_Stereo.wav" by Nox_Sound: door_iron_opens_a and _b, door_iron_closes_a and _b.
             https://freesound.org/people/Nox_Sound/sounds/566398/
stove door   freesound.org 26923, "Ewood_stove.mp3" by roscoetoon, CC BY 3.0 (https://creativecommons.org/licenses/by/3.0/), cut, its tips rounded off:
             door_iron_shut. https://freesound.org/people/roscoetoon/sounds/26923/
(what some seventy of the props say on E, all that the doors say and the ceiling train's whistle: cut by tools/sound_lab/prop_sounds.py from the site's
own previews)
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
The Horn Mill, one stroke of it (horn_mill), is ten recordings and boom's bass drum, cut, bent, mixed and timed to scripts/horn_mill.gd by
tools/sound_lab/horn_mill.py from the site's own previews. CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/):
vault door   freesound.org 840553, "Cell/Vault door open, creak and slam" by multijoy. https://freesound.org/people/multijoy/sounds/840553/
cell door    freesound.org 322451, "Cell Door 2.wav" by GoodListener. https://freesound.org/people/GoodListener/sounds/322451/
lathe        freesound.org 58496, "Treadle Metalworking Lathe.wav" by Benboncan. https://freesound.org/people/Benboncan/sounds/58496/
pole ring    freesound.org 850438, "Metal sliding on pole" by brandelthewizard. https://freesound.org/people/brandelthewizard/sounds/850438/
small bell   freesound.org 856337, "Metal Bell Ding" by LoafDV. https://freesound.org/people/LoafDV/sounds/856337/
             and CC0 1.0:
metal door   freesound.org 438455, "G31-17-Rickety Metal Door.wav" by craigsmith. https://freesound.org/people/craigsmith/sounds/438455/
old press    freesound.org 637769, "printing press spinning wheel.flac" by kyles. https://freesound.org/people/kyles/sounds/637769/
chains       freesound.org 733601, "chains_hang" by C_Sander. https://freesound.org/people/C_Sander/sounds/733601/
balloon fire freesound.org 778358, "Hot air balloon burner" by YannSauvin. https://freesound.org/people/YannSauvin/sounds/778358/
oven door    freesound.org 788439, "Oven Door" by RealSquink. https://freesound.org/people/RealSquink/sounds/788439/
