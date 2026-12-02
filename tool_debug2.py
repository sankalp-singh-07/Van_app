from tool_gen_single_v2 import simple_protect, simple_restore
from googletrans import Translator

sample = "{count, plural, =1{1 entry logged — model accuracy improving} other{{count} entries logged — model accuracy improving}}"
p, m = simple_protect(sample)
print("ORIG", repr(sample))
print("PROT", repr(p))
print("MAP", m)
translator = Translator()
for tgt in ["de","fr","es"]:
    res = translator.translate(p, src='en', dest=tgt).text
    print(f"\n{tgt} PROT TRANSLATED: {repr(res)}")
    restored = simple_restore(res, m)
    print(f"{tgt} RESTORED: {repr(restored)}")
    # Check if restored still has tokens
    has_token = "__973" in restored or "__PH" in restored
    print(f"has_token leftover: {has_token}")

# Also test with batch
samples = [sample, "Offline. {detail}"]
from tool_gen_single_v2 import DELIM
protected = []
mappings = []
for s in samples:
    p,m = simple_protect(s)
    protected.append(p)
    mappings.append(m)
joint = DELIM.join(protected)
print("\nJOINT PROT", repr(joint))
for tgt in ["de"]:
    res = translator.translate(joint, src='en', dest=tgt).text
    print(f"\n{tgt} JOINT TRANSLATED: {repr(res)}")
    # split
    parts = res.split(DELIM)
    print(f"parts len {len(parts)}")
    for i, (part, mp) in enumerate(zip(parts, mappings)):
        restored = simple_restore(part, mp)
        print(f" part {i} restored: {repr(restored[:100])} has_token: {'__973' in restored or '__PH' in restored}")
