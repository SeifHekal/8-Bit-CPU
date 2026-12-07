# 8-Bit CPU

A small Verilog CPU with an 8-bit datapath, a 5-bit program counter, and 32-word
program and data memories. The ModelSim testbench loads assembly from
[`../program.asm`](../program.asm) into the program ROM and runs the CPU.

## Architecture

- **Instruction width:** 8 bits: a 3-bit opcode followed by a 5-bit operand.
- **Program counter:** 5 bits, addressing instructions 0 through 31.
- **Program ROM:** 32 x 8 bits. All entries start as HALT; the testbench loads
  the program before releasing reset.
- **Data RAM:** 32 x 8 bits, synchronous writes and combinational reads.
- **Datapath:** 8-bit accumulator and ALU. The FSM uses FETCH, EXECUTE, and
  HALT states; reset is synchronous.

Core RTL modules are in the workspace root: [`../cpu_8b.v`](../cpu_8b.v),
[`../program_counter_5b.v`](../program_counter_5b.v), [`../prog_rom.v`](../prog_rom.v),
[`../finite_state_machine.v`](../finite_state_machine.v), [`../alu.v`](../alu.v),
[`../data_ram.v`](../data_ram.v), and
[`../accumulator_8b.v`](../accumulator_8b.v). The main testbench is
[`../tb_cpu_8b.v`](../tb_cpu_8b.v).

## Instruction set

| Opcode | Mnemonic | Operand |
| --- | --- | --- |
| `000` | `LOAD` | 5-bit immediate |
| `001` | `ADD` / `ADDM` | 4-bit immediate when bit 4 is 0; 4-bit RAM address when bit 4 is 1 |
| `010` | `SUB` / `SUBM` | 4-bit immediate when bit 4 is 0; 4-bit RAM address when bit 4 is 1 |
| `011` | `MUL` / `MULM` | 4-bit immediate when bit 4 is 0; 4-bit RAM address when bit 4 is 1 |
| `100` | `LOADM` | 5-bit RAM address |
| `101` | `STORE` | 5-bit RAM address |
| `110` | `JZ` | 5-bit instruction address; branch when the accumulator is zero |
| `111` | `HALT` | Unused |

Arithmetic results are 8 bits, so results exceeding 255 wrap to 8 bits. The
data RAM has no reset or initialization; programs should write locations before
reading them.

The testbench assembly loader accepts decimal operands and `//` comments. It
stops simulation with an error for unknown mnemonics, missing or out-of-range
operands, an operand on `HALT`, or more than 32 instructions. `LOAD`, `LOADM`,
`STORE`, and `JZ` accept values from 0 to 31; arithmetic immediate and memory
forms accept values from 0 to 15.

## Run in ModelSim

The ModelSim project files are [`../8_bit_cpu.mpf`](../8_bit_cpu.mpf) and
[`8_bit_cpu.mpf`](./8_bit_cpu.mpf); both reference RTL files in the workspace
root. Open either project and run `tb_cpu_8b`. Keep the simulation working
directory at the workspace root so the testbench can find `program.asm`.

Alternatively, from the workspace root, compile and run from the ModelSim
console:

```text
vlog accumulator_8b.v alu.v cpu_8b.v data_ram.v finite_state_machine.v program_counter_5b.v prog_rom.v tb_cpu_8b.v
vsim -c work.tb_cpu_8b -do "run 1600 ns; quit -f"
```

Create the `work` library first with `vlib work` if it does not already exist.
The supplied program calculates 5! and should finish with accumulator value
120, `RAM[0] = 0`, and `RAM[1] = 120`.

The testbench uses hierarchical ROM writes and a `#1` delay before loading the
assembly file to let the ROM's time-zero initialization complete. This
testbench workflow is intended for simulation; ROM initialization and
hierarchical writes may need adaptation for synthesis or other toolchains.

