The little piano in the tunes of the phone, the laptop, the console and the arcade machine (scripts/electronics_sounds.gd). It was also the
music store's awning till Dec 27: that is a real one now, assets/awning_piano. A small upright piano, every fourth
semitone from C#2 (note_37, as MIDI counts) to A6 (note_93). The game plays the ones between a little faster or slower.
No recording: built by tools/sound_lab/awning_keys.py (a stiff struck string, three to a note, the knock of key and hammer, a
soundboard), tuned to A = 440 Hz. 44.1 kHz Ogg Vorbis, quality 5, one side. To make them again:
	python tools/sound_lab/awning_keys.py <a folder>
	ffmpeg -i <a folder>/note_37.wav -c:a libvorbis -q:a 5 assets/awning_keys/note_37.ogg      (and so on)
