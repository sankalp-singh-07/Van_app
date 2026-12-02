import urllib.parse, json, urllib.request, time, re

def trans_one(text, src='en', tgt='fr'):
    url = "https://api.mymemory.translated.net/get"
    data = urllib.parse.urlencode({"q": text, "langpair": f"{src}|{tgt}"}).encode()
    req = urllib.request.Request(url, data=data)
    with urllib.request.urlopen(req, timeout=15) as r:
        resp = json.loads(r.read().decode())
        return resp['responseData']['translatedText'], resp

# Test ICU other preservation
text = "{count, plural, =1{1 entry} other{{count} entries}}"
for tgt in ['fr','de','es','it','pt-BR','ja','ko','zh']:
    t, _ = trans_one(text, 'en', tgt)
    print(tgt, "->", repr(t), "| other:", "other" in t, "| otras:", "otras" in t)
    time.sleep(0.7)

print("\n=== batch with __SPLIT__ ===")
texts = ["Retry","Online","Nothing logged yet. Estimates until you log a fill.", "{feature} unavailable offline.", "{count, plural, =1{1 entry logged} other{{count} entries logged}}", "Solar forecast unavailable.", "Vantera", "OFF-GRID FOR", "paused -- last updated {date}", "ALL SYNCED"]
for tgt in ['es','fr','de']:
    joint = "__SPLIT__".join(texts)
    transed, resp = trans_one(joint, 'en', tgt)
    print(f"\n{tgt} raw:", repr(transed[:300]))
    # split
    parts = transed.split("__SPLIT__")
    print(f"{tgt} parts len {len(parts)} vs {len(texts)}")
    for i, (en, tr) in enumerate(zip(texts, parts)):
        print(f"  {i}: {en[:25]} -> {tr[:40]}")
    # check other
    if "otras" in transed or "autres" in transed.lower():
        print("  WARNING ICU other translated!")
    time.sleep(0.8)
