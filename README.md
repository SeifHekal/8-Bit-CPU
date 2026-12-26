# 8-Bit CPU

> **Note:** The core Verilog RTL and ModelSim simulation were built with AI assistance. The AI-generated FPGA draft (Vivado / PYNQ-Z2 / VIO) has been moved to the [`fpga-draft`](https://github.com/SeifHekal/8-Bit-CPU/tree/fpga-draft) branch and has **not** been tested on physical FPGA hardware.

A small Verilog CPU with an 8-bit datapath, a 5-bit program counter, and 32-word
program and data memories. The ModelSim testbench loads assembly from
[`program.asm`](program.asm) (or any file passed via `+PROGRAM`) into the
program ROM and runs the CPU.

## Architecture

- **Instruction width:** 8 bits: a 3-bit opcode followed by a 5-bit operand.
- **Program counter:** 5 bits, addressing instructions 0 through 31.
- **Program ROM:** 32 x 8 bits. All entries start as `HALT`; the testbench loads
  the program before releasing reset.
- **Data RAM:** 32 x 8 bits, synchronous writes and combinational reads.
- **Datapath:** 8-bit accumulator and ALU. The FSM uses `FETCH`, `EXEC`, and
  `HALT` states; reset is synchronous.

Core RTL modules are in the workspace root: [`cpu_8b.v`](cpu_8b.v),
[`program_counter_5b.v`](program_counter_5b.v), [`prog_rom.v`](prog_rom.v),
[`finite_state_machine.v`](finite_state_machine.v), [`alu.v`](alu.v),
[`data_ram.v`](data_ram.v), and [`accumulator_8b.v`](accumulator_8b.v).

## Instruction Set

| Opcode | Mnemonic | Operand |
| --- | --- | --- |
| `000` | `LOAD` | 5-bit immediate (`0..31`) |
| `001` | `ADD` / `ADDM` | 4-bit immediate when bit 4 is 0; 4-bit RAM address when bit 4 is 1 (`0..15`) |
| `010` | `SUB` / `SUBM` | 4-bit immediate when bit 4 is 0; 4-bit RAM address when bit 4 is 1 (`0..15`) |
| `011` | `MUL` / `MULM` | 4-bit immediate when bit 4 is 0; 4-bit RAM address when bit 4 is 1 (`0..15`) |
| `100` | `LOADM` | 5-bit RAM address (`0..31`) |
| `101` | `STORE` | 5-bit RAM address (`0..31`) |
| `110` | `JZ` | 5-bit instruction address (`0..31`) or symbolic label; branch when the accumulator is zero |
| `111` | `HALT` | Unused |

Arithmetic results are 8 bits, so results exceeding 255 or dropping below 0 wrap
modulo 256. Data RAM has no reset or initialization; programs should write
locations before reading them.

## Testbench Assembler & Plusargs

[`tb_cpu_8b.v`](tb_cpu_8b.v) includes a two-pass assembly loader and self-checking
runner:

- **Syntax:** Supports decimal operands, `//` comments (with or without spaces),
  and symbolic labels (`LABEL:`) for `JZ` targets.
- **Inline assertions:** Assembly files can declare expected halt-state values:
  - `// @EXPECT acc <val>` checks `acc_out` (`0..255`).
  - `// @EXPECT ram <addr> <val>` checks `RAM[addr]` (`addr` `0..31`, `val` `0..255`).
- **Plusargs:**
  - `+PROGRAM=<file>` selects the assembly file to load (default: `program.asm`).
  - `+TIMEOUT=<ns>` sets the halt watchdog timeout in nanoseconds (default: `10000`).
  - `+EXPECT_ACC=<val>` overrides or supplies an expected final accumulator value (`0..255`).

The loader stops simulation with `$fatal` for unknown mnemonics, missing or
out-of-range operands, an operand on `HALT`, duplicate/unknown labels, or more
than 32 instructions.

## Demo Programs & Tests

- [`program.asm`](program.asm) — Computes $5! = 120$ (`acc=120`, `RAM[0]=0`, `RAM[1]=120`).
- [`program_demo_alu.asm`](program_demo_alu.asm) — Computes $15 \times 15 + 15 + 15 = 255$ (`acc=255`, `RAM[31]=255`).
- [`program_demo_jz.asm`](program_demo_jz.asm) — Demonstrates taken and not-taken `JZ` branches (`acc=120`, `RAM[0]=0`, `RAM[1]=120`).
- [`tests/test_mem_arith_wrap.asm`](tests/test_mem_arith_wrap.asm) — Exercises `ADDM`/`SUBM`/`MULM`, 8-bit overflow/underflow/multiplication wraparound, symbolic labels, and tight `//` comments.
- [`tests/test_pc_wrap.asm`](tests/test_pc_wrap.asm) — Verifies end-to-end PC wraparound from address 31 to 0.
- **Unit testbenches:** [`tb_accumulator_8b.v`](tb_accumulator_8b.v), [`tb_pc.v`](tb_pc.v), [`tb_alu.v`](tb_alu.v), [`tb_fsm.v`](tb_fsm.v), and [`tb_data_ram.v`](tb_data_ram.v).

## Run in ModelSim

Run the full unit and CPU regression suite from PowerShell in the workspace root:

```powershell
powershell -ExecutionPolicy Bypass -File .\run_tests.ps1
```

Or open [`8_bit_cpu.mpf`](8_bit_cpu.mpf) in ModelSim, or compile and run manually
from the workspace root:

```text
vlib work
vlog accumulator_8b.v alu.v cpu_8b.v data_ram.v finite_state_machine.v program_counter_5b.v prog_rom.v tb_cpu_8b.v
vsim -c work.tb_cpu_8b +PROGRAM=program.asm -do "run -all; quit -f"
```

The testbench uses hierarchical ROM writes and a `#1` delay before loading the
assembly file to let the ROM's time-zero initialization complete. For FPGA
synthesis, [`prog_rom.v`](prog_rom.v) also supports `parameter INIT_FILE` via
`$readmemh`.

## Run on PYNQ-Z2 FPGA

The [`fpga/`](fpga) directory contains a standalone PL wrapper
([`fpga/pynq_z2_top.v`](fpga/pynq_z2_top.v)), button synchronizer/debouncer
([`fpga/btn_debounce.v`](fpga/btn_debounce.v)), board constraints
([`fpga/pynq_z2.xdc`](fpga/pynq_z2.xdc)), and a Vivado Tcl build script
([`fpga/build_pynq_z2.tcl`](fpga/build_pynq_z2.tcl)) targeting the **PYNQ-Z2**
(`xc7z020clg400-1`).

### 1. Assemble the ROM Image

Generate [`program.mem`](program.mem) from any `.asm` program using Python 3:

```powershell
python tools/assemble.py program.asm -o program.mem
```

### 2. Build the Bitstream in Vivado (Campus Lab PC)

**Option A — Batch Tcl (recommended):**

```text
vivado -mode batch -source fpga/build_pynq_z2.tcl
```

Outputs `fpga/build/pynq_z2_cpu.bit`, `fpga/build/timing_summary.rpt`, and
`fpga/build/utilization.rpt`.

**Optional — Live RAM & Register Inspection (VIO):**

To also inspect `RAM[0..31]`, `acc_out`, `pc_out`, and `state_out` live in
Vivado Hardware Manager over JTAG, build with the optional VIO core enabled:

```text
vivado -mode batch -source fpga/build_pynq_z2_vio.tcl
```

*(Or pass `-tclargs --vio` to `fpga/build_pynq_z2.tcl`.)* This additionally
generates `fpga/build/pynq_z2_cpu.ltx` alongside `pynq_z2_cpu.bit`.

For a printable step-by-step lab walkthrough, see
[`FPGA_How_To_Use.pdf`](FPGA_How_To_Use.pdf).

**Option B — Vivado GUI:**

1. Create an RTL project targeting part **`xc7z020clg400-1`** (or the PYNQ-Z2 board preset).
2. Add design sources: `accumulator_8b.v`, `alu.v`, `cpu_8b.v`, `data_ram.v`,
   `finite_state_machine.v`, `program_counter_5b.v`, `prog_rom.v`,
   `fpga/btn_debounce.v`, `fpga/pynq_z2_top.v`, and [`program.mem`](program.mem).
3. Add constraints file: [`fpga/pynq_z2.xdc`](fpga/pynq_z2.xdc).
4. Set **`pynq_z2_top`** as the top module, run **Generate Bitstream**, and
   program the board in **Open Hardware Manager**.

### 3. Board Controls & Readout

| Control / LED | Function |
| --- | --- |
| `BTN0` | Synchronous reset (`rst`) |
| `BTN1` | Single-step 1 CPU cycle (when paused) |
| `BTN2` | Toggle Auto-Run / Pause |
| `BTN3` | Toggle speed: Slow (~2 Hz visible) vs. Fast (125 MHz) |
| `SW[1:0] = 00` | `LD[3:0]` shows `acc_out[3:0]` |
| `SW[1:0] = 01` | `LD[3:0]` shows `acc_out[7:4]` |
| `SW[1:0] = 10` | `LD[3:0]` shows `pc_out[3:0]` |
| `SW[1:0] = 11` | `LD[3:0]` shows `{2'b00, state_out}` |
| `LD4` (RGB) | Red = Reset, Blue = Running/Ready, Green = Halted (`S_HALT`) |
| `LD5` (RGB) | Green = Auto-Run active, Blue = `pc_out[4]` |

For the default `program.asm` ($5! = 120 = \text{0x78}$), press `BTN0` to reset,
`BTN2` to run, and `BTN3` for fast mode: `LD4` turns **Green**, `SW[1:0]=00`
shows `LD[3:0]=1000` (`0x8`), and `SW[1:0]=01` shows `LD[3:0]=0111` (`0x7`).

