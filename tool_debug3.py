import re

def simple_protect_debug(text):
    mapping = {}
    counter = 0
    protected = text
    print(f"ORIG: {repr(text)}")
    icu_keywords = ["plural", "select", "other", "one", "few", "many", "zero", "two"]
    for kw in icu_keywords:
        for m in list(re.finditer(r",\s*" + kw + r"\b", protected, flags=re.IGNORECASE)):
            orig = m.group(0)
            token = f"__973_{counter}__"
            counter += 1
            mapping[token] = orig
            print(f"  ICU ', {kw}' found {repr(orig)} -> {token}")
            protected = protected.replace(orig, token, 1)
            print(f"    after: {repr(protected[:100])}")
        for m in list(re.finditer(r"\s" + kw + r"\s*\{", protected, flags=re.IGNORECASE)):
            kw_match = re.search(kw, m.group(0), flags=re.IGNORECASE)
            if kw_match:
                orig_kw = kw_match.group(0)
                token = f"__973_{counter}__"
                counter += 1
                mapping[token] = orig_kw
                print(f"  ICU ' {kw}{{' found {repr(m.group(0))} kw {repr(orig_kw)} -> {token}")
                protected = protected.replace(orig_kw, token, 1)
                print(f"    after: {repr(protected[:100])}")
    print(f"After ICU: {repr(protected)}")
    placeholders = set()
    for m in re.finditer(r"\{\{([a-zA-Z_][a-zA-Z0-9_]*)", protected):
        ph = "{{" + m.group(1)
        placeholders.add(ph)
        print(f" PH '{{{{' found {repr(ph)}")
    for m in re.finditer(r"\{([a-zA-Z_][a-zA-Z0-9_]*)\}", protected):
        ph = "{" + m.group(1) + "}"
        placeholders.add(ph)
        print(f"  PH '{{}}' found {repr(ph)}")
    for m in re.finditer(r"\{([a-zA-Z_][a-zA-Z0-9_]*)\s*,", protected):
        ph = "{" + m.group(1)
        placeholders.add(ph)
        print(f"  PH '{{,' found {repr(ph)}")
    print(f"Placeholders set: {placeholders}")
    for ph in sorted(placeholders, key=len, reverse=True):
        token = f"__PH_{counter}__"
        counter += 1
        mapping[token] = ph
        print(f"  Replacing {repr(ph)} -> {token}")
        protected = protected.replace(ph, token)
        print(f"    after: {repr(protected[:120])}")
    print(f"Final protected: {repr(protected)}")
    print(f"Mapping: {mapping}")
    return protected, mapping

sample = "{count, plural, =1{1 entry logged — model accuracy improving} other{{count} entries logged — model accuracy improving}}"
simple_protect_debug(sample)
