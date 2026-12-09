#!/usr/bin/env python3
"""Checks the spec's pages (docs/spec/) against the engine's tests.

Usage: python3 tools/check_spec.py   (from anywhere; exits 1 on a problem)

- Each page opens with "# <its domain>", then a line that starts with
  "This page states ", and holds at least one requirement.
- Each requirement is a "### <ID> <statement>" heading, the ID made of the
  page's prefix and three digits ("TRN-012"), one prefix a page, each ID
  used once across every page. Any other "###" heading is an error.
- Each requirement has at least one scenario ("- **Given** … **when** …
  **then** …") and a "Tests:" line.
- Each requirement cites at least one test, unless it sits in a "## Pending"
  section (a behaviour whose pull request is not merged yet).
- Each test cited anywhere, `tests/…_test.gd::test_…`, names a file that
  exists and a function defined in it.
- Each relative link names a file that exists.
"""

import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SPEC = ROOT / "docs" / "spec"
# Pages that state no requirement: how a page is made.
NOT_DOMAINS = {"README"}

REQUIREMENT_RE = re.compile(r"^### ([A-Z]{2,4})-(\d{3}) (\S.*)$")
TEST_RE = re.compile(r"`(tests/[\w/]+\.gd)::(\w+)`")
SCENARIO_RE = re.compile(r"^- \*\*Given\*\* .+\*\*when\*\* .+\*\*then\*\* ", re.I)
LINK_RE = re.compile(r"\]\(([^)\s]+)\)")


def functions(path: pathlib.Path, cache: dict[pathlib.Path, set[str] | None]) -> set[str] | None:
    """The functions a test file defines; None if there is no such file."""
    if path not in cache:
        cache[path] = (
            set(re.findall(r"^func (\w+)\(", path.read_text(encoding="utf-8"), re.M))
            if path.is_file()
            else None
        )
    return cache[path]


def requirements(text: str) -> list[dict]:
    """Each requirement of a page: its ID, its line, whether it is pending,
    and its lines up to the next heading."""
    found: list[dict] = []
    pending = False
    for number, line in enumerate(text.split("\n"), 1):
        if line.startswith("## "):
            pending = line.startswith("## Pending")
            found.append({"id": None})
        elif line.startswith("### "):
            match = REQUIREMENT_RE.match(line)
            found.append(
                {
                    "id": f"{match.group(1)}-{match.group(2)}" if match else None,
                    "prefix": match.group(1) if match else None,
                    "line": number,
                    "heading": line,
                    "pending": pending,
                    "body": [],
                }
            )
        elif found and "body" in found[-1]:
            found[-1]["body"].append(line)
    return [each for each in found if "heading" in each]


def items(body: list[str]) -> list[str]:
    """Each list item of a requirement, its wrapped lines joined."""
    found: list[str] = []
    for line in body:
        if line.startswith("- "):
            found.append(line)
        elif line.startswith("  ") and found:
            found[-1] += " " + line.strip()
    return found


def main() -> int:
    problems: list[str] = []
    cache: dict[pathlib.Path, set[str] | None] = {}
    seen: dict[str, str] = {}
    # Each prefix -> the page it belongs to; each page -> its prefix.
    owners: dict[str, str] = {}
    prefixes: dict[str, str] = {}
    count = pending = 0
    pages = {path.stem: path for path in sorted(SPEC.glob("*.md"))}
    for page, path in pages.items():
        text = path.read_text(encoding="utf-8")
        lines = text.split("\n")
        for target in LINK_RE.findall(text):
            if re.match(r"[a-z]+:", target) or target.startswith("#"):
                continue
            if not (path.parent / target.split("#")[0]).exists():
                problems.append(f"{page}: a link to '{target}', which is no file")
        for file, function in TEST_RE.findall(text):
            found = functions(ROOT / file, cache)
            if found is None:
                problems.append(f"{page}: {file} is no file")
            elif function not in found:
                problems.append(f"{page}: {file} has no function {function}")
        if page in NOT_DOMAINS:
            continue
        if not lines[0].startswith("# "):
            problems.append(f"{page}: line 1 must be '# <its domain>'")
        if len(lines) < 3 or not lines[2].startswith("This page states "):
            problems.append(f"{page}: line 3 must start with 'This page states '")
        stated = requirements(text)
        if not stated:
            problems.append(f"{page}: no requirement")
        for each in stated:
            where = f"{page}:{each['line']}"
            if each["id"] is None:
                problems.append(f"{where}: '{each['heading']}' is no '### <ID> <statement>'")
                continue
            where = f"{page}: {each['id']}"
            count += 1
            pending += each["pending"]
            if each["id"] in seen:
                problems.append(f"{where} is used already, on {seen[each['id']]}")
            seen[each["id"]] = page
            owner = owners.setdefault(each["prefix"], page)
            if owner != page:
                problems.append(f"{where}: the prefix {each['prefix']} is {owner}'s")
            own = prefixes.setdefault(page, each["prefix"])
            if own != each["prefix"]:
                problems.append(f"{where}: a page has one prefix, {own}")
            if not any(SCENARIO_RE.match(item) for item in items(each["body"])):
                problems.append(f"{where} has no '- **Given** … **when** … **then** …'")
            tests = [line for line in each["body"] if line.startswith("Tests:")]
            if not tests:
                problems.append(f"{where} has no 'Tests:' line")
            elif not each["pending"] and not TEST_RE.search("\n".join(tests)):
                problems.append(f"{where} cites no test")
    for problem in problems:
        print(problem)
    print(f"{count} requirements, {pending} pending, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
