# An idea on the realm map has become a map: moves it from its land's "ideas" to "maps" in assets/realms/realms.json and rubs its fog, and only
# its own, out of <land>_fog_idea.webp. Can be run again (after a merge in which two maps changed the same picture): what is done stays done.
#   python tools/realm_fog_off.py take_number res://maps/take_a_number.json        (needs numpy, scipy and Pillow)
# A map that never was an idea takes one of the land's spare places ("open"), whose fog is in <land>_fog_open.webp: say which one last.
#   python tools/realm_fog_off.py battle res://maps/battleground_polished.json a_knob
# The land's last idea takes the picture with it. The map still needs its line in realm_data.gd CARDS and its two pictures (tools/realm_cards.sh).
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "realms"))
who, path = sys.argv[1], sys.argv[2]
spare = sys.argv[3] if len(sys.argv) > 3 else ""
text = open("realms.json", encoding="utf-8").read()
doc = json.loads(text)
for land, at in doc["lands"].items():
    for e in at["open"]:
        if spare and e["id"] == spare:      # (from here on it is an idea like any other)
            at["open"].remove(e)
            at["ideas"].append(dict(e, id=who))
            break
    place = next((e for e in at["ideas"] + at["maps"] if e["id"] == who), None)
    if place is None:
        continue
    if place in at["ideas"]:
        at["ideas"].remove(place)
        at["maps"].append(dict(place, path=path))
        out = json.dumps(doc, separators=(",", ":"), ensure_ascii=False)
        open("realms.json", "w", encoding="utf-8", newline="").write(out + ("\n" if text.endswith("\n") else ""))
        print(who, "is a map of", land, "now")
    name = land + ("_fog_open.webp" if spare else "_fog_idea.webp")
    if not os.path.exists(name):
        print("no fog left over", land)
        continue
    if not at["ideas"] and not spare:
        os.remove(name)
        if os.path.exists(name + ".import"):
            os.remove(name + ".import")
        print(name, "gone: it was the last idea")
        continue
    pic = Image.open(name).convert("RGBA")
    k = pic.width / doc["canvas"][0]
    inside = Image.new("L", pic.size)
    for ring in place["shape"]:
        ImageDraw.Draw(inside).polygon([(ring[i] * k, ring[i + 1] * k) for i in range(0, len(ring), 2)], fill=255)
    px = np.array(pic)
    clouds, n = ndimage.label(px[..., 3] > 0, np.ones((3, 3)))
    mine = np.zeros(clouds.shape, bool)
    for c in range(1, n + 1):
        it = clouds == c
        if (np.array(inside)[it] > 0).mean() > 0.3:      # (a cloud reaches a little past its place; another's never has a third of itself in it)
            mine |= it
    if mine.any():
        px[mine] = 0
        Image.fromarray(px).save(name, quality=90, alpha_quality=95, method=6)
    print(name, "- rubbed out", int(mine.sum()), "pixels,", int((px[..., 3] > 0).sum()), "left")
