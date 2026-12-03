# 8-Bit CPU

A small accumulator-based 8-bit processor implemented in Verilog. The design
shows how an instruction ROM, datapath, registers, and control state machine
work together to fetch, decode, execute, and halt.

This project is a learning-oriented CPU rather than a general-purpose processor:
it has one accumulator, a fixed ROM, a 4-bit program counter, and no external
memory or I/O. It is suitable for simulation and for studying basic processor
architecture, not for direct synthesis into a board application.

## Features

- 8-bit accumulator and 8-bit combinational ALU.
- 4-bit program counter covering 16 instruction addresses.
- 8-bit fixed-width instruction format.
- 3-bit opcode and 5-bit unsigned immediate.
- LOAD, ADD, SUB, MUL, AND, OR, XOR, and HALT operations.
- Three-state control FSM: FETCH, EXECUTE, and HALT.
- Synchronous, active-high reset.
- Hardcoded 16 x 8 instruction ROM.
- ModelSim/Questa waveform support and three simulation testbenches.

## System overview

```mermaid
flowchart LR
    clk["Clock / Reset"] --> pc["4-bit Program Counter"]
    pc --> rom["16 x 8 Instruction ROM"]
    rom --> split["Instruction Decode"]
    split -->|"opcode[2:0]"| alu["8-bit ALU"]
    split -->|"opcode[2:0]"| fsm["Control FSM"]
    split -->|"zero-extended immediate"| alu

    acc["8-bit Accumulator"] -->|"operand A"| alu_mux{"A Input MUX"}
    zero["8'd0"] -->|"LOAD"| alu_mux
    alu_mux --> alu
    alu -->|"result"| acc

    fsm -->|"acc_en"| acc
    fsm -->|"pc_en"| pc
```

`cpu_8b.v` is the top-level integration module. The program counter provides
the ROM address, the ROM returns an instruction, and the instruction is split
into an opcode and immediate:

```text
instruction[7:5] = opcode
instruction[4:0] = immediate
```

The FSM enables the accumulator and program counter during instruction
execution. The ALU is combinational, while the accumulator, program counter,
and FSM are edge-driven sequential blocks.

## Datapath

```mermaid
flowchart TB
    instr["Instruction from ROM"]

    instr --> opcode["opcode = instr[7:5]"]
    instr --> imm["imm = instr[4:0]"]

    opcode --> loadMux{"LOAD?"}
    acc["Current ACC"] --> loadMux
    loadMux -->|"LOAD: 8'd0\nOther: ACC"| aluA["ALU input A"]

    imm --> extend["Zero extension\nimm -> {3'b000, imm}"]
    extend --> aluB["ALU input B"]

    aluA --> alu["8-bit ALU"]
    aluB --> alu
    opcode -->|"ALU select"| alu

    alu --> aluOut["8-bit ALU result"]
    aluOut --> accReg["Accumulator register"]

    accEn["acc_en"] --> accReg
    accReg --> acc

    clk["clock"] --> accReg
    rst["synchronous reset"] --> accReg
```

For `LOAD`, the datapath selects `0` for ALU input A and adds it to the
zero-extended immediate. For every other operation, input A is the current
accumulator. The ALU output is then written by the accumulator only when
`acc_en` is asserted.

## Control FSM

The control unit is a Moore FSM. Its current state determines which control
outputs are active.

```mermaid
stateDiagram-v2
    [*] --> FETCH: reset

    FETCH --> EXEC: opcode != HALT
    FETCH --> HALT: opcode == HALT

    EXEC --> FETCH: one execute cycle
    HALT --> HALT: hold forever

    state FETCH {
        acc_en = 0
        pc_en = 0
    }

    state EXEC {
        acc_en = 1
        pc_en = 1
    }

    state HALT {
        acc_en = 0
        pc_en = 0
    }
```

| State | Encoding | Behavior |
| --- | --- | --- |
| `FETCH` | `2'b00` | Inspect the fetched opcode and choose the next state |
| `EXEC` | `2'b01` | Write the ALU result and increment the program counter |
| `HALT` | `2'b10` | Freeze the accumulator and program counter |

A reset forces both the FSM and stateful datapath back to their initial values.
Reset is synchronous: `rst = 1` takes effect on the next rising clock edge.

## Instruction cycle

Each non-HALT instruction takes two FSM state cycles:

```mermaid
sequenceDiagram
    participant PC as Program Counter
    participant ROM as Instruction ROM
    participant FSM as Control FSM
    participant ALU as ALU
    participant ACC as Accumulator

    PC->>ROM: Present address
    ROM-->>FSM: Instruction / opcode
    ROM-->>ALU: Instruction / immediate
    FSM->>FSM: FETCH: classify instruction

    alt Non-HALT opcode
        FSM-->>ALU: Opcode select / operand
        ALU-->>ACC: Combinational result
        FSM->>ACC: Assert acc_en
        FSM->>PC: Assert pc_en
        ACC->>ACC: Store result at rising edge
        PC->>PC: Increment at rising edge
    else HALT opcode
        FSM->>FSM: Enter HALT state
        ACC->>ACC: Hold value
        PC->>PC: Hold address
    end
```

The transaction is effectively:

1. The PC presents an address to the ROM.
2. The ROM returns an instruction and the FSM sees its opcode.
3. In `FETCH`, the CPU determines whether the instruction is `HALT`.
4. In `EXEC`, combinational ALU logic has produced the result.
5. On the rising edge, the accumulator stores the result and the PC increments.
6. The FSM returns to `FETCH` for the next instruction.

## Instruction format

```text
 7  6  5  4  3  2  1  0
+--------+----------------+
| opcode |    immediate    |
+--------+----------------+
 3 bits      5 bits
```

| Opcode | Mnemonic | Operation | Result |
| --- | --- | --- | --- |
| `000` | `LOAD` | `ACC = immediate` | Immediate with the MUX-selected zero operand |
| `001` | `ADD` | `ACC = ACC + immediate` | 8-bit modulo-256 addition |
| `010` | `SUB` | `ACC = ACC - immediate` | 8-bit modulo-256 subtraction |
| `011` | `MUL` | `ACC = ACC * immediate` | Low 8 bits of the product |
| `100` | `AND` | `ACC = ACC & immediate` | Bitwise AND |
| `101` | `OR` | `ACC = ACC | immediate` | Bitwise OR |
| `110` | `XOR` | `ACC = ACC ^ immediate` | Bitwise XOR |
| `111` | `HALT` | Stop execution | Preserve accumulator |

The immediate is unsigned and has a range of 0–31. It is zero-extended to
8 bits before reaching the ALU. There are no carry, overflow, zero, or sign
status flags.

Arithmetic and logical operations automatically truncate to 8 bits. For
example, `255 + 2` produces `1`, and `0 - 1` produces `255`.

## Demonstration program

The ROM in `prog_rom.v` implements:

| Address | 8-bit instruction | Binary | Action | Accumulator |
| ---: | --- | --- | --- | ---: |
| 0 | `LOAD 10` | `00001010` | `ACC = 10` | 10 |
| 1 | `ADD 5` | `00100101` | `ACC = ACC + 5` | 15 |
| 2 | `SUB 3` | `01000011` | `ACC = ACC - 3` | 12 |
| 3 | `MUL 2` | `01100010` | `ACC = ACC * 2` | 24 |
| 4 | `XOR 6` | `11000110` | `ACC = ACC ^ 6` | 30 |
| 5 | `HALT 0` | `11100000` | Stop | 30 |

Addresses 6–15 are not defined individually in the program and default to
`HALT 0`, providing a safe stop if the PC reaches those locations.

After reset and the complete demonstration program, the expected public outputs
are:

```text
acc_out   = 30
pc_out    = 5
state_out = 2'b10 (HALT)
```

## Module reference

| File | Purpose |
| --- | --- |
| `cpu_8b.v` | Top-level interconnection of ROM, PC, FSM, ALU, and accumulator |
| `alu.v` | Combinational 8-bit arithmetic and logic unit |
| `finite_state_machine.v` | FETCH/EXEC/HALT state and enable control logic |
| `program_counter_4b.v` | Synchronous 4-bit PC with enable and reset |
| `accumulator_8b.v` | Synchronous 8-bit accumulator with enable and reset |
| `prog_rom.v` | Hardcoded 16-entry, 8-bit instruction ROM |
| `tb_cpu_8b.v` | Full-CPU clock/reset and execution testbench |
| `tb_pc.v` | Program-counter enable, hold, and reset testbench |
| `tb_acc.v` | Accumulator load, hold, and reset testbench |
| `wave.do` | ModelSim/Questa waveform configuration |
| `8_bit_cpu.mpf` | ModelSim/Questa project file |

## Top-level interface

| Signal | Direction | Width | Description |
| --- | --- | ---: | --- |
| `clk` | Input | 1 | Rising-edge clock |
| `rst` | Input | 1 | Synchronous, active-high reset |
| `acc_out` | Output | 8 | Current accumulator value |
| `pc_out` | Output | 4 | Address of the instruction in the ROM |
| `state_out` | Output | 2 | `00=FETCH`, `01=EXEC`, `10=HALT` |

All internal state changes on `posedge clk`. The ROM and ALU are
combinational; their outputs are available according to the current PC,
opcode, accumulator, and immediate without a clock cycle of storage.

Files ending in `.bak`, and simulator-generated files/directories such as
`work/` and `vsim.wlf`, are not needed to build the design.

## How to simulate

### Icarus Verilog

Install Icarus Verilog (`iverilog` and `vvp`), then run these commands from the
repository root:

```sh
mkdir -p build
iverilog -g2012 -s tb_cpu_8b -o build/tb_cpu_8b \
  cpu_8b.v alu.v finite_state_machine.v program_counter_4b.v \
  accumulator_8b.v prog_rom.v tb_cpu_8b.v
vvp -n build/tb_cpu_8b
```

The testbench prints the time, reset, FSM state, program counter, and accumulator
to the terminal. The `$stop` at the end of the testbench ends the run; `-n`
makes Icarus exit instead of entering its interactive prompt.

To run the register-level testbenches, select one top at a time:

```sh
iverilog -g2012 -s tb_pc -o build/tb_pc program_counter_4b.v tb_pc.v
vvp -n build/tb_pc

iverilog -g2012 -s tb_accumulator_8b -o build/tb_acc \
  accumulator_8b.v tb_acc.v
vvp -n build/tb_acc
```

### ModelSim / Questa

Open `8_bit_cpu.mpf` in ModelSim/Questa, compile the project, and select
`tb_cpu_8b` as the simulation top. In the Transcript window, the equivalent
commands are:

```tcl
vlog cpu_8b.v alu.v finite_state_machine.v program_counter_4b.v accumulator_8b.v prog_rom.v tb_cpu_8b.v
vsim work.tb_cpu_8b
do wave.do
run -all
```

If your simulator has no `work` library yet, create it once with `vlib work`
before compiling.

The testbench calls `$stop` after the demo program has reached HALT. To simulate
again, restart the simulation and run it again. The waveform script adds the
clock, reset, accumulator, program counter, and FSM state.

## Scope and limitations

- The program is fixed in the ROM; there is no external instruction/data memory
  interface or runtime program loading.
- Instructions use only an unsigned 5-bit immediate operand. There are no
  registers beyond the accumulator, branches, flags, or input/output devices.
- HALT is permanent until reset, and ROM addresses not explicitly listed are
  treated as HALT.
- The testbenches are simulation collateral; no FPGA constraints or board
  interface are included.
