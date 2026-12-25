"""The listening page: today's sounds beside the new ones, matched in loudness, to be picked by ear.  page.py -> <night>/listen/index.html and clips/ (all beside it, no internet)"""
import os, sys, json, html, subprocess, shutil
import numpy as np, soundfile as sf
from concurrent.futures import ThreadPoolExecutor
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, HERE + '/../previews_src/queue_tutorial']
import lab, imageio_ffmpeg
FF = imageio_ffmpeg.get_ffmpeg_exe()
W = 'E:/PersonalProjects/v015_previews/night_dec24/sound_work'; OUT = 'E:/PersonalProjects/v015_previews/night_dec24/listen'; TARGET = -15.0
E = html.escape

# what each sound is called on the page, and when the game plays it
NAME = {
 'round__fear': ('Fear', 'Demon skill: the shriek everyone near it hears'),
 'skill__fire_whoosh': ('Hellfire, thrown', 'The fireball leaving the hand; slowed down, also Blinding Powder'), 'skill__fire_ignite': ('Hellfire, bursting into flame', 'Where the fireball lands; also Liquid Fire and the powder'), 'skill__fire_burn': ('Hellfire, burning', 'Loops as long as the flames are there; also Liquid Fire'),
 'skill__fly_burst': ('Fly, take-off', 'When a demon lifts off'), 'skill__fly_loop': ('Fly, flying', 'Loops while a demon flies'), 'round__possess': ('Possess', 'Slipping into a prop'),
 'skill__stomp_0': ('Cloud Stomp, landing from a hop', 'The stomp has four sizes, by height'), 'skill__stomp_1': ('Cloud Stomp, small drop', ''), 'skill__stomp_2': ('Cloud Stomp, high drop', ''), 'skill__stomp_3': ('Cloud Stomp, the highest drop', ''),
 'skill__throw_book': ('Holy Scripture, thrown', 'Silent today: made for the game, never hooked up'), 'skill__impact_book': ('Holy Scripture, the book lands', 'Together with the bell'), 'skill__smite': ('Holy Scripture, the pillar of light', 'The deep bell when it strikes'),
 'skill__word': ('Holy Word', 'The one shouted syllable that drops a flyer'), 'skill__neutralize_cast': ('Hatred Neutralizer, cast', 'The pulse of holy light'), 'skill__neutralize_quench': ('Hatred Neutralizer, on a demon', 'The Hatred going out'),
 'skill__throw_vacuum': ('Vacuum Orb, thrown', 'Silent today: made for the game, never hooked up'), 'skill__impact_vacuum': ('Vacuum Orb, touching down', 'Hardly heard: the orb opens at once'), 'skill__vacuum_open': ('Vacuum Orb, opening', ''), 'skill__vacuum_suck': ('Vacuum Orb, pulling', 'Loops while it pulls'), 'skill__vacuum_caught': ('Vacuum Orb, somebody is caught', 'Loops on top while a demon is in it'), 'skill__vacuum_close': ('Vacuum Orb, closing', ''),
 'skill__cherub_toot': ('Alarm Cherub, all quiet', 'Its little toot every few seconds'), 'skill__cherub_alarm': ('Alarm Cherub, alarm', 'A demon is close to it'), 'round__sense': ('Cherub Sense', 'The same alarm in your own ears (power-up)'), 'dash': ('Flying Dash', 'Silent today'), 'kick': ('Holy Kick', 'Silent today'),
 'taunt_angel__trumpet': ('Angel: "Holy trumpet"', ''), 'taunt_angel__laugh': ('Angel: "Heavenly laugh"', ''), 'taunt_angel__choir': ('Angel: "Angel choir"', ''), 'taunt_angel__whistle': ('Angel: "Come here~"', ''), 'taunt_angel__giggle': ('Angel: "Tee-hee-hee"', ''), 'taunt_angel__sing_song': ('Angel: "La-la-la-la-laaa"', ''), 'taunt_angel__signature': ('Angel: "Ha-HA!"', 'The signature'),
 'taunt_demon__laugh': ('Demon: "Mwahahahahaaa!"', ''), 'taunt_demon__whistle': ('Demon: "Fweet-fweeet! Over here!"', ''), 'taunt_demon__nyah': ('Demon: "Nyah nyah nyah nyah nyah nyah!"', ''), 'taunt_demon__wolf_whistle': ('Demon: "Wheet-wheeooo~"', ''), 'taunt_demon__over_here': ('Demon: "Ooover heeere!"', ''), 'taunt_demon__signature': ('Demon: "MWA-HA! Grrrr..."', 'The signature'),
 'round__hit': ('Your throw hit a demon', 'Only you hear it'), 'round__caught': ('A demon was caught', ''), 'round__boom': ('The blast when a demon is redeemed', 'Its loudest tops are cut off flat today'), 'round__distress': ('You are hit, the yelp', 'Together with the grunt'), 'round__hurt': ('You are hit, the grunt', ''), 'round__bounce': ('Bouncing off something springy', ''), 'round__powerup': ('Power-up picked up', ''),
 'world__chapel_bell': ('The chapel bell', 'On the maps that have one'), 'world__shrine_chime': ('The shrine', 'Its chime'), 'world__door_wood_shut': ('A wooden door slams', 'Overdriven today'), 'world__door_iron_shut': ('An iron door slams', 'Overdriven today'), 'world__switch_pull_o': ('The bell pull', 'A switch that opens something'), 'world__window_breaks': ('A window breaks', ''),
 'minigame__boing': ('Waiting game: a halo pops up', ''), 'minigame__shine': ('Waiting game: the golden one', ''), 'minigame__ding': ('Waiting game: ding', ''), 'minigame__combo': ('Waiting game: combo', ''), 'minigame__ouch': ('Waiting game: ouch', ''), 'prop__ding': ('Prop: the bell of the oven', ''), 'prop__t_clang': ('Prop: a tool strikes metal', '')}
SECTIONS = [('fear', 'Fear', 'Three takes on it. The shriek is as long as today\'s and starts at the same moment; what is new after it is the room it rings in (until 1.9 s, inside the 2 seconds of panic). In the game each would be 6 dB louder than today: a first guess.', lambda n: n['of'] == 'round__fear'),
 ('skills', 'Skills', 'Same length, same moment and at most as loud as today. A is built; B, where there is one, was performed by the voice model on this PC.', lambda n: n['of'].startswith('skill__') or n['of'] in ('round__possess', 'round__sense', '')),
 ('taunts', 'Taunts', 'Same tunes, words and lengths. A: a modeled throat or real instruments. B: performed by the voice model, then fitted to today\'s tune.', lambda n: n['of'].startswith('taunt_')),
 ('others', 'Others the review calls weak', '', lambda n: True)]
SKILL_ORDER = ['skill__fire_whoosh', 'skill__fire_ignite', 'skill__fire_burn', 'skill__fly_burst', 'skill__fly_loop', 'round__possess', 'skill__stomp_0', 'skill__stomp_1', 'skill__stomp_2', 'skill__stomp_3', 'skill__impact_book', 'skill__smite', 'skill__word', 'skill__neutralize_cast', 'skill__neutralize_quench', 'skill__vacuum_open', 'skill__vacuum_suck', 'skill__vacuum_caught', 'skill__vacuum_close', 'skill__impact_vacuum', 'skill__cherub_toot', 'skill__cherub_alarm', 'round__sense', 'dash', 'kick', 'skill__throw_book', 'skill__throw_vacuum']

jobs = []
def clip(src, name, gain=1.0, rate='112k'):
    """one small mp3 beside the page"""
    jobs.append((src, f'{OUT}/clips/{name}.mp3', float(gain), rate)); return f'clips/{name}.mp3'
def encode(j):
    src, dst, g, rate = j; x, sr = lab.read(src); x = x * g; e = np.abs(x).max(1); live = np.nonzero(e > .0007)[0]; x = x[:min(len(x), (live[-1] if len(live) else 0) + sr // 10)]
    subprocess.run([FF, '-y', '-loglevel', 'error', '-f', 'f32le', '-ar', str(sr), '-ac', str(x.shape[1]), '-i', '-', '-c:a', 'libmp3lame', '-b:a', rate, dst], input=x.astype('<f4').tobytes(), check=True)

def row(of, news):
    """one sound: every version through every channel, brought to one loudness"""
    title, when = NAME[of or news[0]['id']]; S = []
    if of and not (of in ('skill__throw_book', 'skill__throw_vacuum')): S.append(('Today', None, of, {'game': f'{W}/old_bus/{of}.wav', 'dull': f'{W}/old_bus/{of}.wav', 'clear': f'{W}/old_bright/{of}.wav'}, ''))
    for n in news: S.append((n['ver'], n, n['id'], {'game': f'{W}/new_bright/{n["id"]}.wav', 'dull': f'{W}/new_dull/{n["id"]}.wav', 'clear': f'{W}/new_bright/{n["id"]}.wav'}, n['note']))
    M = {}
    for s in S:
        for c, p in s[3].items():
            if p not in M: x, sr = lab.read(p); M[p] = (lab.loud(x, sr), np.abs(x).max())
    to = min([TARGET] + [lo + lab.to_db(.95 / pk) for lo, pk in M.values()]); V = []
    for lab_, n, id, ch, note in S:
        heard = {c: float(M[p][0] + (n['gain'] if n else 0)) for c, p in ch.items()}; files = {}
        for c, p in ch.items():
            d = os.path.basename(os.path.dirname(p)); files[c] = f'clips/{d}__{id}.mp3'
            if files[c] not in seen: seen.add(files[c]); clip(p, f'{d}__{id}', lab.db(to - M[p][0]))
        V.append(dict(label=lab_, files=files, at={c: round(h - to, 1) for c, h in heard.items()}, note=note, id=id))
    return dict(id=of or news[0]['id'], title=title, when=when, versions=V, silent=not any(v['label'] == 'Today' for v in V), nums=[(n['ver'], n['old_heard'], n['new_heard']) for n in news])
seen = set()

def table():
    """the review: all sounds there are today, with a verdict from the numbers"""
    R = json.load(open(W + '/review.json')); R = R if isinstance(R, list) else list(R.values()); done = {n['of'] for n in json.load(open(W + '/levels.json'))}
    from review_words import where, verdict
    rows = []
    for x in R:
        a, b = x['raw'], x['heard']; v, why = verdict(x, x['id'] in done or f"{x['group']}__{x['name']}" in done); key = f"{x['group']}__{x['name']}"; g = lab.db(min(TARGET - b['loud'], lab.to_db(.95) - b['peak'])); clip(f'{W}/old_bus/{key}.wav', 'all__' + key, g, '80k'); rows.append((x['group'], x['name'], where(x), a, b, v, why, 'clips/all__' + key + '.mp3'))
    return rows

def voices():
    import voice_ship as V
    L = V.words(); out = []; again = json.load(open(HERE + '/again.json')) if os.path.exists(HERE + '/again.json') else {}
    for who, title in (('angel', 'The angel\'s voice (A4)'), ('demon', 'The demon\'s voice (D4.8)')):
        cards = []
        for id in V.PICKS[who]:
            v = {'Today': clip(f'{V.OUT}/{id}.ogg', f'voice__{id}__today', 1, '96k'), 'A': clip(f'{W}/voiceA/{id}.wav', f'voice__{id}__A', 1, '96k')}
            if os.path.exists(f'{W}/voiceB/{id}.wav'): v['B'] = clip(f'{W}/voiceB/{id}.wav', f'voice__{id}__B', 1, '96k')
            cards.append((id, ' '.join(L[id]), v))
        out.append((who, title, cards))
    return out

if __name__ == '__main__':
    shutil.rmtree(OUT + '/clips', ignore_errors=True); os.makedirs(OUT + '/clips'); new = json.load(open(W + '/levels.json')); left = list(new); secs = []
    for key, title, text, test in SECTIONS:
        mine = [n for n in left if test(n)]; left = [n for n in left if n not in mine]; ofs = []
        for n in mine:
            k = n['of'] or n['id']
            if k not in ofs: ofs.append(k)
        if key == 'skills': ofs.sort(key=SKILL_ORDER.index)
        secs.append(dict(key=key, title=title, text=text, rows=[row(k if '__' in k else '', [n for n in mine if (n['of'] or n['id']) == k]) for k in ofs]))
    vo = voices(); tb = table()
    with ThreadPoolExecutor(16) as ex: list(ex.map(encode, jobs))
    from page_html import build
    open(OUT + '/index.html', 'w', encoding='utf-8', newline='\n').write(build(secs, vo, tb)); size = sum(os.path.getsize(OUT + '/clips/' + f) for f in os.listdir(OUT + '/clips'))
    print(len(jobs), 'clips, %.1f MB' % (size / 1e6), [(s['key'], len(s['rows'])) for s in secs], len(tb))
