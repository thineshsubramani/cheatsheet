# Offline reference catalog

[Install sheet](https://github.com/thineshsubramani/sheet-cli) and run `sheet sync`. This repository owns all snippets and aliases. Selected references from [cheat-sh](https://github.com/thineshsubramani/cheat-sh) are now maintained here. No shell file is sourced.

Use `sheet help`, `sheet rust help`, `sheet go for`, `sheet tf loop`, `sheet ansible loop`, or `sheet linux triage`. The coding vocabulary is **var string char arr slc map for while loop cond struct func** where applicable. Use the nearest idiom where a language lacks the exact type. Terraform has no imperative while loop. Ansible uses until for retries. Node.js syntax lives under js.

## Editing

Register a topic in main.yaml and use a list of cards under topics/. Names and aliases are case insensitive. Keep shortcuts unique within a topic. Groups refer to ordinary cards in display order.

```yaml
- name: for
  alias: [range]
  syntax: |
    for i := range xs { fmt.Println(i) }
  description: Iterate over indices
- name: loop
  alias: [loops]
  include: [for]
```

Run `python3 validate.py` with PyYAML installed and `sheet -backend . sync` to preview locally. Use `sheet sync` to switch back to GitHub. Snippets are reference fragments, sometimes with assumed variables or imports. Review commands before running them. The historical auto-rag export is separate from the live catalog.
