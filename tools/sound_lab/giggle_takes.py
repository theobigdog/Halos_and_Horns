"""The giggles' takes, performed by the voice model on the graphics card: giggle_takes.py <folder> <seed> <takes each> [idea starts...] -> <folder>/takes/<idea>_<seed>_<n>.wav.
Files only: nothing is played. The voices are made up from these descriptions, grown women at their natural pitch: nobody's own (Qwen3-TTS VoiceDesign, Apache-2.0).
Seed 1 with 10 takes made the first ideas (up to squeal_a), seed 2 with 13 the SHORT ones (name those). giggles.py makes giggles of them.
The snort of giggle d is from fr_b (seed 1), performed in French: its snorts are the small ones."""
import os, sys, time
os.environ['HF_HUB_OFFLINE'] = '1'
import numpy as np, soundfile as sf, torch
from qwen_tts import Qwen3TTSModel
END = ' Real, spontaneous laughter, not acted, not spoken words. Uneven rhythm, natural pitch, audible breaths. Close to the microphone, studio recording, no background noise, no music.'
TEASE = ' Natural pitch, playful, relaxed, not a cartoon. Close to the microphone, studio recording, no background noise, no music.'
IDEAS = {
 'escape_a': ('Mm... mm-hm... pfff, ha ha ha ha!', 'A grown woman in her thirties with a warm voice, trying very hard not to laugh. Lips pressed shut, she squeaks through her nose, then it bursts out of her and she giggles helplessly.' + END),
 'escape_b': ('Mmm-hmm-hmm... hee ha ha ha!', 'A grown woman in her late twenties, clear bright mezzo voice, hiding in a cupboard and trying to stay silent. She holds the giggle in with a closed mouth, and then it slips out.' + END),
 'hand_a': ('Hm hm hm hm hm.', 'A grown woman in her thirties, low warm mezzo voice, sly and mischievous. She giggles quietly behind her hand with a closed mouth, up to no good, very pleased with herself.' + END),
 'hand_b': ('Heh heh heh heh.', 'A grown woman, smooth velvety alto voice, conspiratorial. She snickers softly behind her hand because she knows a secret.' + END),
 'run_a': ('Ahahahahahaha!', 'A grown woman in her thirties with a bubbly, musical, warm soprano voice. A quick bubbling giggle that starts high and tumbles down in pitch, running out of air at the end.' + END),
 'run_b': ('Aha ha ha ha ha ha, haa.', 'A grown woman with a bright, golden, resonant voice. She is tickled and giggles in a fast run that falls lower and lower and slows down.' + END),
 'snort_a': ('Heh heh heh, snrk, ha ha!', 'A grown woman in her thirties with a warm slightly husky voice, snickering. She snorts through her nose in the middle of laughing and that makes her laugh more.' + END),
 'snort_b': ('Pfft! Ha ha, hnnk, ha ha ha!', 'A grown woman, goofy and good-natured, a full natural voice. She splutters, giggles and snorts by accident.' + END),
 'tease_a': ('Teee-hee!', 'A grown woman in her thirties with a warm honeyed voice, teasing a friend during hide and seek. Soft, slow, drawn out and cheeky, smiling, the second syllable falls.' + TEASE),
 'tease_b': ('Tee-hee-hee.', 'A mature woman with a smooth, regal, warm voice, quietly amused and very cheeky. She says it lazily and teasingly, with a smile, letting the last one trail off into a breath.' + TEASE),
 'two_a': ('Ha ha! Haaah.', 'A grown woman with a clear warm voice. Two quick delighted giggles, then one long happy breath out, a contented sigh.' + END),
 'two_b': ('Hee hee! Ahh.', 'A grown woman in her late twenties, light airy natural voice. A quick little double giggle, then she catches her breath with an audible inhale and sighs.' + END),
 'impish_a': ('Ooh hoo hoo hoo!', 'A grown woman with a rich, round, warm mezzo voice, impish and delighted, as if she caught somebody red-handed. Rounded lips, bouncing up and then down.' + END),
 'impish_b': ('Oh ho ho ho, hee hee!', 'A mature woman, elegant and wicked in a friendly way, rich warm voice. She chuckles low and it tips up into a giggle.' + END),
 'breath_a': ('Hhh, hh, hihihi.', 'A grown woman giggling almost without voice, breathy, whispery and close, shaking with laughter, only now and then a bit of real voice in it.' + END),
 'breath_b': ('Hih, hih hih, hihihih!', 'A grown woman in her twenties, breathy, airy natural voice, giggling in little puffs that come faster and faster.' + END),
 'squeal_a': ('Eee! Ha ha ha ha.', 'A grown woman, delighted. A short happy gasp of surprise, then warm relaxed giggling that settles down.' + END),
}
SHORT = ' Short, about one second and a half. Real, spontaneous laughter, not spoken words. Uneven rhythm, natural pitch, audible breaths. Close to the microphone, studio recording, no background noise, no music.'
IDEAS.update({
 'hand_c': ('Hn hn hn hn hn!', 'A grown woman in her thirties with a clear bright mezzo voice, a naughty snicker through her nose and a wide grin, teeth together, delighted with her own prank.' + SHORT),
 'hand_d': ('Kih hih hih hih!', 'A grown woman, clear mezzo voice, a wicked little cackling giggle squeezed out between her teeth behind her hand, up to mischief.' + SHORT),
 'snort_c': ('Ha ha ha, hngh, ha ha ha!', 'A grown woman in her thirties with a full warm voice, laughing so hard that she sucks air in through her nose with a loud piggy snort, and laughs on.' + SHORT),
 'snort_d': ('Hee hee, hhhngk! Ha ha ha!', 'A grown woman, goofy, clear bright voice, giggling, an accidental pig-like snort while breathing in, then helpless laughter.' + SHORT),
 'tease_c': ('Teee-hee-heee!', 'A grown woman in her thirties with a clear, honeyed voice, teasing from a hiding place: catch me if you can. Sing-song, light, cheeky, smiling, the last one long and falling.' + TEASE),
 'tease_d': ('Tee-hee!', 'A grown woman with a clear warm mezzo voice, pretending to be innocent. A soft, cheeky tee-hee with a real t, then a tiny breath of laughter.' + TEASE),
 'escape_c': ('Mm-mm. Pff, ha ha ha ha!', 'A grown woman in her late twenties, clear bright mezzo voice, holding a giggle in with closed lips for a moment, then it pops out of her.' + SHORT),
 'impish_c': ('Ooh-hoo-hoo-hoo!', 'A grown woman with a rich, clear mezzo voice, impish and gleeful, rounded lips, bouncing, the last one swoops down.' + SHORT),
 'fr_b': ('Hn hn hn, grrr, ha ha ha !', 'A grown woman in her thirties with a clear bright mezzo voice, a naughty snicker through her nose, one short snore-like snort in the middle, then helpless laughter.' + END),
})
LANGUAGE = {'fr_b': 'French'}
os.chdir(sys.argv[1]); os.makedirs('takes', exist_ok=True); seed, each, only = int(sys.argv[2]), int(sys.argv[3]), tuple(sys.argv[4:]) or ('',)
t0 = time.time(); jobs = [(k, n) for k in IDEAS if k.startswith(only) for n in range(each) if not os.path.exists(f'takes/{k}_{seed}_{n}.wav')]
tts = Qwen3TTSModel.from_pretrained(r'C:\devtools\voicegen\models\Qwen3-TTS-12Hz-1.7B-VoiceDesign', device_map='cuda:0', dtype=torch.bfloat16, attn_implementation='sdpa')
print('loaded after %.0f s, %d to make' % (time.time() - t0, len(jobs)), flush=True)
for k in range(0, len(jobs), 34):
    part = jobs[k:k + 34]; torch.manual_seed(1000 * seed + k)
    wavs, sr = tts.generate_voice_design(text=[IDEAS[i][0] for i, _ in part], language=[LANGUAGE.get(i, 'English') for i, _ in part], instruct=[IDEAS[i][1] for i, _ in part], max_new_tokens=64)   # (64 steps = 5 s)
    for (i, n), w in zip(part, wavs): sf.write(f'takes/{i}_{seed}_{n}.wav', np.asarray(w, dtype=np.float32), sr)
    print('%d after %.0f s' % (k + len(part), time.time() - t0), flush=True)
print('done, gpu peak GB %.1f' % (torch.cuda.max_memory_allocated() / 1e9), flush=True)
