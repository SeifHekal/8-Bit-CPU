# 8-Bit CPU

A small, accumulator-based 8-bit CPU written in Verilog. The project is intended
as an approachable example of how a processor fetches and executes instructions:
an instruction ROM supplies an opcode and immediate value, a control FSM
sequences the work, and an ALU updates the accumulator.

The design includes a fixed demonstration program and simulation testbenches for
the complete CPU, program counter, and accumulator. It is a learning project,
not a general-purpose processor or a synthesized board design.

## Features

- 8-bit accumulator and ALU datapath.
- 4-bit program counter, addressing 16 instruction slots.
- 8-bit instructions with a 3-bit opcode and 5-bit unsigned immediate.
- Eight ALU operations: LOAD, ADD, SUB, MUL, AND, OR, XOR, and HALT.
- A three-state control FSM: FETCH, EXEC, and HALT.
- Synchronous, active-high reset for the accumulator, program counter, and FSM.
- A combinational, hardcoded program ROM.

## Architecture and implementation

`cpu_8b.v` connects the processor's datapath and control:

1. The program counter selects an instruction from `prog_rom.v`.
2. The CPU splits that instruction into `opcode = instruction[7:5]` and
   `immediate = instruction[4:0]`.
3. The ALU receives the zero-extended immediate as operand B. Operand A is zero
   for LOAD and the current accumulator value for other operations.
4. `finite_state_machine.v` spends one cycle in FETCH and one in EXEC for each
   non-HALT instruction. During EXEC, it enables the accumulator and increments
   the program counter.
5. On HALT, the FSM enters its HALT state and holds the accumulator and program
   counter until reset.

The ALU and ROM are combinational. The accumulator, program counter, and FSM
change on the rising clock edge. Since the datapath is 8 bits wide, arithmetic
results are kept to their least-significant 8 bits (modulo 256); subtraction
underflow therefore wraps around.

### Instruction format

| Bits | Meaning |
| --- | --- |
| `[7:5]` | 3-bit opcode |
| `[4:0]` | 5-bit unsigned immediate (0–31) |

| Opcode | Mnemonic | Operation |
| --- | --- | --- |
| `000` | LOAD | `ACC = immediate` |
| `001` | ADD | `ACC = ACC + immediate` |
| `010` | SUB | `ACC = ACC - immediate` |
| `011` | MUL | `ACC = ACC * immediate` |
| `100` | AND | `ACC = ACC & immediate` |
| `101` | OR | `ACC = ACC \| immediate` |
| `110` | XOR | `ACC = ACC ^ immediate` |
| `111` | HALT | Stop execution; preserve `ACC` |

### Included demonstration program

The ROM in `prog_rom.v` contains this program:

| Address | Instruction | Accumulator after execution |
| ---: | --- | ---: |
| 0 | `LOAD 10` | 10 |
| 1 | `ADD 5` | 15 |
| 2 | `SUB 3` | 12 |
| 3 | `MUL 2` | 24 |
| 4 | `XOR 6` | 30 |
| 5 | `HALT` | 30 |

Addresses 6–15 also return HALT. After the program finishes, the expected
observable values are `acc_out = 30`, `pc_out = 5`, and `state_out = 2'b10`.

## Source files

| File | Purpose |
| --- | --- |
| `cpu_8b.v` | Top-level CPU and datapath wiring |
| `alu.v` | Combinational 8-bit ALU |
| `finite_state_machine.v` | FETCH/EXEC/HALT control FSM |
| `program_counter_4b.v` | Enabled 4-bit program counter with synchronous reset |
| `accumulator_8b.v` | Enabled 8-bit accumulator with synchronous reset |
| `prog_rom.v` | 16-entry combinational instruction ROM |
| `tb_cpu_8b.v` | Full CPU simulation testbench |
| `tb_pc.v` | Program-counter testbench |
| `tb_acc.v` | Accumulator testbench |
| `wave.do` | ModelSim/Questa waveform setup for the CPU testbench |
| `8_bit_cpu.mpf` | ModelSim/Questa project file |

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

## Top-level interface

| Signal | Direction | Width | Description |
| --- | --- | ---: | --- |
| `clk` | Input | 1 | Clock; state changes on its rising edge |
| `rst` | Input | 1 | Synchronous, active-high reset |
| `acc_out` | Output | 8 | Current accumulator value |
| `pc_out` | Output | 4 | Current ROM address |
| `state_out` | Output | 2 | FSM state: `00` FETCH, `01` EXEC, `10` HALT |

## Scope and limitations

- The program is fixed in the ROM; there is no external instruction/data memory
  interface or runtime program loading.
- Instructions use only an unsigned 5-bit immediate operand. There are no
  registers beyond the accumulator, branches, flags, or input/output devices.
- HALT is permanent until reset, and ROM addresses not explicitly listed are
  treated as HALT.
- The testbenches are simulation collateral; no FPGA constraints or board
  interface are included.
