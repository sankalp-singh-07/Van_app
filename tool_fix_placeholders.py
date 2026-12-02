import json, pathlib, re

src_path = pathlib.Path("lib/l10n/app_en.arb")
src = json.loads(src_path.read_text(encoding="utf-8-sig"))

# For each locale arb, check each key's translation for placeholder mismatches
# The template defines the expected placeholders per key (from @key placeholders)
# We can extract expected placeholders from src's @key metadata or from the string itself
# Simpler: For each key, find all placeholders in src value: \{(\w+)\} and \{\{(\w+)
# Then ensure translation has same placeholder names, not translated versions

def placeholders(text):
    # Find all {name} and {{name}} and {name,
    ph = set()
    for m in re.finditer(r"\{\{([a-zA-Z_][a-zA-Z0-9_]*)", text):
        ph.add(m.group(1))
    for m in re.finditer(r"\{([a-zA-Z_][a-zA-Z0-9_]*)\}", text):
        ph.add(m.group(1))
    for m in re.finditer(r"\{([a-zA-Z_][a-zA-Z0-9_]*)\s*,", text):
        ph.add(m.group(1))
    return ph

# Known translations of placeholder names that got mistranslated
# count -> contagem (pt), anzahl (de), etc.; resource -> recurso, ressource, etc.
# We can map them back
# For each locale, we know what the mistranslated placeholder might be
# Instead, we can just check the generated dart error: logCount had contagem, calibrationFills had similar
# Let's just fix any placeholder that is not in src's placeholders for that key by reverting to src's placeholder

# For logCount, src placeholders are {'count'}
# For calibrationFills, src placeholders are {'count','resource'}
# Let's fix those two specifically by replacing any unexpected placeholder with expected

fixes = [
    ("lib/l10n/app_de.arb", "logCount", "count", "Anzahl"),  # de: Anzahl is German for count
    ("lib/l10n/app_es.arb", "logCount", "count", "recuento"), # guess
    ("lib/l10n/app_fr.arb", "logCount", "count", "comte"), # guess
]

# Better: generic fix: For each arb, for each key, if translation has placeholder names that are not in src, replace them
import json

for arb_path in pathlib.Path("lib/l10n").glob("app_*.arb"):
    if arb_path.name == "app_en.arb":
        continue
    data = json.loads(arb_path.read_text(encoding="utf-8-sig"))
    changed = False
    for key in list(data.keys()):
        if key.startswith("@") or key.startswith("@@"):
            continue
        src_text = src.get(key, "")
        if not src_text:
            continue
        src_ph = placeholders(src_text)
        trans_text = data[key]
        trans_ph = placeholders(trans_text)
        # Find unexpected placeholders in translation not in src
        unexpected = trans_ph - src_ph
        if unexpected:
            # For each unexpected, try to map it back to a src placeholder that is missing
            # Heuristic: if src has 'count' and trans has 'contagem', replace contagem with count
            # We can map by language: for pt, contagem -> count, recurso -> resource, etc.
            # Use a dictionary of common mistranslations
            # For now, just replace any unexpected placeholder that is a translation of a src placeholder
            # We can use a mapping of translated placeholder names to original
            # Build a map of lowercased src placeholders to original
            # For each unexpected, see if its lowercased translation corresponds to a src placeholder's translation
            # Simpler: if src has 'count' and unexpected contains 'count' in other language, replace
            # We'll use a hardcoded map for the known bad ones
            mapping = {
                "contagem": "count", "contagens": "count", "Anzahl": "count", "anzahl": "count",
                "recuento": "count", "conteo": "count", "comte": "count", "conteggio": "count",
                "recurso": "resource", "ressource": "resource", "risorsa": "resource", "Ressource": "resource",
                "Recurso": "resource", "recurso": "resource", "Recursos": "resource",
                "Anzahl": "count", "Anzahl_": "count",
            }
            for uw in list(unexpected):
                # Try direct mapping
                lower = uw.lower()
                # Check if lower is in mapping values? Actually mapping from translated to original
                # Use the mapping dict
                found = None
                for trans_ph, orig_ph in mapping.items():
                    if trans_ph.lower() == lower:
                        found = orig_ph
                        break
                # Also try to see if src has a placeholder that is a substring of unexpected or vice versa
                if not found:
                    # If src has only one placeholder, assume unexpected should be that
                    if len(src_ph) == 1:
                        found = list(src_ph)[0]
                    elif "count" in src_ph and uw.lower() in ["contagem", "anzahl", "recuento", "comte", "contagem"]:
                        found = "count"
                    elif "resource" in src_ph and uw.lower() in ["recurso", "ressource", "risorsa", "recurso"]:
                        found = "resource"
                if found:
                    # Replace all occurrences of {uw and {{uw with {found and {{found
                    # Need to handle {uw, {{uw, {uw}
                    old = data[key]
                    # Replace {uw, {{uw, {uw}
                    # Use regex
                    new = re.sub(r"\{\{" + re.escape(uw) + r"\b", "{{" + found, old)
                    new = re.sub(r"\{" + re.escape(uw) + r"\b", "{" + found, new)
                    # Also handle {uw, -> {found,
                    new = re.sub(r"\{" + re.escape(uw) + r"\s*,", "{" + found + ",", new)
                    if new != old:
                        print(f"Fixing {arb_path.name} {key}: {uw} -> {found}")
                        print(f"  before: {old[:100]!r}")
                        print(f"  after: {new[:100]!r}")
                        data[key] = new
                        changed = True
    if changed:
        arb_path.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
        print(f"Wrote {arb_path}")

print("Done")
