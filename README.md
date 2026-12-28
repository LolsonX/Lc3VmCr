# lc3_vm

TODO: Write a description here

## Installation

TODO: Write installation instructions here

## Usage

TODO: Write usage instructions here

## Instruction set revision

The VM follows the original LC-3 instruction set by default. Build with `-Dlc3_2019` to follow the 2019 revision instead:

| Revision | Build | LEA |
|---|---|---|
| Original | `shards build` | sets N/Z/P from the computed address |
| 2019 | `shards build -Dlc3_2019` | leaves the condition flags unchanged |

The revision is fixed at compile time; `Lc3Vm.revision` reports which one the binary was built with.

## Development

- Build: `shards build`
- Specs: run both `crystal spec` and `crystal spec -Dlc3_2019`, since each build only compiles the specs for its own revision.
- Format: `crystal tool format --check`

## Contributing

1. Fork it (<https://github.com/your-github-user/lc3_vm/fork>)
2. Create your feature branch (`git checkout -b my-new-feature`)
3. Commit your changes (`git commit -am 'Add some feature'`)
4. Push to the branch (`git push origin my-new-feature`)
5. Create a new Pull Request

## Contributors

- [Karol Ostrowski](https://github.com/your-github-user) - creator and maintainer
