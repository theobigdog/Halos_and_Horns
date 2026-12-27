"""The bored voice out of Take a Number's loudspeakers, performed by the voice model on the graphics card: office_voice_takes.py <folder> <seed> <takes each> [voices...]
-> <folder>/takes/<voice>_<seed>_<n>.wav, each all the lines in one go, so that one and the same person says them all; office_voice.py cuts and finishes them.
Files only: nothing is played. The voices are made up from these descriptions: nobody's own, and nobody's out of a film (Qwen3-TTS VoiceDesign, Apache-2.0)."""
import os, sys, time
os.environ['HF_HUB_OFFLINE'] = '1'
import numpy as np, soundfile as sf, torch
from qwen_tts import Qwen3TTSModel
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from office_voice_lines import LINES
END = ' Every sentence is an announcement of its own, with a long silent pause of two seconds after it. No emotion at all, never raises the voice, no laughing. Close to the microphone, clean studio recording, no background noise, no music.'
VOICES = {
 'clerk_a': 'A grown woman in her forties with a clear, dry, slightly nasal mezzo voice, a public office clerk who has read these announcements every day for a thousand years. Polite, flat, monotone, utterly bored, slow, every sentence falls at the end.' + END,
 'clerk_b': 'A grown man in his fifties with a dry, thin, slightly nasal tenor voice, a tired office clerk reading announcements off a card. Flat, monotone, polite, endlessly bored, slow, he sighs once before he begins.' + END,
 'clerk_c': 'A grown man with a soft, deep, deadpan voice, a government official who does not care in the least. Monotone, slow, precise, slightly drowsy, every sentence falls at the end.' + END,
}
if __name__ == '__main__':
    os.makedirs(sys.argv[1] + '/takes', exist_ok=True); os.chdir(sys.argv[1]); seed, each, only = int(sys.argv[2]), int(sys.argv[3]), tuple(sys.argv[4:]) or ('',)
    t0 = time.time(); jobs = [(k, n) for k in VOICES if k.startswith(only) for n in range(each)]
    tts = Qwen3TTSModel.from_pretrained(r'C:\devtools\voicegen\models\Qwen3-TTS-12Hz-1.7B-VoiceDesign', device_map='cuda:0', dtype=torch.bfloat16, attn_implementation='sdpa')
    print('loaded after %.0f s, %d to make' % (time.time() - t0, len(jobs)), flush=True)
    for k in range(0, len(jobs), 9):
        part = jobs[k:k + 9]; torch.manual_seed(1000 * seed + k)
        wavs, sr = tts.generate_voice_design(text=['\n\n'.join(t for _, t in LINES)] * len(part), language=['English'] * len(part), instruct=[VOICES[v] for v, _ in part], max_new_tokens=640)
        for (v, n), w in zip(part, wavs): sf.write(f'takes/{v}_{seed}_{n}.wav', np.asarray(w, dtype=np.float32), sr); print(v, n, '%.1f s' % (len(w) / sr))
        print('%d after %.0f s' % (k + len(part), time.time() - t0), flush=True)
