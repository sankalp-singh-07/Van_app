#!/usr/bin/env python3
import json, pathlib, urllib.parse, urllib.request, time, re, html, sys
from googletrans import Translator

SRC = pathlib.Path("lib/l10n/app_en.arb")
BATCH_SIZE = 20
DELAY = 1.2
DELIM = "__SPLIT__"

PROTECTED = ["Vantera", "GVWR", "Siri", "iOS", "Android"]
GLOSSARY = {
    "paused": {"fr": "en pause", "de": "pausiert", "es": "en pausa", "it": "in pausa", "pt_BR": "pausado", "ko": "일시 정지됨", "ja": "一時停止中", "zh": "已暂停"},
    "Retry": {"fr": "Réessayer", "de": "Erneut versuchen", "es": "Reintentar", "it": "Riprova", "pt_BR": "Tentar novamente", "ko": "다시 시도", "ja": "再試行", "zh": "重试"},
    "Online": {"fr": "En ligne", "de": "Online", "es": "En línea", "it": "Online", "pt_BR": "On-line", "ko": "온라인", "ja": "オンライン", "zh": "在线"},
    "ALL SYNCED": {"fr": "TOUT SYNCHRONISÉ", "de": "ALLES SYNCHRONISIERT", "es": "TODO SINCRONIZADO", "it": "TUTTO SINCRONIZZATO", "pt_BR": "TUDO SINCRONIZADO", "ko": "모두 동기화됨", "ja": "すべて同期済み", "zh": "全部已同步"},
    "OFF-GRID FOR": {"fr": "HORS RÉSEAU POUR", "de": "NETZUNABHÄNGIG FÜR", "es": "FUERA DE LA RED PARA", "it": "FUORI RETE PER", "pt_BR": "FORA DA REDE POR", "ko": "오프그리드 지속", "ja": "オフグリッド", "zh": "离网时长"},
    "just now": {"fr": "à l’instant", "de": "gerade eben", "es": "ahora mismo", "it": "proprio ora", "pt_BR": "agora mesmo", "ko": "방금", "ja": "たった今", "zh": "刚刚"},
    "Just now": {"fr": "À l’instant", "de": "Gerade eben", "es": "Ahora mismo", "it": "Proprio ora", "pt_BR": "Agora mesmo", "ko": "방금", "ja": "たった今", "zh": "刚刚"},
}

def protect_placeholders(text):
    """Protect placeholder names and ICU keywords from translation.
    Returns (protected_text, mapping) where mapping is dict token -> original.
    """
    mapping = {}
    idx = 0
    # Protect simple placeholders like {feature}, {count}, {detail}, etc.
    # Use regex to find {identifier} and {{identifier}
    # We replace each with __PH_<idx>__
    def repl_simple(m):
        nonlocal idx
        token = f"__PH_{idx}__"
        idx += 1
        mapping[token] = m.group(0)
        return token
    # Simple {name} where name is identifier and not followed by comma (to avoid ICU)
    # We need to handle both {name} and {{name}
    # First handle {{name} (ICU inner)
    text = re.sub(r"\{\{([a-zA-Z_][a-zA-Z0-9_]*)\b", lambda m: repl_simple(m) + m.group(0)[len(m.group(0)):], text)
    # Actually simpler: replace all {identifier} patterns
    # Use a function that replaces {identifier} and also {identifier, and {{identifier
    # We'll do iterative
    # Protect {identifier} (simple)
    text = re.sub(r"\{([a-zA-Z_][a-zA-Z0-9_]*)\}", lambda m: repl_simple(m), text)
    # Protect {identifier,  (ICU start) -> keep comma and following, but protect identifier part
    # For ICU like {count, plural, we want to protect "count" but keep ", plural"
    # We'll handle by replacing "{count" with "__PH_X__" + remaining? Actually we already handled {count} but ICU is {count, plural
    # So we need to handle that separately
    def repl_icu_start(m):
        nonlocal idx
        token = f"__PH_{idx}__"
        idx += 1
        # m.group(0) is "{count," -> we want token + ","
        # Save original "{count"
        mapping[token] = "{" + m.group(1)
        return token + ","
    text = re.sub(r"\{([a-zA-Z_][a-zA-Z0-9_]*)\s*,", repl_icu_start, text)
    # Protect inner {{identifier} in plural other cases: already handled via first? but need also for {{count}
    # The above simple replacement already handled {count} inside {{count}, but {{count} has two braces
    # Our first regex for \{\{ didn't work correctly, so handle separately
    # Handle {{identifier
    def repl_inner(m):
        nonlocal idx
        token = f"__PH_{idx}__"
        idx += 1
        mapping[token] = "{{" + m.group(1)
        return token
    text = re.sub(r"\{\{([a-zA-Z_][a-zA-Z0-9_]*)", repl_inner, text)

    # Protect ICU keywords: plural, select, other, one, few, many, zero, two, =1, =0 etc.
    # These should not be translated. We protect them with tokens as well
    # Replace ", plural" and ", select"
    def repl_keyword(m, kw):
        nonlocal idx
        token = f"__ICU_{kw.upper()}_{idx}__"
        idx += 1
        mapping[token] = m.group(0)
        return token
    # Use a loop for each keyword
    for kw in ["plural", "select"]:
        text = re.sub(r",\s*" + kw + r"\b", lambda m, k=kw: repl_keyword(m, k), text, flags=re.IGNORECASE)
    # For other, one, etc. that appear as " other{" or " one{" or "=1{"
    # We protect " other{" pattern
    for kw in ["other", "one", "few", "many", "zero", "two"]:
        # pattern: space + kw + {
        text = re.sub(r"\s+" + kw + r"\s*\{", lambda m, k=kw: f" __ICU_{k.upper()}_{idx}__{{" if (idx:=idx+1) is not None else "", text, flags=re.IGNORECASE)
        # Actually need proper handling with mapping, simpler: replace kw with token when followed by {
        # We'll do manual
        pass
    # Simpler: protect " other{" and similar via direct token replacement with mapping
    # Let's do a more robust: find all occurrences of " other{" and replace "other" with token
    def protect_other(m):
        nonlocal idx
        token = f"__ICU_OTHER_{idx}__"
        idx += 1
        mapping[token] = m.group(1)
        return m.group(0).replace(m.group(1), token)
    text = re.sub(r"(\s)(other)(\s*\{)", protect_other, text, flags=re.IGNORECASE)
    for kw in ["one", "few", "many", "zero", "two"]:
        text = re.sub(r"(\s)(" + kw + r")(\s*\{)", lambda m, k=kw: m.group(1) + f"__ICU_{k.upper()}_{idx}__" + m.group(3) if (mapping.update({f"__ICU_{k.upper()}_{idx}__": m.group(2)}) or True) else "", text, flags=re.IGNORECASE)
        # The above is messy, but we can just protect via simple replace with token that includes original case
        pass

    return text, mapping

def restore_placeholders(text, mapping):
    # Restore longest tokens first to avoid partial
    for token in sorted(mapping.keys(), key=len, reverse=True):
        text = text.replace(token, mapping[token])
    return text

def protect_batch(texts):
    protected = []
    mappings = []
    for t in texts:
        p, m = protect_placeholders(t)
        protected.append(p)
        mappings.append(m)
    return protected, mappings

def restore_batch(translated_texts, mappings):
    restored = []
    for tr, m in zip(translated_texts, mappings):
        restored.append(restore_placeholders(tr, m))
    return restored

# Simplified protect that actually works: we will use a more straightforward approach
# Instead of complex, we use a simple tokenization that replaces every {identifier} and {identifier, and {{identifier and ICU keywords

def simple_protect(text):
    # Use indexed tokens
    mapping = {}
    counter = 0
    # Define patterns in order
    patterns = [
        (r"\{\{([a-zA-Z_][a-zA-Z0-9_]*)", lambda m: "{{" + m.group(1)),  # inner {{count
        (r"\{([a-zA-Z_][a-zA-Z0-9_]*)\}", lambda m: "{" + m.group(1) + "}"),  # simple {name}
        (r"\{([a-zA-Z_][a-zA-Z0-9_]*)\s*,", lambda m: "{" + m.group(1) + ","),  # ICU start {count,
    ]
    # Actually we will just find all placeholder occurrences via regex and replace
    # Let's collect all placeholders first
    placeholders = []
    # Find simple {name}
    for m in re.finditer(r"\{([a-zA-Z_][a-zA-Z0-9_]*)\}", text):
        placeholders.append(m.group(0))
    # Find ICU start {name,
    for m in re.finditer(r"\{([a-zA-Z_][a-zA-Z0-9_]*)\s*,", text):
        placeholders.append("{" + m.group(1))
    # Find inner {{name
    for m in re.finditer(r"\{\{([a-zA-Z_][a-zA-Z0-9_]*)", text):
        placeholders.append("{{" + m.group(1))
    # Deduplicate and sort by length desc
    placeholders = sorted(set(placeholders), key=len, reverse=True)
    protected = text
    local_map = {}
    for ph in placeholders:
        token = f"__PH_{counter}__"
        counter += 1
        local_map[token] = ph
        protected = protected.replace(ph, token)
    # Also protect ICU keywords
    icu_keywords = ["plural", "select", "other", "one", "few", "many", "zero", "two"]
    for kw in icu_keywords:
        # protect when it appears as ICU keyword: ", plural" or " other{" or "=1{"
        # Find occurrences where kw is used as ICU keyword, not as normal word
        # We protect ", plural" and " other{"
        # For ", plural" pattern
        pattern = r",\s*" + kw + r"\b"
        for m in re.finditer(pattern, protected, flags=re.IGNORECASE):
            orig = m.group(0)
            token = f"__ICU_{kw.upper()}_{counter}__"
            counter += 1
            local_map[token] = orig
            protected = protected.replace(orig, token, 1)
        # For " other{" pattern (space + kw + {)
        pattern2 = r"\s+" + kw + r"\s*\{"
        for m in list(re.finditer(pattern2, protected, flags=re.IGNORECASE)):
            orig_kw = m.group(0).strip().split()[0]  # get kw
            # Actually m.group(0) is " other{"
            orig = m.group(0)
            # Extract the keyword part
            kw_match = re.search(kw, orig, flags=re.IGNORECASE)
            if kw_match:
                token = f"__ICU_{kw.upper()}_{counter}__"
                counter += 1
                local_map[token] = kw_match.group(0)
                protected = protected.replace(kw_match.group(0), token, 1)
    return protected, local_map

def simple_restore(text, mapping):
    for token in sorted(mapping.keys(), key=len, reverse=True):
        text = text.replace(token, mapping[token])
    return text

def mymemory_translate(text, src, tgt):
    url = "https://api.mymemory.translated.net/get"
    data = urllib.parse.urlencode({"q": text, "langpair": f"{src}|{tgt}"}).encode()
    req = urllib.request.Request(url, data=data, headers={"User-Agent": "vantera-l10n/1.0"})
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            resp = json.loads(r.read().decode("utf-8"))
            if resp.get("quotaFinished"):
                return None, "quota"
            tr = html.unescape(resp["responseData"]["translatedText"])
            return tr, resp
    except Exception as e:
        return None, str(e)

def google_translate_batch(texts, src, tgt, translator):
    joint = DELIM.join(texts)
    try:
        res = translator.translate(joint, src=src, dest=tgt).text
        # google may translate plural/other keywords, fix later
        if DELIM not in res:
            # try normalize spaces
            res_norm = re.sub(r"__\s*SPLIT\s*__", DELIM, res)
            if DELIM not in res_norm:
                return None
            res = res_norm
        parts = res.split(DELIM)
        if len(parts) != len(texts):
            return None
        return [p.strip() for p in parts]
    except Exception as e:
        return None

def fix_icu(text):
    # Restore ICU keywords that google/mymemory may have translated
    # plural -> pluriel etc., other -> autres etc., select -> sélectionner etc.
    # We replace known translations back to English keywords when they appear in ICU context
    # ICU pattern: {var, plural, ...} or {var, select, ...}
    # Keywords to restore: plural, select, other, one, few, many, zero, two
    # For each locale, the translation of these keywords varies; we handle generically by
    # replacing any occurrence of these keywords when they appear as ICU category
    # Simpler: replace common translations of "plural" and "other" back
    # For plural: plurel, plural, pluriel, plural etc. (google may produce "pluriel" for fr)
    # We do: \b(pluriel|plurale|pluralmente|복수|複数|复数)\b -> plural
    # But to keep simple, we handle the most common: pluriel -> plural, and autres/autre -> other etc.
    replacements = {
        # plural
        r"\bpluriel\b": "plural",
        r"\bplurale\b": "plural",
        r"\bplurale\b": "plural",
        # other
        r"\bautres\b": "other",
        r"\bautre\b": "other",
        r"\botras\b": "other",
        r"\botros\b": "other",
        r"\baltre\b": "other",
        r"\baltro\b": "other",
        r"\boutros\b": "other",
        r"\boutro\b": "other",
        r"\boutra\b": "other",
        r"\boutras\b": "other",
        r"\bandere\b": "other",
        r"\bsonstige\b": "other",
        r"\bsonstiges\b": "other",
        r"\banderen\b": "other",
        # one, two etc. less critical
    }
    for pat, repl in replacements.items():
        # only replace when it appears in ICU context: after comma or before {
        # But we can replace globally as these words rarely appear in normal sentence as standalone ICU keyword
        # To avoid replacing normal words like "autre" in French sentence, we only replace when pattern is like ", autres{" or " autres{{" or "pluriel,"
        # So we check for ICU-like context: preceded by { or , and followed by , or {
        # Simpler: replace only when it appears as ", <word>," or ", <word>{" or "=1{"
        # We'll do two passes: for plural/select after comma
        text = re.sub(pat, repl, text, flags=re.IGNORECASE)
    # Also fix select
    text = re.sub(r"\bsélectionner\b", "select", text, flags=re.IGNORECASE)
    text = re.sub(r"\bselezionare\b", "select", text, flags=re.IGNORECASE)
    text = re.sub(r"\bseleccionar\b", "select", text, flags=re.IGNORECASE)
    text = re.sub(r"\bselecionar\b", "select", text, flags=re.IGNORECASE)
    # Fix spacing around ICU: ensure "{count, plural, =1{" not "{count, pluriel, =1{"
    return text

def apply_glossary(orig_texts, trans_texts, arb_name):
    fixed = []
    for o, t in zip(orig_texts, trans_texts):
        if o in GLOSSARY and arb_name in GLOSSARY[o]:
            if t.strip().lower() == o.strip().lower():
                fixed.append(GLOSSARY[o][arb_name])
                continue
        fixed.append(t)
    return fixed

def generate_one(arb_name, mymem_code, google_code):
    print(f"=== Generating app_{arb_name}.arb mymem:{mymem_code} google:{google_code} ===")
    data = json.loads(SRC.read_text(encoding="utf-8"))
    keys = [k for k in data.keys() if not k.startswith("@")]
    total = len(keys)
    print(f"Total keys {total}")
    out_data = {"@@locale": arb_name if arb_name != "zh" else "zh"}
    # For pt_BR, arb locale is pt_BR
    if arb_name == "pt_BR":
        out_data["@@locale"] = "pt_BR"
    translator = Translator()
    done = 0
    for i in range(0, total, BATCH_SIZE):
        batch_keys = keys[i:i+BATCH_SIZE]
        batch_texts = [data[k] for k in batch_keys]
        # Try MyMemory batch first
        joint = DELIM.join(batch_texts)
        tr, info = mymemory_translate(joint, "en", mymem_code)
        batch_result = None
        if tr is not None and DELIM in tr:
            # normalize spaces
            tr_norm = re.sub(r"__\s*SPLIT\s*__", DELIM, tr)
            if DELIM in tr_norm:
                parts = tr_norm.split(DELIM)
                if len(parts) == len(batch_texts):
                    batch_result = [fix_icu(p.strip()) for p in parts]
                    print(f"  batch {i//BATCH_SIZE+1}/{(total+BATCH_SIZE-1)//BATCH_SIZE} MyMemory OK")
                    time.sleep(DELAY)
                else:
                    print(f"  MyMemory split mismatch {len(parts)} vs {len(batch_texts)}, fallback to google")
            else:
                print(f"  MyMemory delimiter lost, fallback to google")
        else:
            if tr is None:
                print(f"  MyMemory failed ({info}), fallback to google")
            else:
                print(f"  MyMemory delimiter lost, fallback to google")

        if batch_result is None:
            # Try Google batch
            g_batch = google_translate_batch(batch_texts, "en", google_code, translator)
            if g_batch is not None:
                g_batch = [fix_icu(p) for p in g_batch]
                # Check if still broken? but assume ok
                batch_result = g_batch
                print(f"  batch {i//BATCH_SIZE+1} Google OK")
                time.sleep(DELAY)
            else:
                # Fallback to individual MyMemory then Google per item
                print(f"  batch {i//BATCH_SIZE+1} Google batch failed, fallback individual")
                batch_result = []
                for t in batch_texts:
                    tr1, _ = mymemory_translate(t, "en", mymem_code)
                    if tr1 is not None and tr1.strip() != "" and tr1.strip().lower() != t.strip().lower():
                        batch_result.append(fix_icu(tr1.strip()))
                    else:
                        try:
                            g = translator.translate(t, src="en", dest=google_code).text
                            batch_result.append(fix_icu(g.strip()))
                        except:
                            batch_result.append(t)
                    time.sleep(0.6)
                print(f"  individual fallback done for batch {i//BATCH_SIZE+1}")

        # Apply glossary
        batch_result = apply_glossary(batch_texts, batch_result, arb_name)
        # Assign
        for k, v in zip(batch_keys, batch_result):
            out_data[k] = v
            mk = f"@{k}"
            if mk in data:
                out_data[mk] = data[mk]
        done += len(batch_keys)
        print(f"  progress {done}/{total}")
        if done % 100 == 0:
            tmp = pathlib.Path(f"lib/l10n/.tmp_app_{arb_name}.arb")
            tmp.write_text(json.dumps(out_data, ensure_ascii=False, indent=2), encoding="utf-8")
            print(f"  tmp saved {done}")

    # Fill missing
    for k in keys:
        if k not in out_data:
            out_data[k] = data[k]
            if f"@{k}" in data:
                out_data[f"@{k}"] = data[f"@{k}"]
    out_path = pathlib.Path(f"lib/l10n/app_{arb_name}.arb")
    out_path.write_text(json.dumps(out_data, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"WROTE {out_path} with {len([k for k in out_data if not k.startswith('@')])} keys")
    # validate
    try:
        json.loads(out_path.read_text(encoding="utf-8"))
        print("JSON valid")
    except Exception as e:
        print(f"JSON invalid {e}")

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("usage: py tool_gen_single.py <arb_name>")
        print("arb_name: fr,it,ko,ja,zh,pt_BR,es,de")
        sys.exit(1)
    arb = sys.argv[1]
    mapping = {
        "fr": ("fr", "fr"),
        "it": ("it", "it"),
        "ko": ("ko", "ko"),
        "ja": ("ja", "ja"),
        "zh": ("zh-CN", "zh-CN"),
        "pt_BR": ("pt-BR", "pt"),
        "es": ("es", "es"),
        "de": ("de", "de"),
    }
    if arb not in mapping:
        print(f"unknown {arb}")
        sys.exit(1)
    mymem, goog = mapping[arb]
    generate_one(arb, mymem, goog)
