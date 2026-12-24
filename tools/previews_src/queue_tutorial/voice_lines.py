"""The Tutorial's lines in one and the same voice: the voice model carries on from the take that was chosen (the take stands
before the new words, as if it had just been said), so nobody new speaks up. Same made-up voices as voice_make.py; files only.
   C:\\devtools\\voicegen\\venv\\Scripts\\python.exe voice_lines.py <job file> <out folder>
A job file is JSON: [{"name": "dash", "text": "...", "takes": 4, "from": "<take>.wav", "said": "its words", "how": "the description"}, ...]
("from" left out: a new voice from the description alone). Writes <name>_t1.wav ... (24 kHz mono)."""
import os, sys, json, time
os.environ['HF_HUB_OFFLINE'] = '1'
import numpy as np, soundfile as sf, torch
from qwen_tts import Qwen3TTSModel

MODEL = r'C:\devtools\voicegen\models\Qwen3-TTS-12Hz-1.7B-VoiceDesign'
AT_ONCE = 8                         # (14 long ones once filled the whole graphics card, 21 GB, and crawled)

out = sys.argv[2]; os.makedirs(out, exist_ok=True)
jobs = [(j, t) for j in json.load(open(sys.argv[1], encoding='utf-8')) for t in range(1, j.get('takes', 3) + 1)]
jobs = [(j, t) for j, t in jobs if not os.path.exists(f"{out}/{j['name']}_t{t}.wav")]
jobs.sort(key=lambda x: ('from' not in x[0], len(x[0]['text'])))      # (alike lengths together: a batch lasts as long as its longest)
t0 = time.time(); torch.cuda.set_per_process_memory_fraction(0.42)     # (about 10 GB: somebody may be playing)
tts = Qwen3TTSModel.from_pretrained(MODEL, device_map='cuda:0', dtype=torch.bfloat16, attn_implementation='sdpa')
m = tts.model
m.generate_speaker_prompt = lambda p: [None] * len(p['ref_code'])     # (no voice print: the take's own sound codes are enough)
print('loaded after %.0f s, %d to make' % (time.time() - t0, len(jobs)), flush=True)
codes = {}
def code_of(p):
    if p not in codes:
        x, sr = sf.read(p, dtype='float32')
        codes[p] = m.speech_tokenizer.encode([x], sr=sr).audio_codes[0]
    return codes[p]

while jobs:
    carry = 'from' in jobs[0][0]
    part = [x for x in jobs if ('from' in x[0]) == carry][:AT_ONCE]
    jobs = [x for x in jobs if x not in part]
    torch.cuda.empty_cache(); torch.manual_seed(100 + len(jobs))
    ids = tts._tokenize_texts([tts._build_assistant_text(j['text']) for j, _ in part])
    how = [tts._tokenize_texts([tts._build_instruct_text(j['how'])])[0] for j, _ in part]
    more = {}
    if carry:
        refs = [code_of(j['from']) for j, _ in part]
        more = dict(ref_ids=[tts._tokenize_texts([tts._build_ref_text(j['said'])])[0] for j, _ in part],
                    voice_clone_prompt=dict(ref_code=refs, ref_spk_embedding=[None] * len(part), x_vector_only_mode=[False] * len(part), icl_mode=[True] * len(part)))
    made, _ = m.generate(input_ids=ids, instruct_ids=how, languages=['English'] * len(part), non_streaming_mode=True,
                         **tts._merge_generate_kwargs(max_new_tokens=int(max(len(j['text']) for j, _ in part) * 1.5) + 40), **more)
    whole = [torch.cat([refs[i].to(c.device), c]) for i, c in enumerate(made)] if carry else made
    wavs, sr = m.speech_tokenizer.decode([{'audio_codes': c} for c in whole])
    for i, ((j, t), w) in enumerate(zip(part, wavs)):
        w = np.asarray(w, dtype=np.float32)
        if carry: w = w[int(len(refs[i]) / len(whole[i]) * len(w)):]
        sf.write(f"{out}/{j['name']}_t{t}.wav", w, sr)
        print(j['name'], t, '%.2f s' % (len(w) / sr), 'peak %.2f' % np.abs(w).max(), flush=True)
    print('after %.0f s, %d left' % (time.time() - t0, len(jobs)), flush=True)
print('gpu peak GB %.1f' % (torch.cuda.max_memory_allocated() / 1e9))
