"""Compile inert, topic-local JSON for Neovim from the CLI's YAML source."""
import json
from pathlib import Path
import sys
from validate import languages, load

root = Path("lua/sheet/data")
root.mkdir(parents=True, exist_ok=True)


def emit(name, data):
    path = root / (name + ".json")
    text = json.dumps(data, ensure_ascii=False, separators=(",", ":")) + "\n"
    if "--check" in sys.argv:
        if not path.exists() or path.read_text() != text:
            raise SystemExit(f"Stale {path}. Run python3 export.py")
    else:
        path.write_text(text, encoding="utf-8")


manifest = {}
for lang in languages:
    name = lang["name"]
    for alias in [name] + lang.get("alias", []):
        manifest[alias.lower()] = name
    emit(name, [{k: v for k, v in card.items() if k in ("name", "alias", "syntax", "include")}
                for card in load(lang["database"])])
emit("index", manifest)
emit("parents", {lang["name"]: lang["parent"] for lang in languages if "parent" in lang})
