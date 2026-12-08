#!/usr/bin/env python3
"""Checks the wiki's pages (docs/wiki/) against the engine's code.

Usage: python3 tools/check_wiki.py   (from anywhere; exits 1 on a problem)

- Each task page opens with "This page covers …" and, two lines below, its
  "> **Example:** …" sentence.
- Each link to another page names a page that exists.
- Each `Wg…` class named is a class of the engine, and each
  `Wildgrass.<service>.<member>` and `Wg<Class>.<member>` a member of it.
- Every class of the engine, every service, hook, screen and `wildgrass/…`
  project setting is named on at least one page: a feature that adds one
  adds its page in the same pull request.
"""

import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
ADDON = ROOT / "addons" / "wildgrass"
WIKI = ROOT / "docs" / "wiki"
# Pages that are not task pages: the welcome page and GitHub's own parts.
NOT_TASKS = {"Home", "_Sidebar", "_Footer"}

CLASS_RE = re.compile(r"^class_name (\w+)", re.M)
EXTENDS_RE = re.compile(r"^extends (\w+)", re.M)
MEMBER_RE = re.compile(
    r"^(?:static )?func (\w+)\(|^(?:@\w+(?:\([^)]*\))?\s+)*(?:static )?var (\w+)"
    r"|^signal (\w+)|^const (\w+)|^enum (\w+)",
    re.M,
)
SERVICE_RE = re.compile(r"^var (\w+): (Wg\w+)", re.M)
HOOK_RE = re.compile(r"hooks\.(?:run|filter)\(\s*&\"(\w+)\"", re.S)
SCREEN_RE = re.compile(r"screens\.register\(\s*&\"(\w+)\"")
SETTING_RE = re.compile(r"\"(wildgrass/[a-z_]+/[a-z_]+)\"")
LINK_RE = re.compile(r"\]\(([^)\s]+)\)")
API_RE = re.compile(r"\bWildgrass\.(\w+)(?:\.(\w+))?")
CLASS_USE_RE = re.compile(r"\b(Wg[A-Z]\w*)(?:\.(\w+))?(?:\.([A-Z][A-Z0-9_]*)\b)?")
ENUM_RE = re.compile(r"^enum (\w+) \{([^}]*)\}", re.M)


def scripts() -> dict[str, str]:
    """Every script of the engine: its path -> its source."""
    return {
        str(path.relative_to(ADDON)): path.read_text(encoding="utf-8")
        for path in sorted(ADDON.rglob("*.gd"))
    }


def enums(sources: dict[str, str]) -> dict[str, dict[str, set[str]]]:
    """Every class_name -> its enums -> their values."""
    found: dict[str, dict[str, set[str]]] = {}
    for source in sources.values():
        named = CLASS_RE.search(source)
        if named is not None:
            found[named.group(1)] = {
                name: {re.split(r"[\s=]", value.strip())[0] for value in body.split(",") if value.strip()}
                for name, body in ENUM_RE.findall(re.sub(r"#[^\n]*", "", source))
            }
    return found


def classes(sources: dict[str, str]) -> dict[str, tuple[str, set[str]]]:
    """Every class_name -> (the class it extends, its own members)."""
    found = {}
    for source in sources.values():
        named = CLASS_RE.search(source)
        if named is None:
            continue
        extends = EXTENDS_RE.search(source)
        members = {next(g for g in match.groups() if g) for match in MEMBER_RE.finditer(source)}
        found[named.group(1)] = (extends.group(1) if extends else "", members)
    return found


def members_of(name: str, known: dict[str, tuple[str, set[str]]], own=False) -> set[str] | None:
    """A class's members and its engine ancestors'; None if one is Godot's,
    unless `own`: only the engine's, for its constants and enums."""
    found: set[str] = set()
    while name in known:
        parent, members = known[name]
        found |= members
        name = parent
    return found if own or name in ("", "RefCounted", "Object") else None


def main() -> int:
    sources = scripts()
    known = classes(sources)
    values = enums(sources)
    main_script = sources["wildgrass.gd"]
    services = dict(SERVICE_RE.findall(main_script))
    autoload = {next(g for g in m.groups() if g) for m in MEMBER_RE.finditer(main_script)}
    code = "\n".join(sources.values())
    hooks = set(HOOK_RE.findall(code))
    screens = set(SCREEN_RE.findall(code))
    settings = set(SETTING_RE.findall(code))

    pages = {path.stem: path.read_text(encoding="utf-8") for path in sorted(WIKI.glob("*.md"))}
    problems: list[str] = []
    for page, text in pages.items():
        lines = text.split("\n")
        if page not in NOT_TASKS:
            if not lines[0].startswith("This page covers "):
                problems.append(f"{page}: line 1 must start with 'This page covers '")
            if len(lines) < 3 or not lines[2].startswith("> **Example:** "):
                problems.append(f"{page}: line 3 must start with '> **Example:** '")
        for target in LINK_RE.findall(text):
            if re.match(r"[a-z]+:", target) or target.startswith("#"):
                continue
            if target.split("#")[0] not in pages:
                problems.append(f"{page}: a link to '{target}', which is no page")
        for service, member in API_RE.findall(text):
            if service not in autoload:
                problems.append(f"{page}: Wildgrass.{service} is not in the engine")
            elif member and service in services:
                found = members_of(services[service], known)
                if found is not None and member not in found:
                    problems.append(f"{page}: Wildgrass.{service}.{member} is not in the engine")
        for name, member, value in CLASS_USE_RE.findall(text):
            if name not in known:
                problems.append(f"{page}: {name} is no class of the engine")
            elif member:
                found = members_of(name, known, member[0].isupper())
                if found is not None and member not in found:
                    problems.append(f"{page}: {name}.{member} is not in the engine")
                elif value and value not in values[name].get(member, {value}):
                    problems.append(f"{page}: {name}.{member}.{value} is not in the engine")

    everything = "\n".join(pages.values())
    named = set(re.findall(r"\bWg[A-Z]\w*", everything))
    problems += [f"no page names the class {name}" for name in sorted(set(known) - named)]
    problems += [
        f"no page names the service Wildgrass.{service}"
        for service in sorted(services)
        if not re.search(rf"\bWildgrass\.{service}\b", everything)
    ]
    problems += [
        f"no page names the {kind} '{word}'"
        for kind, words in (("hook", hooks), ("screen", screens), ("setting", settings))
        for word in sorted(words)
        if not re.search(rf"(?<![\w/]){re.escape(word)}(?![\w/])", everything)
    ]
    for problem in problems:
        print(problem)
    print(f"{len(pages)} pages, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
