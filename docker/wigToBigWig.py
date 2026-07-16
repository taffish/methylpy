#!/opt/methylpy/venv/bin/python
"""Convert the WIG/bedGraph subset used by methylpy into BigWig."""

from __future__ import annotations

import os
import shlex
import sys
from pathlib import Path

import pyBigWig


VERSION = "1.0"


def usage(stream=sys.stdout) -> None:
    stream.write(
        "Usage: wigToBigWig input.wig chrom.sizes output.bw\n"
        "Convert sorted bedGraph, variableStep WIG, or fixedStep WIG to BigWig.\n"
    )


def parse_directive(line: str) -> tuple[str, dict[str, str]]:
    fields = shlex.split(line)
    values: dict[str, str] = {}
    for field in fields[1:]:
        key, separator, value = field.partition("=")
        if not separator:
            raise ValueError(f"invalid WIG directive field: {field}")
        values[key] = value
    return fields[0], values


def main(argv: list[str]) -> int:
    if len(argv) == 2 and argv[1] in {"-h", "--help"}:
        usage()
        return 0
    if len(argv) == 2 and argv[1] in {"-v", "--version"}:
        print(f"wigToBigWig compatibility helper {VERSION}")
        return 0
    if len(argv) != 4:
        usage(sys.stderr)
        return 2

    input_path, sizes_path, output_path = map(Path, argv[1:])
    chrom_sizes: list[tuple[str, int]] = []
    with sizes_path.open() as handle:
        for line_number, raw_line in enumerate(handle, 1):
            line = raw_line.strip()
            if not line or line.startswith("#"):
                continue
            fields = line.split()
            if len(fields) != 2:
                raise ValueError(f"{sizes_path}:{line_number}: expected two columns")
            chrom_sizes.append((fields[0], int(fields[1])))
    if not chrom_sizes:
        raise ValueError("chrom.sizes is empty")

    chrom_order = {chrom: index for index, (chrom, _) in enumerate(chrom_sizes)}
    chrom_lengths = dict(chrom_sizes)
    output = pyBigWig.open(str(output_path), "w")
    mode = "bedGraph"
    current_chrom: str | None = None
    fixed_start = 0
    fixed_step = 1
    span = 1
    last_key = (-1, -1)

    try:
        output.addHeader(chrom_sizes)
        with input_path.open() as handle:
            for line_number, raw_line in enumerate(handle, 1):
                line = raw_line.strip()
                if not line or line.startswith(("#", "browser", "track")):
                    continue
                if line.startswith(("variableStep", "fixedStep")):
                    mode, values = parse_directive(line)
                    current_chrom = values.get("chrom")
                    if current_chrom not in chrom_order:
                        raise ValueError(
                            f"{input_path}:{line_number}: unknown chromosome {current_chrom!r}"
                        )
                    span = int(values.get("span", "1"))
                    if mode == "fixedStep":
                        fixed_start = int(values.get("start", "1")) - 1
                        fixed_step = int(values.get("step", "1"))
                    continue

                fields = line.split()
                if mode == "bedGraph":
                    if len(fields) != 4:
                        raise ValueError(
                            f"{input_path}:{line_number}: expected four bedGraph columns"
                        )
                    chrom, start_text, end_text, value_text = fields
                    start, end, value = int(start_text), int(end_text), float(value_text)
                elif mode == "variableStep":
                    if len(fields) != 2 or current_chrom is None:
                        raise ValueError(
                            f"{input_path}:{line_number}: invalid variableStep record"
                        )
                    chrom = current_chrom
                    start = int(fields[0]) - 1
                    end, value = start + span, float(fields[1])
                else:
                    if len(fields) != 1 or current_chrom is None:
                        raise ValueError(
                            f"{input_path}:{line_number}: invalid fixedStep record"
                        )
                    chrom = current_chrom
                    start, end, value = fixed_start, fixed_start + span, float(fields[0])
                    fixed_start += fixed_step

                if chrom not in chrom_order:
                    raise ValueError(
                        f"{input_path}:{line_number}: unknown chromosome {chrom!r}"
                    )
                if start < 0 or end <= start or end > chrom_lengths[chrom]:
                    raise ValueError(
                        f"{input_path}:{line_number}: interval {chrom}:{start}-{end} is invalid"
                    )
                key = (chrom_order[chrom], start)
                if key < last_key:
                    raise ValueError(f"{input_path}:{line_number}: input is not sorted")
                last_key = key
                output.addEntries([chrom], [start], ends=[end], values=[value])
    except Exception:
        output.close()
        try:
            os.unlink(output_path)
        except FileNotFoundError:
            pass
        raise
    output.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
