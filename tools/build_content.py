#!/usr/bin/env python3
"""Builds data/content.json from tools/content_src.txt and downloads Twemoji SVGs."""
import json, os, sys, urllib.request
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
cats, cur = [], None
for line in open(os.path.join(root, "tools/content_src.txt"), encoding="utf-8"):
    line = line.rstrip("\n")
    if not line or line.startswith("#"):
        continue
    if line.startswith("@"):
        i, tier, tag, ru, en, nl = line[1:].split("|")
        cur = {"id": i, "tier": int(tier), "tag": tag, "name": {"ru": ru, "en": en, "nl": nl}, "items": []}
        cats.append(cur)
    elif line.startswith("!"):
        lang, name = line[1:].split("|")
        n = sum(1 for c in cats if c.get("lang") == lang)
        cur = {"id": "wp_%s_%d" % (lang, n), "tier": 3, "tag": "wordplay", "lang": lang, "name": {lang: name}, "items": []}
        cats.append(cur)
    elif "lang" in cur:
        cur["items"].append({"w": {cur["lang"]: line}})
    else:
        p = line.split(";")
        it = {"w": {"ru": p[0], "en": p[1], "nl": p[2]}}
        if len(p) > 3 and p[3]:
            it["e"] = p[3]
        if len(p) > 4 and p[4]:
            it["c"] = p[4]
        cur["items"].append(it)
svg_dir = os.path.join(root, "tools/emoji_svg")
os.makedirs(svg_dir, exist_ok=True)
for c in cats:
    for it in c["items"]:
        e = it.get("e")
        if not e:
            continue
        dst = os.path.join(svg_dir, e + ".svg")
        if not os.path.exists(dst):
            try:
                urllib.request.urlretrieve("https://cdn.jsdelivr.net/gh/jdecked/twemoji@latest/assets/svg/%s.svg" % e, dst)
            except Exception as ex:
                print("MISSING emoji", e, it["w"], ex)
                del it["e"]
json.dump({"categories": cats}, open(os.path.join(root, "data/content.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=0)
print(len(cats), "categories,", sum(len(c["items"]) for c in cats), "items")
