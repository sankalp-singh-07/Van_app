from tool_gen_single_v2 import simple_protect, simple_restore
from googletrans import Translator

samples = [
    "{count, plural, =1{1 entry} other{{count} entries}}",
    "{count, plural, =1{1 Region} other{{count} Regionen}}",
    "Offline. {detail}",
]

translator = Translator()
for src in samples:
    p, m = simple_protect(src)
    print(f"ORIG: {src!r}")
    print(f"PROTECTED: {p!r}")
    print(f"MAPPING: {m}")
    for tgt in ["fr","de","es","it","pt","ja","ko","zh-CN"]:
        try:
            res = translator.translate(p, src='en', dest=tgt).text
            restored = simple_restore(res, m)
            print(f"  {tgt}: {restored[:120]!r} | other preserved: {'other' in restored} | plural preserved: {'plural' in restored}")
        except Exception as e:
            print(f"  {tgt} error {e}")
    print()
