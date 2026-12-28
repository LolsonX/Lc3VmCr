language: crystal
mode: tinker

# LC-3 VM in Crystal

A learning project: an LC-3 virtual machine (`src/lc3_vm.cr`) and a tiny program writer (`src/compiler/`).

- Crystal version is pinned in `mise.toml`; `shard.yml` declares the minimum.
- Build: `shards build`. Specs: `crystal spec` and `crystal spec -Dlc3_2019` (the 2019 ISA revision is a compile flag). Format: `crystal tool format --check`.
- Known bugs and planned improvements are tracked as GitHub issues, labelled by type (`bug`, `enhancement`) and area (`area:*`).
