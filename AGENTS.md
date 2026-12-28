# Catalog contributor rules

## Ownership

Edit main.yaml and the YAML in topics/. The CLI consumes YAML directly. The independent Neovim plugin uses generated JSON only. Never execute snippet text or require the Go binary, its cache, an external fuzzy finder or a network service inside the editor.

## Adding a topic

1. Register a lowercase name, repository-relative database path and unique aliases in main.yaml. Use a short, filesystem-safe topic name. Keep existing aliases stable. Reserve help, list, sync, find and search.
2. Use one YAML list per topic. Each card has a lowercase name and optional alias list, plus either a nonempty syntax block or an ordered include list. Groups reference leaf cards only. Avoid control characters. Use descriptions for assumptions, versions and performance costs.
3. For programming, scripting or infrastructure languages, add the name to coding in validate.py. Keep the first 17 names in this exact order.

       var string char arr slc map for while loop cond struct func error iter sort concurrency cleanup

4. Keep core, loop, advanced (adv), and the six levels. L1 covers fundamentals, L2 collections, L3 practical I/O, L4 advanced patterns, L5 production and testing, L6 systems or provider integration. Use stack, queue, collections (ds) and binary-search (bs) for programming and shell topics. State native limitations clearly. Do not invent unsupported syntax.
5. Name focused cards noun-verb with a two-word alias such as map-get and "map get". Match the required operations in validate.py. Prefer concrete idiomatic snippets under 12 lines. Treat comma as a separator. Avoid claiming constant runtime for variable-size inputs. Mark external dependencies, destructive operations and assumptions. Keep examples free of real credentials.
6. For a nonlanguage topic such as Linux, skip language-specific requirements. Use short task or command names. Prefer read-only diagnostics, interpretation and clear prerequisites. Use distinct provider names for AWS and GCP examples.

## Verification

Use Python 3 with PyYAML. Run python3 export.py, python3 export.py --check and nvim --headless -u NONE -i NONE -n -l tests/nvim.lua from the repository root. Commit generated lua/sheet/data files with the YAML. Remove stale generated files when retiring a topic. Check syntax with the appropriate tools where possible. Never execute arbitrary catalog commands as tests. Preserve the configurable page size (three by default), explicit topic selection and toggle behavior. Test new nested operations and old aliases.

## Guides and operations

Keep incident workflows under sre only. Use an ordered group of three leaf cards named issue-1 through issue-3 with aliases like "issue 2". Give each step a tool, purpose, diagnostic command or query, signal and next action. Keep checks observational. Do not change a normal lookup into a workflow. Use debug for service checks, filter and agg for queries where supported, and stable short aliases. Test the group and isolated steps in both clients.

## Comparison and query vocabulary

Reserve compare and cmp. Coding topics must support interface (iface), method and enum after preserving the ordered core. Use native equivalents and explicitly state limitations. Use equivalent examples across languages. Comparison reads the same cards by shared keys, including two-word aliases. Never store duplicate comparison snippets.

Query topics use six ordered three-card lessons. Keep PostgreSQL and MongoDB keys paired, including aliases. Use the same requests example. Prefix writes with an explicit warning and keep lesson groups read-only. For PromQL and LogQL distinguish counters, gauges, lines and extracted samples. State units and assumptions.

Design cards include a decision, concrete example and failure mode. Pattern cards also show code. For tool topics with a parent, provide a landing card in that parent and test both direct and qualified lookups. Regenerate parents.json with export.py.

## Systems vocabulary

Go, Rust and C share the ordered groups in `families` in validate.py. Keep the same first page and two-word operation names. Preserve short keys such as `arr 2d`, `slc 2d`, `tcp frame` and `ws read`. Give a new systems language the same names wherever the operation applies. Put language-specific extras after the common operations. Check a single operation, its group and a cross-language comparison.

Label standard library, OS, host ABI, third-party crate or library, and device code in the visible syntax when the distinction matters. Include cleanup and size limits for I/O. Keep CUDA C++ kernels separate from Go or Rust host bindings and identify WGSL explicitly. Mark kernel-only examples with the relevant platform or version. Never load modules or run catalog commands as part of validation.
