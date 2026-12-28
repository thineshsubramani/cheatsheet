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

# Every coding topic must expose the same ordered primary keys in help.
coding = "golang rust c cpp python javascript nodejs bash terraform ansible jinja2".split()
core = "var string char arr slc map for while loop cond struct func".split()
advanced = "error iter sort concurrency cleanup".split()
topics = {row["name"]: row["database"] for row in languages}
for name in coding:
    cards = load(topics[name])
    keys = index(cards)
    assert [x["name"] for x in cards[:17]] == core + advanced, name
    assert keys["core"]["include"] == [k for k in core if k != "loop"], name
    assert keys["adv"]["include"][:5] == advanced, name
    assert {"for", "while"} <= set(keys["loop"]["include"]), name
    for short, target in zip("str array slice dict if fn loops err parallel iterator adv".split(),
                             "string arr slc map cond func loop error concurrency iter advanced".split()):
        assert keys[short] is keys[target], (name, short)
    if name not in ("terraform", "ansible"):
        assert keys["ds"]["include"] == ["arr", "slc", "map", "stack", "queue"], name
        assert keys["bs"]["name"] == "binary-search", name
    if name == "javascript":
        js = keys
    if name == "nodejs":
        for key in core + advanced + ["stack", "queue", "bs"]:
            assert keys[key] == js[key], ("Node.js syntax drift", key)
    for key in ("map get", "map set", "map exists", "map delete", "string split",
                "string join", "string replace", "arr sort", "arr reverse",
                "slc append", "file read", "file write", "cond switch", "func return"):
        assert keys[key] is keys[key.replace(" ", "-")], (name, key)
    for level in range(1, 7):
        assert keys[f"l{level}"]["include"], name

linux = index(load(topics["linux"]))
for group in "net sys proc cpu mem io disk logs svc builtin triage".split():
    for cmd in linux[group]["include"]:
        assert linux[group + " " + cmd] is linux[cmd], (group, cmd)
        assert linux[cmd]["syntax"].startswith("# "), cmd

for name in coding:
    keys = index(load(topics[name]))
    assert keys["iface"] is keys["interface"], name
    assert all(k in keys for k in ("method", "enum")), name

queries = {name: index(load(topics[name])) for name in ("promql","logql","postgres","mongodb")}
for name, keys in queries.items():
    for k in "start select filter exclude regex group top count avg min max sum p50 p90 p95 p99 ratio window offset trend debug".split():
        assert keys[k].get("syntax"), (name, k)
    for n in range(1,7):
        assert len(keys[f"l{n}"]["include"]) == 3
assert queries["postgres"].keys() == queries["mongodb"].keys()

for lang in languages:
    if "parent" in lang:
        assert lang["name"] in index(load(topics[lang["parent"]])), lang
for name in ("design", "pattern", "alloy", "jinja2"):
    cards = index(load(topics[name]))
    for level in range(1, 7):
        assert len(cards["l" + str(level)]["include"]) == 3
    if name in ("design", "pattern"):
        for card in load(topics[name]):
            if "syntax" in card:
                assert all(label in card["syntax"] for label in ("Example\n", "Watch for\n"))

# Protect the two-word spelling, group order and compare keys across systems languages.
families = {
    "2d": "fixed dynamic flat iter neighbors transpose",
    "net": "dns addr cidr tls",
    "socket": "tcp udp unix pair",
    "tcp": "connect listen timeout read write frame nodelay close keepalive",
    "udp": "send recv timeout",
    "http": "get post timeout server handler body",
    "ws": "connect send read close",
    "binary": "encode decode bits",
    "mem": "alloc layout atomic mmap",
    "kernel": "syscall epoll mmap ebpf proc fd",
    "gpu": "build kernel alloc launch read",
    "builtin": "types make seq math flow debug",
}
for lang in ("golang", "rust", "c"):
    keys = index(load(topics[lang]))
    for family, verbs in families.items():
        members = keys[family]["include"]
        expected = [keys[family + " " + verb]["name"] for verb in verbs.split()]
        assert members[:len(expected)] == expected, (lang, family)
        assert len(set(members)) == len(members), (lang, family, "duplicate card")
    for alias, target in {"matrix": "2d", "arr 2d": "2d-fixed", "slc 2d": "2d-dynamic",
                          "network": "net", "websocket": "ws", "cuda": "gpu"}.items():
        assert keys[alias] is keys[target], (lang, alias)
    for group in ("gpu", "ws"):
        for verb in families[group].split():
            alias = "cuda" if group == "gpu" else "websocket"
            assert keys[f"{alias} {verb}"] is keys[f"{group} {verb}"], (lang, verb)
