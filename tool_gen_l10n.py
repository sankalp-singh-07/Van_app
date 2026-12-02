#!/usr/bin/env python3
# -*- coding: utf-8 -*-
import json, pathlib, urllib.parse, urllib.request, time, re, sys

SRC = pathlib.Path("lib/l10n/app_en.arb")
# Locales requested
LOCALES = {
    "fr": "fr",        # French
    "it": "it",        # Italian
    "ko": "ko",        # Korean
    "ja": "ja",        # Japanese
    "zh": "zh-CN",     # Chinese Simplified -> MyMemory uses zh-CN, ARB locale is zh
    "pt_BR": "pt-BR",  # Portuguese Brazil
    "es": "es",        # Spanish (Spain)
    "de": "de",        # German
}
# ARB locale values (what goes into @@locale)
ARB_LOCALE = {
    "fr": "fr",
    "it": "it",
    "ko": "ko",
    "ja": "ja",
    "zh": "zh",
    "pt_BR": "pt_BR",
    "es": "es",
    "de": "de",
}

BATCH_SIZE = 8
DELAY = 0.9  # seconds between requests (increased to be gentle on MyMemory)
DELIM = "__SPLIT__"
TEST_LIMIT = None  # None for full run, 40 for quick test

# ICU keywords that must stay English
ICU_FIXES = {
    # For each locale, what MyMemory/google might produce for "other" and other plural keywords
    # We replace any of these back to "other"
    "other_variants": ["otras", "otros", "autres", "autre", "andere", "sonstige", "altro", "altre", "outro", "outros", "outra", "outras", "altra", "altro", "기타", "その他", "其他", "其它", "其他", "기타", "その他"],
    # also plural categories
    "plural_keywords": ["=1", "=0", "zero", "one", "two", "few", "many", "other"],
}

# Brand names and acronyms that must stay as is
PROTECTED = ["Vantera", "GVWR", "Vantera", "Siri", "iOS", "Android"]
# Manual glossary for short strings where MyMemory often leaves English unchanged
# Maps English -> {locale: translation}
GLOSSARY = {
    "paused": {"fr": "en pause", "de": "pausiert", "es": "en pausa", "it": "in pausa", "pt_BR": "pausado", "ko": "일시 정지됨", "ja": "一時停止中", "zh": "已暂停"},
    "Retry": {"fr": "Réessayer", "de": "Erneut versuchen", "es": "Reintentar", "it": "Riprova", "pt_BR": "Tentar novamente", "ko": "다시 시도", "ja": "再試行", "zh": "重试"},
    "Online": {"fr": "En ligne", "de": "Online", "es": "En línea", "it": "Online", "pt_BR": "On-line", "ko": "온라인", "ja": "オンライン", "zh": "在线"},
    "Offline. {detail}": {"fr": "Hors ligne. {detail}", "de": "Offline. {detail}", "es": "Sin conexión. {detail}", "it": "Offline. {detail}", "pt_BR": "Off-line. {detail}", "ko": "오프라인. {detail}", "ja": "オフライン。{detail}", "zh": "离线。{detail}"},
    "ALL SYNCED": {"fr": "TOUT SYNCHRONISÉ", "de": "ALLES SYNCHRONISIERT", "es": "TODO SINCRONIZADO", "it": "TUTTO SINCRONIZZATO", "pt_BR": "TUDO SINCRONIZADO", "ko": "모두 동기화됨", "ja": "すべて同期済み", "zh": "全部已同步"},
    "Vantera": {"fr": "Vantera", "de": "Vantera", "es": "Vantera", "it": "Vantera", "pt_BR": "Vantera", "ko": "Vantera", "ja": "Vantera", "zh": "Vantera"},
    "OFF-GRID FOR": {"fr": "HORS RÉSEAU POUR", "de": "NETZUNABHÄNGIG FÜR", "es": "FUERA DE LA RED PARA", "it": "FUORI RETE PER", "pt_BR": "FORA DA REDE POR", "ko": "오프그리드 지속", "ja": "オフグリッド", "zh": "离网时长"},
    "just now": {"fr": "à l’instant", "de": "gerade eben", "es": "ahora mismo", "it": "proprio ora", "pt_BR": "agora mesmo", "ko": "방금", "ja": "たった今", "zh": "刚刚"},
    "Just now": {"fr": "À l’instant", "de": "Gerade eben", "es": "Ahora mismo", "it": "Proprio ora", "pt_BR": "Agora mesmo", "ko": "방금", "ja": "たった今", "zh": "刚刚"},
}

def mymemory_translate(text, src="en", tgt="fr", retries=3):
    url = "https://api.mymemory.translated.net/get"
    data = urllib.parse.urlencode({"q": text, "langpair": f"{src}|{tgt}"}).encode()
    req = urllib.request.Request(url, data=data, headers={"User-Agent": "vantera-l10n/1.0"})
    for attempt in range(retries):
        try:
            with urllib.request.urlopen(req, timeout=20) as r:
                resp = json.loads(r.read().decode("utf-8"))
                if resp.get("quotaFinished"):
                    print(f"  QUOTA FINISHED for {tgt}, waiting 5s")
                    time.sleep(5)
                    continue
                translated = resp["responseData"]["translatedText"]
                import html
                translated = html.unescape(translated)
                # MyMemory sometimes returns translation with broken unicode like "R�essayer" due to double-encoding.
                # Ensure utf-8 handling: if contains replacement char, try to re-encode?
                return translated, resp
        except Exception as e:
            print(f"  retry {attempt+1}/{retries} failed for {tgt}: {e}")
            time.sleep(1.5 * (attempt+1))
    return None, None

def google_translate(text, src="en", tgt="fr"):
    try:
        url = f"https://translate.googleapis.com/translate_a/single?client=gtx&sl={src}&tl={tgt}&dt=t&q={urllib.parse.quote(text)}"
        with urllib.request.urlopen(url, timeout=15) as r:
            data = json.loads(r.read().decode("utf-8"))
            out = "".join([seg[0] for seg in data[0]])
            return out
    except Exception as e:
        print(f" google fail {tgt}: {e}")
        return None

def fix_icu(translation, locale):
    # Fix plural "other" mistranslations: replace known variants of "other" that appear as plural category
    # Pattern: {count, plural, =1{...} other{...}} -> ensure " other{" stays " other{"
    # We look for plural structures and restore "other"
    # For batch, there may be multiple plurals
    # Replace common mistranslations of "other" when it appears as category before {
    # e.g., "otras{{count}..." -> "other{{count}..."
    # Use regex to find plural categories
    # This is a bit heuristic: replace any of the variants that appear immediately before "{"
    # e.g., r"\b(autres|otras|andere|altro|outros)\s*\{\{"
    # But to be safe, we replace all known variants with "other" when they appear in plural context
    # We do simple: replace "otras{{" with "other{{", etc.
    variants = ["otras", "otros", "autres", "autre", "andere", "sonstige", "sonstiges", "altre", "altro", "outros", "outro", "outra", "outras", "altro", "andere", "autres"]
    for v in variants:
        # plural category is like " otras{" or " otras{{"
        # we want other{
        translation = re.sub(rf"\b{re.escape(v)}\s*\{{", "other{", translation, flags=re.IGNORECASE)
        translation = re.sub(rf"\b{re.escape(v)}\s*\{{{{", "other{{", translation, flags=re.IGNORECASE)
    # Also fix "other" that got translated with capital first letter? ensure lowercase "other"
    # Sometimes google produces "Autres{{" with capital, we already handled case-insensitive, now ensure "other"
    # Also fix "= 1" spacing: ensure no extra spaces before { for plural? Keep as is, gen-l10n tolerates spaces
    # Fix placeholder spacing: { count } -> {count}
    # Not needed
    # Fix brand protection: ensure Vantera stays
    for p in PROTECTED:
        # if translation lowercased it, restore? MyMemory keeps it, but google may lowercase?
        # We can't reliably detect, so keep as is
        pass
    # Fix double spaces?
    return translation

def translate_batch(texts, src, tgt_mymemory):
    joint = DELIM.join(texts)
    mymem, resp = mymemory_translate(joint, src, tgt_mymemory)
    if mymem is not None:
        # Normalize delimiter: MyMemory sometimes inserts spaces inside __SPLIT__ -> fix
        # e.g., "__SPLIT __" or "__ SPLIT__" -> restore
        import re as _re
        mymem_norm = _re.sub(r"__\s*SPLIT\s*__", DELIM, mymem)
        # also handle variant with spaces around
        if DELIM not in mymem_norm:
            print(f"    delimiter lost for {tgt_mymemory}, falling back to individual")
            return None
        parts = mymem_norm.split(DELIM)
        if len(parts) != len(texts):
            # ascii-safe snippet without unicode
            snippet = mymem_norm[:400].encode('ascii', 'replace').decode('ascii')
            print(f"    batch split mismatch {len(parts)} vs {len(texts)} for {tgt_mymemory}")
            print(f"    raw snippet: {snippet[:200]}")
            return None
        fixed = [fix_icu(p.strip(), tgt_mymemory) for p in parts]
        for idx, (orig, trans) in enumerate(zip(texts, fixed)):
            if orig.startswith(" ") and not trans.startswith(" "):
                fixed[idx] = " " + trans
            if orig.endswith(" ") and not trans.endswith(" "):
                fixed[idx] = trans + " "
        # post-check: if any translation equals English and glossary has entry, override; also try google fallback later via caller
        return fixed
    return None

def translate_individual(texts, src, tgt_mymemory, tgt_google):
    # map for arb name detection: need to derive arb_name from mymemory code? caller handles glossary via arb_name
    # For now, we need to know arb_name to apply glossary; we will handle glossary in caller, but also try here with generic
    out = []
    for t in texts:
        mymem, _ = mymemory_translate(t, src, tgt_mymemory)
        chosen = None
        if mymem is not None and mymem.strip() != "":
            # if mymemory returned same as English and not protected, treat as untranslated and try google
            if mymem.strip().lower() == t.strip().lower() and t.strip().lower() not in [p.lower() for p in PROTECTED]:
                # try google
                g = google_translate(t, src, tgt_google)
                if g is not None and g.strip().lower() != t.strip().lower():
                    chosen = fix_icu(g.strip(), tgt_google)
                else:
                    chosen = fix_icu(mymem.strip(), tgt_mymemory)
            else:
                chosen = fix_icu(mymem.strip(), tgt_mymemory)
        else:
            g = google_translate(t, src, tgt_google)
            if g is not None:
                chosen = fix_icu(g.strip(), tgt_google)
            else:
                chosen = t
        # glossary override if still English and glossary has entry
        # We don't have arb_name here, so caller will handle; but we can handle generic fallback
        out.append(chosen)
        time.sleep(0.5)
    return out

def apply_glossary(texts, translations, arb_name):
    # If translation still equals English and glossary has manual entry, use glossary
    fixed = []
    for orig, trans in zip(texts, translations):
        # check if glossary has exact orig
        if orig in GLOSSARY and arb_name in GLOSSARY[orig]:
            # if trans is still English (or empty), use glossary; also if trans is poor, but we only override when trans==orig
            if trans.strip().lower() == orig.strip().lower():
                fixed.append(GLOSSARY[orig][arb_name])
                continue
        # also check case-insensitive keys? keep simple
        fixed.append(trans)
    return fixed

def main():
    data = json.loads(SRC.read_text(encoding="utf-8"))
    keys = [k for k in data.keys() if not k.startswith("@")]
    if TEST_LIMIT is not None:
        keys = keys[:TEST_LIMIT]
        print(f"TEST MODE: limiting to {TEST_LIMIT} keys")
    print(f"Source keys: {len(keys)}")
    # Also collect metadata
    # For each locale
    for arb_name, mymem_code in LOCALES.items():
        arb_locale = ARB_LOCALE[arb_name]
        tgt_google = mymem_code.split("-")[0]  # for google, use base code like zh-CN -> zh, pt-BR -> pt
        if mymem_code == "zh-CN":
            tgt_google = "zh-CN"
        elif mymem_code == "pt-BR":
            tgt_google = "pt"
        out_path = pathlib.Path(f"lib/l10n/app_{arb_name}.arb")
        print(f"\n=== Generating {out_path} (mymemory:{mymem_code} google:{tgt_google}) ===")
        out_data = {}
        out_data["@@locale"] = arb_locale
        # copy metadata for locale? not needed
        # Process in batches
        total = len(keys)
        done = 0
        fails = 0
        for i in range(0, total, BATCH_SIZE):
            batch_keys = keys[i:i+BATCH_SIZE]
            batch_texts = [data[k] for k in batch_keys]
            # Try batch
            batch_result = translate_batch(batch_texts, "en", mymem_code)
            if batch_result is None:
                # fallback to individual
                print(f"  batch {i//BATCH_SIZE+1}/{(total+BATCH_SIZE-1)//BATCH_SIZE} fallback individual for {arb_name}")
                batch_result = translate_individual(batch_texts, "en", mymem_code, tgt_google)
            else:
                # batch succeeded, delay
                time.sleep(DELAY)
                print(f"  batch {i//BATCH_SIZE+1}/{(total+BATCH_SIZE-1)//BATCH_SIZE} OK ({len(batch_keys)} keys)")
            # apply glossary overrides
            batch_result = apply_glossary(batch_texts, batch_result, arb_name)

            # assign
            for k, v in zip(batch_keys, batch_result):
                out_data[k] = v
                # copy metadata
                meta_key = f"@{k}"
                if meta_key in data:
                    out_data[meta_key] = data[meta_key]
            done += len(batch_keys)
            # progress
            if done % 40 == 0:
                print(f"  progress {done}/{total}")
            # Save intermediate every 100 keys to avoid losing work
            if done % 100 == 0:
                # write temp
                tmp = pathlib.Path(f"lib/l10n/.tmp_app_{arb_name}.arb")
                tmp.write_text(json.dumps(out_data, ensure_ascii=False, indent=2), encoding="utf-8")
        # Ensure all keys have entry, fill missing with English if any (should not happen)
        for k in keys:
            if k not in out_data:
                out_data[k] = data[k]
                if f"@{k}" in data:
                    out_data[f"@{k}"] = data[f"@{k}"]
                fails += 1
        # Write final
        out_path.write_text(json.dumps(out_data, ensure_ascii=False, indent=2), encoding="utf-8")
        print(f"  WROTE {out_path} with {len([k for k in out_data if not k.startswith('@')])} keys, fails/incomplete: {fails}")
        # Validate JSON
        try:
            json.loads(out_path.read_text(encoding="utf-8"))
            print(f"  JSON valid")
        except Exception as e:
            print(f"  JSON invalid: {e}")
        # small pause between locales
        time.sleep(1)

if __name__ == "__main__":
    main()
