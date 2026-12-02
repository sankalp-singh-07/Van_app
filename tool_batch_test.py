import urllib.parse, json, urllib.request, time

def trans_batch(texts, src='en', tgt='fr'):
    # Join with unique delimiter that won't be translated
    delimiter = "\n|||NEXT|||\n"
    joint = delimiter.join(texts)
    # Use POST to avoid URL length limit
    url = "https://api.mymemory.translated.net/get"
    data = urllib.parse.urlencode({"q": joint, "langpair": f"{src}|{tgt}"}).encode()
    req = urllib.request.Request(url, data=data)
    with urllib.request.urlopen(req, timeout=15) as r:
        resp = json.loads(r.read().decode())
        translated = resp['responseData']['translatedText']
        # MyMemory returns translated delimiter possibly altered? Check
        parts = translated.split(delimiter)
        # If delimiter was translated/mangled, try split by variants
        if len(parts) != len(texts):
            # try split by "|||NEXT|||" without newlines
            parts = translated.split("|||NEXT|||")
            if len(parts) != len(texts):
                # fallback: split by newline patterns
                print(f"WARNING: batch split failed {len(parts)} vs {len(texts)}")
                print("translated:", translated[:500])
        return parts, translated, resp

texts = [
    "Retry",
    "Online",
    "Nothing logged yet. Estimates until you log a fill.",
    "{feature} unavailable offline.",
    "{count, plural, =1{1 entry logged} other{{count} entries logged}}",
    "Solar forecast unavailable.",
    "Vantera", # brand should stay
    "OFF-GRID FOR",
    "paused — last updated {date}",
    "ALL SYNCED"
]

for tgt in ['fr','de','es']:
    print(f"\n=== {tgt} batch test ===")
    try:
        parts, raw, resp = trans_batch(texts, 'en', tgt)
        print(f"quota: {resp.get('quotaFinished')}, match: {resp['responseData'].get('match')}")
        for i, (en, fr) in enumerate(zip(texts, parts)):
            print(f"{i}: EN={en[:40]} -> {fr[:60]}")
        time.sleep(1)
    except Exception as e:
        import traceback; traceback.print_exc()
