import json, pathlib, urllib.parse, urllib.request, time, re, html
SRC = pathlib.Path("lib/l10n/app_en.arb")
data = json.loads(SRC.read_text(encoding="utf-8"))
keys = [k for k in data.keys() if not k.startswith("@")]
print(f"keys {len(keys)}")
# test 20
test_keys = keys[:20]
test_texts = [data[k] for k in test_keys]
print("EN samples:")
for k,t in zip(test_keys[:5], test_texts[:5]):
    print(k, t[:80])

# test translate batch
DELIM="__SPLIT__"
def mymem(text, src="en", tgt="fr"):
    url="https://api.mymemory.translated.net/get"
    d=urllib.parse.urlencode({"q": text, "langpair": f"{src}|{tgt}"}).encode()
    req=urllib.request.Request(url, data=d)
    with urllib.request.urlopen(req, timeout=20) as r:
        resp=json.loads(r.read().decode("utf-8"))
        return resp["responseData"]["translatedText"], resp

joint=DELIM.join(test_texts[:8])
t,r=mymem(joint, "en", "fr")
print("\nFR batch raw snippet:", t[:1000])
print("delim in:", DELIM in t)
if DELIM in t:
    parts=t.split(DELIM)
    print("parts", len(parts))
    for en,tr in zip(test_texts[:8], parts):
        print(f"  EN:{en[:40]!r} -> FR:{tr[:50]!r}")

# test each locale single
for loc in ["fr","de","es","it","pt-BR","ja","ko","zh-CN"]:
    t,r=mymem(test_texts[3], "en", loc)
    print(f"{loc}: {t[:80]!r} other in? {'other' in t}")
    time.sleep(0.6)
