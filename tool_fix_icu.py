import json, pathlib, re

# Fix the 3 remaining ICU errors
fixes = {
    "lib/l10n/app_ja.arb": {
        "regionCount": "{count, plural, =1{1\u5730\u57df} other{{count} \u5730\u57df}}",
        "stopCount": "{count, plural, =1{1 \u505c\u7559\u6240} other{{count} \u505c\u7559\u6240}}",
    },
    "lib/l10n/app_zh.arb": {
        "systemsBottleCount": "{count, plural, =1{1 \u74f6} other{{count} \u74f6}}",
    }
}

for path, kv in fixes.items():
    p = pathlib.Path(path)
    data = json.loads(p.read_text(encoding="utf-8"))
    for k, v in kv.items():
        print(f"Fixing {path} {k}")
        data[k] = v
    p.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"Wrote {path}")

# Also need to fix the same for app_ja stopCount that had missing space: ensure correct
# Verify
import subprocess, sys
print("Done")
