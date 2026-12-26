"""Validate the public catalog without running any snippets."""
from pathlib import Path
import yaml


def load(path):
    return yaml.safe_load(Path(path).read_text(encoding="utf-8"))


def index(rows):
    keys = {}
    for row in rows:
        for key in [row["name"], *row.get("alias", [])]:
            key = key.lower()
            assert key and keys.setdefault(key, row) is row, f"duplicate {key}"
    return keys


languages = load("main.yaml")["languages"]
index(languages)
for language in languages:
    cards = load(language["database"])
    by_key = index(cards)
    for card in cards:
        group = card.get("include", [])
        assert bool(group) != bool(card.get("syntax", "").strip()), card
        for target in group:
            assert by_key[target].get("syntax"), (language["name"], target)
    if "for" in by_key:
        for key in "var string arr slc for loop cond struct func".split():
            assert key in by_key, (language["name"], key)
        assert "for" in by_key["loop"]["include"]
    print(language["name"], len(cards))
