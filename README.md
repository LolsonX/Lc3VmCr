# lc3_vm

A virtual machine for the [LC-3](https://en.wikipedia.org/wiki/Little_Computer_3), a small 16-bit computer used for teaching, written in Crystal. It is a learning project.

It has two programs:

- `lc3_vm` loads a program and runs it.
- `compiler` writes a program file from instructions listed in its source code. It does not read assembly.

## Installation

You need Crystal 1.22.3 or newer. With [mise](https://mise.jdx.dev/), `mise install` gets the version in `mise.toml`.

```sh
git clone https://github.com/LolsonX/Lc3VmCr.git
cd Lc3VmCr
shards build
```

This creates `bin/lc3_vm` and `bin/compiler`.

## Usage

### Write a program

The program is the `PROGRAM` list in `src/compiler/compiler.cr`. Each entry is one 16-bit instruction. The example reads two numbers, adds them and prints the sum.

To write your own, change the list and build again. Then run:

```sh
bin/compiler
```

It writes `program.bin` in the current directory. `src/compiler/instructions.cr` has functions that build single instructions.

### Run it

```sh
bin/lc3_vm program.bin
```

Without an argument, it opens `program.bin`.

The example reads each number as two raw bytes, low byte first, not as typed digits. This adds 2 and 3 and prints `5`:

```sh
printf '\x02\x00\x03\x00' | bin/lc3_vm program.bin
```

### Program file format

The file is a list of 16-bit words, low byte first. The first word goes to address `x3000`, where the program starts. Object files from other LC-3 tools don't work: they start with a load address and store the high byte first.

## Supported features

| Feature | Support |
|---|---|
| ADD, AND, NOT | Yes |
| LD, LDI, LDR, LEA | Yes |
| ST, STI, STR | Yes |
| BR, JMP, RET, JSR, JSRR | Yes |
| RTI and the reserved opcode `0xD` | No. They do nothing |
| Interrupts and device registers, such as the keyboard | No |

### Traps

| Trap | Name | What it does |
|---|---|---|
| `0x20` | GETC | Reads one character into R0 |
| `0x21` | OUT | Prints the character in R0 |
| `0x22` | PUTS | Prints the string at the address in R0, one character per word |
| `0x23` | IN | Reads one character into R0 and prints it. It shows no prompt |
| `0x24` | PUTSP | Prints the string at the address in R0, two characters per word |
| `0x25` | HALT | Stops the program |
| `0x26` | Custom | Reads two bytes, low byte first, into R0 as a number |
| `0x27` | Custom | Prints R0 as a decimal number |

`0x26` and `0x27` are not part of LC-3. Any other trap stops the VM with an "unknown trap vector" error.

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

1. Fork it (<https://github.com/LolsonX/Lc3VmCr/fork>)
2. Create your feature branch (`git checkout -b my-new-feature`)
3. Commit your changes (`git commit -am 'Add some feature'`)
4. Push to the branch (`git push origin my-new-feature`)
5. Create a new Pull Request

## Contributors

- [Karol Ostrowski](https://github.com/LolsonX) - creator and maintainer
