#!/usr/bin/env python3
"""Checks the spec's pages (docs/spec/) against the engine's tests.

Usage: python3 tools/check_spec.py   (from anywhere; exits 1 on a problem)

- Each page opens with "# <its domain>", then a line that starts with
  "This page states ", and holds at least one requirement.
- Each requirement is a "### <ID> <statement>" heading, the ID made of the
  page's prefix and three digits ("TRN-012"), one prefix a page, each ID
  used once across every page. Any other "###" heading is an error.
- Each requirement has at least one scenario ("- **Given** … **when** …
  **then** …") and a "Tests:" line, unless its body is only a pointer,
  "See MAP-012." (a requirement another page owns): each ID it names
  exists and is no pointer itself.
- Each requirement cites at least one test, unless it sits in a "## Pending"
  section (a behaviour whose pull request is not merged yet).
- Each test cited anywhere, `tests/…_test.gd::test_…`, names a file that
  exists and a function defined in it.
- Each relative link names a file that exists, and no link leads to a
  design (docs/design/): the spec stands on its own.
- Each ID named in a page's text ("TRN-049") is a requirement of the spec.
- Each page is listed in the README's domains.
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
POINTER_RE = re.compile(r"^See ([A-Z]{2,4}-\d{3}(?:(?:, | and )[A-Z]{2,4}-\d{3})*)\.$")
ID_RE = re.compile(r"\b([A-Z]{2,4}-\d{3})\b")
DESIGN = (ROOT / "docs" / "design").resolve()


def is_design(page: pathlib.Path, target: str) -> bool:
    """Whether a link leads to a design: docs/design/, by path or by URL."""
    if re.match(r"[a-z]+:", target):
        return "/docs/design/" in target
    resolved = (page.parent / target.split("#")[0]).resolve()
    return resolved == DESIGN or DESIGN in resolved.parents


def pointer(body: list[str]) -> list[str] | None:
    """The IDs a requirement points to when its body is only "See <ID>.";
    None otherwise."""
    lines = [line for line in body if line.strip()]
    if len(lines) != 1:
        return None
    match = POINTER_RE.match(lines[0])
    return ID_RE.findall(match.group(1)) if match else None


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
    # Each pointer's ID -> the IDs it points to; each ID named in a text.
    pointers: dict[str, list[str]] = {}
    named: list[tuple[str, str]] = []
    pages = {path.stem: path for path in sorted(SPEC.glob("*.md"))}
    for page, path in pages.items():
        text = path.read_text(encoding="utf-8")
        lines = text.split("\n")
        for target in LINK_RE.findall(text):
            if is_design(path, target):
                problems.append(f"{page}: a link to '{target}', a design; the spec stands on its own")
                continue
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
        for line in lines:
            if not line.startswith("### "):
                named.extend((page, each) for each in ID_RE.findall(line))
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
            targets = pointer(each["body"])
            if targets is not None:
                pointers[each["id"]] = targets
                continue
            if not any(SCENARIO_RE.match(item) for item in items(each["body"])):
                problems.append(f"{where} has no '- **Given** … **when** … **then** …'")
            tests = [line for line in each["body"] if line.startswith("Tests:")]
            if not tests:
                problems.append(f"{where} has no 'Tests:' line")
            elif not each["pending"] and not TEST_RE.search("\n".join(tests)):
                problems.append(f"{where} cites no test")
    listed = set(re.findall(r"\]\(([\w-]+)\.md\)", pages["README"].read_text(encoding="utf-8")))
    for page in pages:
        if page not in NOT_DOMAINS and page not in listed:
            problems.append(f"{page}: not listed in README.md's domains")
    for source, targets in pointers.items():
        for target in targets:
            if target not in seen:
                problems.append(f"{seen[source]}: {source} points to {target}, which is no requirement")
            elif target in pointers:
                problems.append(f"{seen[source]}: {source} points to {target}, itself a pointer")
    for page, each in named:
        if each.split("-")[0] in owners and each not in seen:
            problems.append(f"{page}: names {each}, which is no requirement")
    for problem in problems:
        print(problem)
    print(
        f"{count} requirements, {len(pointers)} pointing to another, {pending} pending,"
        f" {len(problems)} problems"
    )
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
