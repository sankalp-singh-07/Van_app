#!/usr/bin/env python3
import json, pathlib, urllib.parse, urllib.request, time, re, html, sys
from googletrans import Translator

SRC = pathlib.Path("lib/l10n/app_en.arb")
BATCH_SIZE = 20
DELAY = 1.2
DELIM = "__973451__"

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

def simple_protect(text):
    mapping = {}
    counter = 0
    protected = text
    # Protect ICU keywords FIRST, before placeholders, so that " other{{" is correctly identified
    # Use numeric tokens without English words to avoid translation (e.g., __973_0__ not __ICU_PLURAL_0__)
    icu_keywords = ["plural", "select", "other", "one", "few", "many", "zero", "two"]
    for kw in icu_keywords:
        # Pattern ", kw" (e.g., ", plural")
        for m in list(re.finditer(r",\s*" + kw + r"\b", protected, flags=re.IGNORECASE)):
            orig = m.group(0)
            token = f"__973_{counter}__"
            counter += 1
            mapping[token] = orig
            protected = protected.replace(orig, token, 1)
        # Pattern " kw{" (e.g., " other{") - also handle " other{{"
        for m in list(re.finditer(r"\s" + kw + r"\s*\{", protected, flags=re.IGNORECASE)):
            kw_match = re.search(kw, m.group(0), flags=re.IGNORECASE)
            if kw_match:
                orig_kw = kw_match.group(0)
                token = f"__973_{counter}__"
                counter += 1
                mapping[token] = orig_kw
                protected = protected.replace(orig_kw, token, 1)
    # Now collect placeholders to protect: {name}, {{name} - NOT {name, (ICU start, already handled)
    placeholders = set()
    for m in re.finditer(r"\{\{([a-zA-Z_][a-zA-Z0-9_]*)", protected):
        placeholders.add("{{" + m.group(1))
    for m in re.finditer(r"\{([a-zA-Z_][a-zA-Z0-9_]*)\}", protected):
        placeholders.add("{" + m.group(1) + "}")
    # Sort longest first
    for ph in sorted(placeholders, key=len, reverse=True):
        token = f"__PH_{counter}__"
        counter += 1
        mapping[token] = ph
        protected = protected.replace(ph, token)
    return protected, mapping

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

def google_translate_batch_protected(texts, src, tgt, translator):
    # Protect each text
    protected_texts = []
    mappings = []
    for t in texts:
        p, m = simple_protect(t)
        protected_texts.append(p)
        mappings.append(m)
    joint = DELIM.join(protected_texts)
    try:
        res = translator.translate(joint, src=src, dest=tgt).text
        # Normalize delimiter spaces (e.g., "__ 973451 __" -> "__973451__")
        res_norm = re.sub(r"__\s*973451\s*__", DELIM, res)
        if DELIM not in res_norm:
            return None
        parts = res_norm.split(DELIM)
        if len(parts) != len(texts):
            return None
        # Restore each
        restored = []
        for p, m in zip(parts, mappings):
            restored.append(simple_restore(p.strip(), m))
        return restored
    except Exception as e:
        return None

def google_translate_single_protected(text, src, tgt, translator):
    p, m = simple_protect(text)
    try:
        res = translator.translate(p, src=src, dest=tgt).text
        return simple_restore(res.strip(), m)
    except:
        return None

def mymemory_translate_protected(texts, src, tgt):
    protected_texts = []
    mappings = []
    for t in texts:
        p, m = simple_protect(t)
        protected_texts.append(p)
        mappings.append(m)
    joint = DELIM.join(protected_texts)
    tr, info = mymemory_translate(joint, src, tgt)
    if tr is None or DELIM not in tr:
        # try normalize
        if tr is not None:
            tr_norm = re.sub(r"__\s*973451\s*__", DELIM, tr)
            if DELIM in tr_norm:
                tr = tr_norm
            else:
                return None
        else:
            return None
    # Normalize delimiter
    tr = re.sub(r"__\s*973451\s*__", DELIM, tr)
    parts = tr.split(DELIM)
    if len(parts) != len(texts):
        return None
    restored = []
    for p, m in zip(parts, mappings):
        restored.append(simple_restore(p.strip(), m))
    return restored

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
    if arb_name == "pt_BR":
        out_data["@@locale"] = "pt_BR"
    translator = Translator()
    done = 0
    for i in range(0, total, BATCH_SIZE):
        batch_keys = keys[i:i+BATCH_SIZE]
        batch_texts = [data[k] for k in batch_keys]
        # Try MyMemory protected batch first
        batch_result = mymemory_translate_protected(batch_texts, "en", mymem_code)
        if batch_result is not None:
            print(f"  batch {i//BATCH_SIZE+1}/{(total+BATCH_SIZE-1)//BATCH_SIZE} MyMemory OK")
            time.sleep(DELAY)
        else:
            # Try Google protected batch
            g_batch = google_translate_batch_protected(batch_texts, "en", google_code, translator)
            if g_batch is not None:
                batch_result = g_batch
                print(f"  batch {i//BATCH_SIZE+1} Google OK")
                time.sleep(DELAY)
            else:
                print(f"  batch {i//BATCH_SIZE+1} batch failed, fallback individual")
                batch_result = []
                for t in batch_texts:
                    # Try MyMemory single protected
                    p, m = simple_protect(t)
                    tr, _ = mymemory_translate(p, "en", mymem_code)
                    if tr is not None and tr.strip() != "":
                        # check if still same as original protected? then try google
                        restored = simple_restore(tr.strip(), m)
                        if restored.strip().lower() != t.strip().lower():
                            batch_result.append(restored)
                            time.sleep(0.6)
                            continue
                    # Fallback Google single protected
                    g = google_translate_single_protected(t, "en", google_code, translator)
                    if g is not None:
                        batch_result.append(g)
                    else:
                        batch_result.append(t)
                    time.sleep(0.6)
                print(f"  individual fallback done for batch {i//BATCH_SIZE+1}")

        batch_result = apply_glossary(batch_texts, batch_result, arb_name)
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

    for k in keys:
        if k not in out_data:
            out_data[k] = data[k]
            if f"@{k}" in data:
                out_data[f"@{k}"] = data[f"@{k}"]
    out_path = pathlib.Path(f"lib/l10n/app_{arb_name}.arb")
    out_path.write_text(json.dumps(out_data, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"WROTE {out_path} with {len([k for k in out_data if not k.startswith('@')])} keys")
    try:
        json.loads(out_path.read_text(encoding="utf-8"))
        print("JSON valid")
    except Exception as e:
        print(f"JSON invalid {e}")

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("usage: py tool_gen_single_v2.py <arb_name>")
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
