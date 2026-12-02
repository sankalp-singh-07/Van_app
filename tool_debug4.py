from tool_gen_single_v2 import simple_protect, simple_restore
from googletrans import Translator

sample = "{count, plural, =1{1 entry logged — model accuracy improving} other{{count} entries logged — model accuracy improving}}"
p, m = simple_protect(sample)
print("ORIG", repr(sample))
print("PROT", repr(p))
print("MAP", m)
translator = Translator()
for tgt in ["de","fr"]:
    res = translator.translate(p, src='en', dest=tgt).text
    print(f"\n{tgt} PROT TRANSLATED: {repr(res)}")
    restored = simple_restore(res, m)
    print(f"{tgt} RESTORED: {repr(restored)}")
    print("has_token", "__973" in restored or "__PH" in restored)
    print("other preserved", "other" in restored)
    print("plural preserved", "plural" in restored)
