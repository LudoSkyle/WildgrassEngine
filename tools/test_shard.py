#!/usr/bin/env python3
"""Prints the test files of one part of the suite, for the CI to run the parts
side by side. Usage: tools/test_shard.py PART PARTS (PART from 1 to PARTS).

Each file under tests/ ending in _test.gd goes to exactly one part. The files
are weighed by their number of tests and dealt out heaviest first, each to the
lightest part so far, so that the parts take about as long. The order is fixed
(weight, then path): the same tree always gives the same parts.
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TEST = re.compile(r"^func test_", re.MULTILINE)


def parts(count: int) -> list[list[str]]:
    files = []
    for path in sorted((ROOT / "tests").rglob("*_test.gd")):
        weight = len(TEST.findall(path.read_text(encoding="utf-8")))
        files.append((weight, "res://" + path.relative_to(ROOT).as_posix()))
    files.sort(key=lambda item: (-item[0], item[1]))
    loads = [0] * count
    dealt: list[list[str]] = [[] for _ in range(count)]
    for weight, name in files:
        lightest = loads.index(min(loads))
        loads[lightest] += max(weight, 1)
        dealt[lightest].append(name)
    return dealt


def main() -> int:
    if len(sys.argv) != 3 or not all(arg.isdigit() for arg in sys.argv[1:]):
        print(__doc__.strip().splitlines()[1], file=sys.stderr)
        return 2
    part, count = int(sys.argv[1]), int(sys.argv[2])
    if not 1 <= part <= count:
        print(f"no part {part} of {count}", file=sys.stderr)
        return 2
    for name in sorted(parts(count)[part - 1]):
        print(name)
    return 0


if __name__ == "__main__":
    sys.exit(main())
