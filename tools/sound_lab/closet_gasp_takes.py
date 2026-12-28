"""The bashful closet's gasp (household_props_closet.gd), takes performed by the voice model on the processor: closet_gasp_takes.py <folder> <seed> <takes each> -> <folder>/takes/<idea>_<seed>_<n>.wav.
Files only: nothing is played. The voices are made up from these descriptions: nobody's own (Qwen3-TTS VoiceDesign, Apache-2.0), as the angels' giggles
(giggle_takes.py). closet_sounds.py cuts the gasp out of the take it names."""
import os, sys, time
os.environ['HF_HUB_OFFLINE'] = '1'
os.environ['CUDA_VISIBLE_DEVICES'] = ''   # (never the graphics card)
import numpy as np, soundfile as sf, torch
torch.set_num_threads(8)
from qwen_tts import Qwen3TTSModel
END = ' Very short, half a second. A real, spontaneous reaction, not a spoken word. Close to the microphone, studio recording, no background noise, no music.'
IDEAS = {
 'gasp_a': ('Hhhah!', 'A prim grown woman, startled behind a dressing screen: one sharp, quick, high gasp, air sucked in through an open mouth, scandalized, comical.' + END),
 'gasp_b': ('Hah! Oh!', 'A fussy, elegant grown woman walked in on while she is dressing. She sucks in her breath with a loud high gasp and lets out a tiny embarrassed "oh".' + END),
 'gasp_c': ('Aah!', 'A shy grown woman surprised in the bath: a loud audible inhale with a squeak in it, high, flustered, funny, not frightened.' + END),
 'eek_a': ('Eep!', 'A shy, prim grown woman with a light high voice, caught in her underwear: one tiny high squeak of embarrassment, cut off short.' + END),
}
os.chdir(sys.argv[1]); os.makedirs('takes', exist_ok=True); seed, each = int(sys.argv[2]), int(sys.argv[3])
t0 = time.time(); jobs = [(k, n) for k in IDEAS for n in range(each)]
tts = Qwen3TTSModel.from_pretrained(r'C:\devtools\voicegen\models\Qwen3-TTS-12Hz-1.7B-VoiceDesign', device_map='cpu', dtype=torch.float32, attn_implementation='sdpa')
print('loaded after %.0f s' % (time.time() - t0), flush=True)
torch.manual_seed(1000 * seed)
wavs, sr = tts.generate_voice_design(text=[IDEAS[i][0] for i, _ in jobs], language=['English'] * len(jobs), instruct=[IDEAS[i][1] for i, _ in jobs], max_new_tokens=32)
for (i, n), w in zip(jobs, wavs): sf.write(f'takes/{i}_{seed}_{n}.wav', np.asarray(w, dtype=np.float32), sr)
print('done after %.0f s' % (time.time() - t0), flush=True)
