import re, json, pathlib
from tool_gen_single_v2 import simple_protect, simple_restore
from googletrans import Translator

tests = [
    "Offline. {detail}",
    "{feature} unavailable offline.",
    "{count, plural, =1{1 entry} other{{count} entries}}",
    "paused — last updated {date}",
    "{control} in {value} takes you to {duration}.",
    "{count} TO SYNC",
    "Hors ligne. {detail}", # already French, should not happen
]

for t in tests:
    p, m = simple_protect(t)
    print(f"EN: {t!r}")
    print(f"  protected: {p!r}")
    print(f"  mapping: {m}")
    restored = simple_restore(p, m)
    print(f"  restored: {restored!r} match:{restored==t}")
    print()

# Test with translator
translator = Translator()
samples = ["Offline. {detail}", "{feature} unavailable offline.", "{control} in {value} takes you to {duration}.", "{count, plural, =1{1 entry} other{{count} entries}}"]
for s in samples:
    p, m = simple_protect(s)
    print(f"\nTranslating protected: {p!r}")
    try:
        res = translator.translate(p, src='en', dest='fr').text
        print(f"  fr raw: {res!r}")
        restored = simple_restore(res, m)
        print(f"  fr restored: {restored!r}")
        # Check placeholder preserved
        placeholders_ok = all(ph in restored for ph in ["{detail}", "{feature}", "{control}", "{value}", "{duration}", "{count}"] if ph in s)
        print(f"  placeholders ok: {placeholders_ok}")
    except Exception as e:
        print(e)
