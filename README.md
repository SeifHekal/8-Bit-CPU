# 8-Bit CPU

A small, modular Verilog CPU with an 8-bit datapath, a 5-bit program counter,
and 32-word instruction and data memories. The ModelSim testbench loads a
decimal-operand assembly program into the program ROM and runs it to `HALT`.

## Contents

- [Architecture](#architecture)
- [Instruction set](#instruction-set)
- [Assembly programs](#assembly-programs)
- [Run the simulation](#run-the-simulation)
- [Project structure](#project-structure)
- [Implementation notes](#implementation-notes)

## Architecture

The CPU is built from a program counter, instruction ROM, control FSM,
accumulator, ALU, and data RAM. The testbench and assembly loader are
simulation-only infrastructure, not CPU hardware.

```mermaid
flowchart LR
    ASM["Assembly source"] --> LOADER["Testbench loader"]
    LOADER -->|simulation-time load| ROM["Program ROM<br/>32 x 8"]

    subgraph CPU["cpu_8b"]
        PC["Program counter<br/>5 bits"] -->|address| ROM
        ROM -->|8-bit instruction| DEC["Opcode and operand decode"]
        DEC --> FSM["Control FSM<br/>FETCH / EXECUTE / HALT"]
        DEC --> BSEL["ALU operand B selection"]
        ACC["Accumulator<br/>8 bits"]
        ACC -->|ALU input A| ALU["ALU<br/>8 bits"]
        BSEL -->|immediate or RAM data| ALU
        ALU --> RESULT["Accumulator input selection"]
        RAM["Data RAM<br/>32 x 8"] -->|read data| BSEL
        RAM -->|LOADM data| RESULT
        RESULT -->|next accumulator value| ACC
        ACC -->|STORE data| RAM
        FSM -->|enable / branch target| PC
        FSM -->|accumulator enable| ACC
        FSM -->|write enable| RAM
    end
```

Each instruction is fetched and executed over the FSM's two active phases.
`HALT` transitions the FSM into a state that remains halted until reset.
`JZ` branches to its instruction address only when the accumulator is zero.

```mermaid
stateDiagram-v2
    [*] --> FETCH: reset
    FETCH --> EXECUTE: opcode is not HALT
    FETCH --> HALT: opcode is HALT
    EXECUTE --> FETCH: execute instruction
    HALT --> HALT: hold
```

The top-level outputs expose the accumulator, program counter, and FSM state:
`state_out` is `00` for FETCH, `01` for EXECUTE, and `10` for HALT.

## Instruction set

Each instruction is 8 bits: a 3-bit opcode followed by a 5-bit operand.
Arithmetic instructions use operand bit 4 to select an immediate or RAM source;
the remaining four bits hold the immediate value or RAM address.

| Opcode | Mnemonic(s) | Operand | Operation |
| --- | --- | --- | --- |
| `000` | `LOAD` | 5-bit immediate (`0..31`) | Load an unsigned immediate into the accumulator |
| `001` | `ADD`, `ADDM` | 4-bit immediate or RAM address (`0..15`) | Add to the accumulator |
| `010` | `SUB`, `SUBM` | 4-bit immediate or RAM address (`0..15`) | Subtract from the accumulator |
| `011` | `MUL`, `MULM` | 4-bit immediate or RAM address (`0..15`) | Multiply by the immediate or RAM value |
| `100` | `LOADM` | 5-bit RAM address (`0..31`) | Load a RAM value into the accumulator |
| `101` | `STORE` | 5-bit RAM address (`0..31`) | Store the accumulator in RAM |
| `110` | `JZ` | 5-bit instruction address (`0..31`) | Branch if the accumulator is zero |
| `111` | `HALT` | None | Stop execution |

`ADD`, `SUB`, and `MUL` use immediate values; their `ADDM`, `SUBM`, and `MULM`
forms read an operand from RAM. Arithmetic is unsigned and wraps to 8 bits
(modulo 256).

## Assembly programs

The testbench includes three example programs:

| File | Demonstration | Expected result at halt |
| --- | --- | --- |
| [`program.asm`](program.asm) | Computes `5!` using a RAM counter and running product | `ACC = 120`, `RAM[0] = 0`, `RAM[1] = 120` |
| [`program_demo_jz.asm`](program_demo_jz.asm) | Exercises taken and not-taken `JZ` branches | `ACC = 120`, `RAM[0] = 0`, `RAM[1] = 120` |
| [`program_demo_alu.asm`](program_demo_alu.asm) | Exercises arithmetic and reaches the maximum 8-bit value | `ACC = 255`, `RAM[31] = 255` |

Assembly uses one instruction per line, decimal operands, and optional `//`
comments. `LOAD`, `LOADM`, `STORE`, and `JZ` accept operands from 0 to 31.
Arithmetic immediate and memory forms accept operands from 0 to 15. `HALT`
takes no operand, and a program may contain at most 32 instructions.

## Run the simulation

Use the ModelSim project [`8_bit_cpu.mpf`](8_bit_cpu.mpf), or compile from the
repository root in the ModelSim console. If the `work` library does not
already exist, create it once with `vlib work`, then compile and run:

```text
vlog accumulator_8b.v alu.v cpu_8b.v data_ram.v finite_state_machine.v program_counter_5b.v prog_rom.v tb_cpu_8b.v
vsim -c work.tb_cpu_8b -do "run -all; quit -f"
```

The testbench defaults to `program.asm` and a `10000` ns timeout. To choose a
different example and timeout, pass plusargs to `vsim`:

```text
vsim -c work.tb_cpu_8b +PROGRAM=program_demo_jz.asm +TIMEOUT=10000 -do "run -all; quit -f"
```

`PROGRAM` is a path relative to the simulator's working directory;
`TIMEOUT` is a positive number of nanoseconds. Keep the working directory at
the repository root so the default assembly filename resolves. The testbench
prints state, PC, accumulator, and control signals while the program runs. It
finishes when the CPU halts and reports an error if the timeout expires or the
assembly file cannot be loaded.

## Project structure

| File | Purpose |
| --- | --- |
| [`cpu_8b.v`](cpu_8b.v) | Top-level CPU wiring, decode, and datapath selection |
| [`finite_state_machine.v`](finite_state_machine.v) | FETCH, EXECUTE, and HALT control |
| [`program_counter_5b.v`](program_counter_5b.v) | 5-bit sequential and branch program counter |
| [`prog_rom.v`](prog_rom.v) | 32 x 8 instruction ROM |
| [`accumulator_8b.v`](accumulator_8b.v) | 8-bit accumulator register |
| [`alu.v`](alu.v) | Combinational arithmetic and logic unit |
| [`data_ram.v`](data_ram.v) | 32 x 8 data RAM |
| [`tb_cpu_8b.v`](tb_cpu_8b.v) | Configurable CPU simulation testbench and assembly loader |
| [`tb_accumulator_8b.v`](tb_accumulator_8b.v), [`tb_pc.v`](tb_pc.v) | Standalone accumulator and program-counter testbenches |
| [`wave.do`](wave.do) | ModelSim waveform setup for the CPU testbench |
| [`8_bit_cpu.mpf`](8_bit_cpu.mpf), [`8_bit_cpu.cr.mti`](8_bit_cpu.cr.mti) | ModelSim project configuration |

## Implementation notes

- The program ROM initializes all 32 words to `HALT`; the testbench overwrites
  it with the selected assembly program before releasing reset.
- The data RAM has no reset or initialization. A program should write a RAM
  location before relying on its contents.
- The testbench uses hierarchical writes into the ROM and a short delay to let
  ROM initialization finish. This loading flow is for simulation; it may need
  to be replaced for synthesis or other toolchains.

