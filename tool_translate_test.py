import urllib.parse, json, urllib.request, time

def gtrans(q, src='en', tgt='fr'):
    url = f"https://translate.googleapis.com/translate_a/single?client=gtx&sl={src}&tl={tgt}&dt=t&q={urllib.parse.quote(q)}"
    with urllib.request.urlopen(url, timeout=10) as r:
        data = json.loads(r.read().decode())
        return ''.join([seg[0] for seg in data[0]])

tests = ["Retry", "{feature} unavailable offline.", "Hello World", "Nothing logged yet. Estimates until you log a fill.", "{count, plural, =1{1 entry} other{{count} entries}}"]
for t in tests:
    print("EN:", t)
    try:
        print("FR gtrans:", gtrans(t, 'en', 'fr'))
    except Exception as e:
        print("error", e)
    print()
    time.sleep(0.5)
