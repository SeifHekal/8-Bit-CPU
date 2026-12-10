#!/usr/bin/env python3
"""Two-pass assembler for the 8-bit CPU, emitting a 32-line hex .mem file."""

import argparse
import sys
from pathlib import Path

FIVE_BIT_OPS = {
    "LOAD": 0b000,
    "LOADM": 0b100,
    "STORE": 0b101,
    "JZ": 0b110,
}

FOUR_BIT_OPS = {
    "ADD": (0b001, 0),
    "SUB": (0b010, 0),
    "MUL": (0b011, 0),
    "ADDM": (0b001, 1),
    "SUBM": (0b010, 1),
    "MULM": (0b011, 1),
}

HALT_BYTE = 0b111_00000


def strip_comment(line: str) -> str:
    idx = line.find("//")
    if idx != -1:
        return line[:idx]
    return line


def assemble(lines: list[str]) -> list[int]:
    labels: dict[str, int] = {}
    instructions: list[tuple[int, int, list[str]]] = []

    # Pass 1: collect symbolic labels and instruction lines
    addr = 0
    for line_no, raw_line in enumerate(lines, start=1):
        cleaned = strip_comment(raw_line).strip()
        if not cleaned:
            continue

        tokens = cleaned.split()
        if tokens[0].endswith(":"):
            lbl = tokens[0][:-1]
            if not lbl:
                raise ValueError(f"Empty label at line {line_no}")
            if lbl in labels:
                raise ValueError(f"Duplicate label '{lbl}' at line {line_no}")
            labels[lbl] = addr
            tokens = tokens[1:]
            if not tokens:
                continue

        if addr >= 32:
            raise ValueError(f"Program exceeds 32 instructions at line {line_no}")
        instructions.append((line_no, addr, tokens))
        addr += 1

    # Pass 2: encode machine code
    rom = [HALT_BYTE] * 32
    for line_no, ins_addr, tokens in instructions:
        mnemonic = tokens[0]
        if mnemonic == "HALT":
            if len(tokens) != 1:
                raise ValueError(f"HALT does not take an operand at line {line_no}")
            rom[ins_addr] = HALT_BYTE
            continue

        if len(tokens) < 2:
            raise ValueError(f"Expected an operand for '{mnemonic}' at line {line_no}")
        if len(tokens) > 2:
            raise ValueError(
                f"Unexpected extra token '{tokens[2]}' for '{mnemonic}' at line {line_no}"
            )

        op_tok = tokens[1]
        if mnemonic == "JZ" and op_tok in labels:
            operand = labels[op_tok]
        else:
            try:
                operand = int(op_tok, 10)
            except ValueError as exc:
                raise ValueError(
                    f"Expected an integer operand or label for '{mnemonic}' at line {line_no}"
                ) from exc

        if mnemonic in FIVE_BIT_OPS:
            if not (0 <= operand <= 31):
                raise ValueError(
                    f"Operand {operand} for '{mnemonic}' is outside 0..31 at line {line_no}"
                )
            rom[ins_addr] = (FIVE_BIT_OPS[mnemonic] << 5) | (operand & 0x1F)
        elif mnemonic in FOUR_BIT_OPS:
            if not (0 <= operand <= 15):
                raise ValueError(
                    f"Operand {operand} for '{mnemonic}' is outside 0..15 at line {line_no}"
                )
            opcode, mem_bit = FOUR_BIT_OPS[mnemonic]
            rom[ins_addr] = (opcode << 5) | (mem_bit << 4) | (operand & 0x0F)
        else:
            raise ValueError(f"Unknown instruction '{mnemonic}' at line {line_no}")

    return rom


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Assemble an 8-bit CPU .asm file into a 32-line hex .mem file."
    )
    parser.add_argument("input_asm", type=Path, help="Input assembly (.asm) file")
    parser.add_argument(
        "-o",
        "--output",
        type=Path,
        default=Path("program.mem"),
        help="Output hex memory (.mem) file (default: program.mem)",
    )
    args = parser.parse_args()

    try:
        source_lines = args.input_asm.read_text(encoding="utf-8").splitlines()
        rom = assemble(source_lines)
    except (OSError, ValueError) as exc:
        print(f"Error: {exc}", file=sys.stderr)
        return 1

    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text("".join(f"{byte:02X}\n" for byte in rom), encoding="utf-8")
    print(f"Assembled {args.input_asm} -> {args.output} (32 bytes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
