# Offline reference catalog

[Install sheet](https://github.com/thineshsubramani/sheet-cli) and run `sheet sync`. This repository owns all snippets and aliases. Selected references from [cheat-sh](https://github.com/thineshsubramani/cheat-sh) are now maintained here. No shell file is sourced.

Use `sheet help`, `sheet rust help`, `sheet go for`, `sheet tf loop`, `sheet ansible loop`, or `sheet linux triage`. The coding vocabulary is **var string char arr slc map for while loop cond struct func** where applicable. Use the nearest idiom where a language lacks the exact type. Terraform has no imperative while loop. Ansible uses until for retries. Node.js shares the JavaScript core and adds runtime-specific examples.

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

## Shared coding shortcuts

Go, Rust, C, C++, Python, JavaScript, Node.js, Bash, Terraform and Ansible all start with the same 17 keys in help and tab completion. Run `sheet sync` after changing the data.

| Lookup | Contents |
| --- | --- |
| sheet bash core | var, string, char, arr, slc, map, for, while, cond, struct, func |
| sheet bash loop | All loop forms for that topic |
| sheet bash adv | error, iter, sort, concurrency, cleanup, then topic-specific patterns |
| sheet go ds | arr, slc, map, stack, queue |
| sheet rust bs | Lower bound on a sorted array with duplicates |
| sheet node pipeline | File compression with backpressure |

The eight programming and shell topics expose ds and bs. Terraform and Ansible use declarative equivalents for shared keys. For example, while explains bounded iteration in Terraform and until retries in Ansible. Bash snippets target modern Bash on Linux, not POSIX sh. Code blocks are independent fragments. Check individual commands before use.

Python iterator and iterate now select iter. Use itertools for the library. Python parallel selects concurrency and multiprocessing still selects process examples. Bash iter now handles NUL-delimited filenames. Ansible dict selects map. Existing names like Go slice and Python dataclasses remain aliases.

## Standalone Neovim plugin (0.9+)

The repository root is a plugin. No CLI installation, YAML parser or network access is required after installation. For lazy.nvim or NvChad add this entry to your plugin list.

```lua
{
  "thineshsubramani/cheatsheet",
  cmd = "Sheet",
  keys = {
    { "<leader>sc", "<cmd>Sheet<cr>", desc = "Toggle syntax lookup" },
  },
}
```

For native packages clone into ~/.local/share/nvim/site/pack/local/start/cheatsheet and map the key with vim.keymap.set("n", "<leader>sc", "<cmd>Sheet<cr>"). Update with your plugin manager or git pull.

Open :Sheet or :Sheet go for cond struct. Type the language explicitly in the prompt. A topic alone lists keys. Exact keys win, then prefixes. Commas split requests. A maximum of three distinct cards appears in query order. Groups show their first three members. Ctrl-D/B scrolls the results. Ctrl-U clears the query. Esc, Enter or Ctrl-G closes and returns to your edit. Reopening restores the last query in this session. Snippets are read-only references.

Try go map get, rust string split, bash fd-open, go test bench or tf l6. Use map ops, string ops, arr ops or file ops for a family. See [AGENTS.md](AGENTS.md) for level definitions and authoring rules.
