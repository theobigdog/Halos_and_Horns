"""Makes the Tutorial's voices with Qwen3-TTS VoiceDesign (Apache-2.0): a voice made up from a description, nobody's own.
Files only: nothing is played.
   C:\\devtools\\voicegen\\venv\\Scripts\\python.exe voice_make.py tries <out folder> [seeds]
Writes <name>_s<seed>.wav (24 kHz mono) for each try below, with how long it is."""
import os, sys, time
os.environ['HF_HUB_OFFLINE'] = '1'
import numpy as np, soundfile as sf, torch
from qwen_tts import Qwen3TTSModel

MODEL = r'C:\devtools\voicegen\models\Qwen3-TTS-12Hz-1.7B-VoiceDesign'
CLEAR = ' Native American English. Every word is clearly articulated, close to the microphone, studio recording, no background noise, no music.'
ANGEL = ("Throw the book at them. It chases the nearest demon, and lands with a pillar of holy light. "
         "Shout one holy word at a flying demon. It drops like a stone.")
DEMON = ("Why copy a barrel, when you can be the barrel? Aim at a prop, press the key, and climb in. "
         "Let out a hellish shriek. Angels nearby lose their heads, and run.")
TRIES = {
    'A1': (ANGEL, 'A mature woman with a warm, rich alto voice. Serene, regal and kind, with a faint knowing smile. Unhurried, smooth and radiant.'),
    'A2': (ANGEL, 'A young adult woman with a bright, clear, silvery soprano voice. Playful, joyful and a little cheeky, light on her feet, lively melody.'),
    'A3': (ANGEL, 'A middle-aged man with a deep, gentle, velvety baritone voice. Calm and noble, like a kind storyteller who is quietly amused.'),
    'A4': (ANGEL, 'An elderly woman with a soft, slightly husky, tender voice. Wise and wry, dry humor, warm and patient.'),
    'D1': (DEMON, 'A middle-aged man with a very deep, gravelly, rough voice. A sly, theatrical villain who enjoys every word, menacing and amused, savoring pauses.'),
    'D2': (DEMON, 'A woman with a low, smoky, raspy voice. Wicked, seductive in a sinister way, purring with malice, slow and deliberate, darkly amused.'),
    'D3': (DEMON, 'A small mischievous goblin-like male character with a high, scratchy, nasal voice. Gleeful, manic and wicked, giggling with excitement, energetic.'),
    'D4': (DEMON, 'An ancient giant man with an extremely deep, booming, growling bass voice. Slow, heavy and ominous, dark and powerful, with cruel patience.'),
}

out, seeds = sys.argv[2], [int(s) for s in (sys.argv[3] if len(sys.argv) > 3 else '1,2,3').split(',')]
os.makedirs(out, exist_ok=True)
t0 = time.time()
jobs = [(n, s) for n in TRIES for s in seeds if not os.path.exists(f'{out}/{n}_s{s}.wav')]
tts = Qwen3TTSModel.from_pretrained(MODEL, device_map='cuda:0', dtype=torch.bfloat16, attn_implementation='sdpa')
print('loaded after %.0f s, %d to make' % (time.time() - t0, len(jobs)), flush=True)
# (all in one batch: one by one the graphics card waits on Python, 35 s for each)
for k in range(0, len(jobs), 12):
    part = jobs[k:k + 12]
    torch.manual_seed(100 + k)
    wavs, sr = tts.generate_voice_design(text=[TRIES[n][0] for n, _ in part], language='English',
                                         instruct=[TRIES[n][1] + CLEAR for n, _ in part], max_new_tokens=300)
    for (n, s), w in zip(part, wavs):
        w = np.asarray(w, dtype=np.float32)
        sf.write(f'{out}/{n}_s{s}.wav', w, sr)
        print(n, s, sr, '%.2f s' % (len(w) / sr), 'peak %.2f' % np.abs(w).max(), flush=True)
    print('after %.0f s' % (time.time() - t0), flush=True)
print('gpu peak GB %.1f' % (torch.cuda.max_memory_allocated() / 1e9))
