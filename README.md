# Offline reference catalog

[Install sheet](https://github.com/thineshsubramani/sheet-cli) and run `sheet sync`. This repository owns all snippets and aliases. Selected references from [cheat-sh](https://github.com/thineshsubramani/cheat-sh) are now maintained here. No shell file is sourced.

Use `sheet help`, `sheet rust help`, `sheet go for`, `sheet tf loop`, `sheet ansible loop`, or `sheet linux triage`. The coding vocabulary is **var string char arr slc map for while loop cond struct func** where applicable. Use the nearest idiom where a language lacks the exact type. Terraform has no imperative while loop. Ansible uses until for retries. Node.js shares the JavaScript core and adds runtime-specific examples.

## Go, Rust and C

Use the same requests in every client. Drop the leading `sheet` in Neovim or the desktop overlay. The first three cards are the default preview. Add an operation for a single result.

| After `go`, `rust` or `c` | Operations |
| --- | --- |
| `2d` or `matrix` | fixed, dynamic, flat, iter, neighbors, transpose |
| `net` · `socket` | dns, addr, cidr, tls · tcp, udp, unix, pair |
| `tcp` · `udp` | connect, listen, timeout, read, write, frame, nodelay, close, keepalive · send, recv, timeout |
| `http` · `ws` | get, post, timeout, server, handler, body · connect, send, read, close |
| `binary` · `mem` | encode, decode, bits · alloc, layout, atomic, mmap |
| `kernel` | syscall, epoll, mmap, ebpf, proc, fd. C and Rust also have module |
| `gpu` or `cuda` | build, kernel, alloc, launch, read |
| `builtin` | types, make, seq, math, flow, debug |

Try `sheet go slc 2d`, `sheet rust tcp frame`, `sheet cmp go rust http get` or `sheet cmp c rust kernel epoll`. Go and Rust also have `async` and `ws server`. See `rust wgpu` for WGSL compute.

Cards are fragments. Assume a surrounding function, imports and the named variables. Go networking uses the standard library plus coder/websocket for WS. Rust uses std sockets, reqwest, axum and tungstenite. C uses POSIX/Linux sockets, libcurl and libevent. The CUDA example doubles four floats. Use `c gpu kernel` for the CUDA C++ source called from C or Go via cgo. Rust uses cudarc and NVRTC. These dependencies are only needed to build the examples. The reference stays offline.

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

The repository root is the plugin. It uses bundled JSON, with no CLI, service or network dependency. Replace the existing Sheet entry in the lazy.nvim or NvChad plugin list, then run `:Lazy update cheatsheet` and restart Neovim.

```lua
{
  "thineshsubramani/cheatsheet",
  main = "sheet",
  cmd = {
    "Sheet", "SheetFloat", "SheetRight", "SheetLeft", "SheetFocus",
    "SheetToggleFloat", "SheetToggleSidebar", "SheetColor", "SheetLimit", "SheetSuggestions", "SheetTheme",
  },
  keys = {
    { "<M-f>", "<cmd>SheetToggleSidebar<cr>", mode = { "n", "i" }, desc = "Sheet sidebar" },
    { "<M-m>", "<cmd>SheetToggleFloat<cr>", mode = { "n", "i" }, desc = "Sheet float" },
  },
  opts = { theme = "sage", layout = "sidebar", side = "right", width = 48, blend = 16, max_cards = 3, suggestions = "fill", color = true },
},
```

For native packages, clone into ~/.local/share/nvim/site/pack/local/start/cheatsheet. Alt-F and Alt-M are installed in normal and insert mode if free. If the terminal intercepts Alt-F, reassign its menu shortcut or choose another mapping in the plugin entry.

| Control | Action |
| --- | --- |
| Alt-F | Toggle the sidebar or dock the current float |
| Alt-M | Toggle the float or undock the current sidebar |
| Alt-Z in search | Focus one card at a time, then show all cards again |
| Alt-Q in search | Hide or restore shortcut hints. Set `quiet = true` for startup |
| Alt-T / Alt-Y in search | Next / previous theme |
| :SheetTheme fog | Apply a theme to both layouts. Use Tab to complete names |
| Alt-C in search or :SheetColor | Toggle syntax colors for this session |
| :SheetLeft / :SheetRight / :SheetFloat | Switch layout, optionally followed by a query |
| Esc or Enter | Return to code. A dock stays open |
| :SheetFocus | Re-enter search while the sidebar stays open |
| Up/Down or Ctrl-P/N | Select a suggestion and preview it |
| Tab | Complete the selection |
| Ctrl-U | Clear query |
| Ctrl-D/B | Scroll results |

Open Sheet with an empty search or type `help` for all topics and aliases. Scroll with Ctrl+D/B. Ctrl+U clears the search. Try `:Sheet go for cond struct`, `:Sheet rust borr`, `:Sheet bash loop`, or type `go map ` and select a verb. Use `go help` to list keys. Search ranks exact keys, prefixes, substrings and ordered character matches. Results are paged, with three distinct cards per page by default. Separate requests with commas to avoid matching a two-word operation. The CLI and plugin update independently.

Set layout to "sidebar" for a dock on startup. Width is capped at 46% of the editor. Floating windows use Neovim winblend (0 opaque, 100 fully blended). A real split cannot blend with editor text. Use cards = false for a transparent split. See [AGENTS.md](AGENTS.md) for authoring rules.

Both layout shortcuts work directly from the editor and keep the query, selected suggestion, page, focused card and scroll position when switching. An explicit new query starts fresh. The preview shows the topic once, highlights matches and puts trailing comments below code. A two-card comparison like `cmp go rust struct` uses parallel columns from 80 cells when both titles fit. Narrow views stack them. Color mode uses the syntax files available on your Neovim runtime path and your active theme. Enable syntax with `:syntax enable` if your configuration disables it. Missing syntax files leave plain snippet text. Set `color = false` to start without highlighting.

### Sidebar appearance

Both layouts share a session theme. Run `:SheetTheme` to see its name. Set `theme = "fog"` in opts to keep a favorite after restart. Defaults are sage on dark backgrounds and ice on light ones. Use true color (`termguicolors`) for the full palette. Set `cards = false` to disable themes.

- Softer text on black or navy — use `onyx-blue`, `onyx-mint`, `onyx-lilac`, `onyx-sand` or replace `onyx` with `glacier`. Try `:SheetTheme glacier-blue`.
- Near-black — onyx, jade, glacier, orchid, amber, carbon
- Muted dark — sage, fog, oat, graphite
- Colorful dark — lavender, rose, lagoon, ember, ocean, midnight
- Light — linen, ice

Theme changes only update Sheet window highlights. The query, page and syntax toggle stay intact.

### Page size and Linux diagnostics

Set `max_cards = 3` in opts for the startup default. Use `:SheetLimit 5` to change it for this session, or `:SheetLimit` to check it. Ctrl+Right and Ctrl+Left in the prompt cycle through pages. A new query starts on page one. Suggestions fill up to three rows, down each column. A 35-column sidebar fits nine short suggestions. Use `:SheetSuggestions 5` to cap the count, `:SheetSuggestions fill` to use available space, or `:SheetSuggestions` to check. Set `suggestions = 5` in opts to persist a cap. Start with a topic for commands, then choose one for its operations. Try `kubectl` → `logs` → `previous` or `go` → `map` → `get`. Long columns move into view as you navigate. Tab inserts the complete key. The CLI prints complete groups.

Use `sheet linux index` in a shell or `:Sheet linux index` in Neovim. Follow with a group or command. Each diagnostic card explains the symptom, flags and what to check. Group members can be requested directly, e.g. `linux net curl` or `linux curl`.

| Group | Start with |
| --- | --- |
| triage | Load, queues, memory, I/O, sockets, logs |
| net | ip, ss, curl, dig, ping, traceroute |
| sys | uptime, vmstat, dmesg, uname, pressure, lscpu |
| proc | pgrep, ps, pidstat, top, threads, lsof |
| cpu / mem / io / disk | Per-core utilization, swap, disk latency, filesystem capacity |
| logs / svc | Journal, kernel, service status |
| builtin | Bash command resolution, read, descriptor limits, jobs, printf |

Use `linux tools` for extra packages. Examples assume Linux and Bash. Adjust PID, service, host and path. Commands are displayed only. For deeper flag details see [mpstat](https://man7.org/linux/man-pages/man1/mpstat.1.html), [iostat](https://man7.org/linux/man-pages/man1/iostat.1.html), [dmesg](https://man7.org/linux/man-pages/man1/dmesg.1.html) and [curl](https://curl.se/docs/manpage.html).

## Guided troubleshooting

Use `sheet sre latency` or type `sre latency` inside Sheet. Each guide is three ordered reference cards. Use `sre latency 2` to isolate a step. The normal page limit and Ctrl+Left/Right still work. No commands run and no external service is contacted during lookup.

- Guides — latency, telemetry, cpu, memory, network, pending, leak, rust-slow, aws-timeout, gcp-timeout. Use `sre help` for individual keys.
- Query languages — promql, logql, traceql. Try `promql rate`, `logql json`, `traceql duration`.
- Services — prometheus, loki, tempo, otel. Try `debug` for each. Also see slo and pprof.
- Systems — socket, tokio, ebpf, bpftrace, perf. See also `go worker-pool`, `rust trait-bound`, `bash json-read`.
- Projects — pattern, design, agent, bevy, wgpu, ctrader, mt5, aws, gcp.

Replace sample jobs, labels, histogram buckets, service names and environment variables with local values. Correlate queries using the same service and time window. Go profiling assumes a private localhost pprof listener. Linux tracing needs appropriate permissions and may affect performance. Cloud examples use your selected account and region. Protocol sketches are for demo market data only.

## Compare and learn

Use `sheet compare go rust struct` or `sheet cmp go rust interface`. In the Neovim prompt type only `cmp go rust interface`. Choose two distinct topics and one shared key, two-word operation or group. Each side uses the original topic cards in order. Use `sheet cmp go bash map get`, `sheet cmp promql logql p95` or `sheet cmp sql mongo group`. Go interfaces are implicit. Rust uses explicit trait implementations. Bash uses conventions in place of typed interfaces.

Use `sheet TOPIC help` for individual examples. Use `l1` through `l6` to practice three related lookups at once.

| Level | promql / logql | sql / mongo |
| --- | --- | --- |
| l1 | Select and filter | Inspect, project and filter |
| l2 | Match, exclude and group | Sort and paginate |
| l3 | Throughput, totals and ranking | Group, filter groups and rank |
| l4 | Time windows and comparisons | Join and unpack data |
| l5 | Percentiles | Time series and latency |
| l6 | Missing data and alerts | Indexes and query plans |

For telemetry, replace labels and metrics with local names. Use a counter for request rates and a classic histogram in seconds for PromQL percentiles. LogQL assumes one access log per request with numeric duration_ms. Check units before comparing. Try grouping failures by service, then compare the same window yesterday. In SQL and mongosh use a lab requests table or collection with fields shown by `start`. MongoDB percentile examples need 7+. Writes and DDL are labeled.

Reference manuals · [PromQL](https://prometheus.io/docs/prometheus/latest/querying/functions/) · [LogQL](https://grafana.com/docs/loki/latest/query/metric_queries/) · [PostgreSQL](https://www.postgresql.org/docs/current/functions-aggregate.html) · [MongoDB](https://www.mongodb.com/docs/manual/aggregation/)

## Architecture, Linux and configuration

- `sheet design cache` explains the decision, a workload and a failure mode. Try `design traffic`, `design data` or `design reliability` for related decisions.
- `sheet pattern strategy` includes a Go example, when to use it and a tradeoff. Try `pattern creational`, `pattern structural` and `pattern behavioral`. Code fragments assume the imports and dependencies named in the example.
- `sheet linux perf stat`, `sheet linux bpftrace net` and `sheet linux packages apt` keep tool names inside Linux help. Direct shortcuts still work. Update both the binary and catalog for nested CLI lookups.
- `sheet alloy logs`, `alloy metrics` and `alloy traces` each return three connected blocks for a local lab. Check paths, ports, permissions and endpoints first. Use `sheet -raw alloy logs` for plain configuration. Individual processing stages belong inside loki.process.
- `sheet j2 loop`, `j2 filters` and `j2 namespace` cover Jinja templates. `j2 inventory` uses Ansible variables. `j2 ansible` is a playbook task.

Use l1 through l6 in each new topic. In the Neovim prompt omit the sheet prefix.

[Alloy component reference](https://grafana.com/docs/alloy/latest/reference/components/) · [Jinja template reference](https://jinja.palletsprojects.com/en/stable/templates/)
