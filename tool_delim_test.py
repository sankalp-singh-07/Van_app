import urllib.parse, json, urllib.request, time

def trans(text, src='en', tgt='es'):
    url = "https://api.mymemory.translated.net/get"
    data = urllib.parse.urlencode({"q": text, "langpair": f"{src}|{tgt}"}).encode()
    req = urllib.request.Request(url, data=data)
    with urllib.request.urlopen(req, timeout=15) as r:
        resp = json.loads(r.read().decode())
        return resp['responseData']['translatedText'], resp

delims = [
    "__SPLIT__",
    "__BATCH_SPLIT__",
    "##SPLIT##",
    "@@SPLIT@@",
    "|||SPLIT|||",
    "🔷",
    "\n__S__\n",
    "XXXXSPLITXXXX",
]

base = "Retry"
for d in delims:
    joint = d.join(["Retry", "Online", "Test"])
    transed, resp = trans(joint, 'en', 'fr')
    print(f"delim {repr(d):20} -> {repr(transed[:80])} | preserved? {d in transed} | alt {d.lower() in transed.lower()}")
    time.sleep(0.6)

# Test ICU other preservation for es
print("\n=== ICU other test es ===")
text = "{count, plural, =1{1 entry} other{{count} entries}}"
for tgt in ['es','fr','de','pt-BR','it','ja','ko','zh']:
    t, _ = trans(text, 'en', tgt)
    print(tgt, "->", t, " | other preserved:", "other" in t)
    time.sleep(0.6)
