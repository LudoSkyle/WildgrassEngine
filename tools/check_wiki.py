#!/usr/bin/env python3
"""Checks the wiki's pages (docs/wiki/) against the engine's code.

Usage: python3 tools/check_wiki.py   (from anywhere; exits 1 on a problem)

- Each task page opens with "This page covers …" and, two lines below, its
  "> **Example:** …" sentence.
- Each link to another page names a page that exists.
- Each `Wg…` class named is a class of the engine, and each
  `Wildgrass.<service>.<member>` and `Wg<Class>.<member>` a member of it.
- Every class of the engine, every service and `wildgrass/…` project setting
  is named on at least one page: a feature that adds one adds its page in
  the same pull request.
- The lists that say they are whole are the code's, entry for entry, both
  ways: the services (replaceable or not), configs, folders and project
  settings of "Configure the engine", the screens of "Replace a screen", the
  hooks and the engine's own handlers of "Hook into the engine". They are
  read from the calls that register them (`make()`, `register()`,
  `hooks.add()`…); a name one of these calls gives in a way this script
  cannot read is a problem too, never skipped.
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
SERVICE_RE = re.compile(r"^(?:@\w+\([^)]*\) )?var ([a-z]\w*): (_?[A-Z]\w+)", re.M)
SETTING_RE = re.compile(r"\"(wildgrass/[a-z_]+/[a-z_]+)\"")
LINK_RE = re.compile(r"\]\(([^)\s]+)\)")
API_RE = re.compile(r"\bWildgrass\.(\w+)(?:\.(\w+))?")
CLASS_USE_RE = re.compile(r"\b(Wg[A-Z]\w*)(?:\.(\w+))?(?:\.([A-Z][A-Z0-9_]*)\b)?")
ENUM_RE = re.compile(r"^enum (\w+) \{([^}]*)\}", re.M)
# The calls that register what the wiki lists.
MADE_RE = re.compile(r"(?<!func )\bmake\((?=\s*&\")")
HOOK_CALL_RE = re.compile(r"\b\w*hooks\.(run|filter|add)\(")
SCREEN_CALL_RE = re.compile(r"\b\w*screens\.register\(")
REGISTER_RE = re.compile(r"\.register\(")
FOLDER_RE = re.compile(r"^\t&\"(\w+)\": \"([^\"]+)\",$", re.M)
STRING_RE = re.compile(r"&?\"([^\"]*)\"")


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


class Calls:
    """The calls of the engine's code, and the names they give."""

    def __init__(self, sources: dict[str, str]) -> None:
        # Without the comment lines, which name calls too.
        self.sources = {
            path: re.sub(r"^\s*#[^\n]*", "", source, flags=re.M) for path, source in sources.items()
        }
        self.named = {
            found.group(1): path
            for path, source in self.sources.items()
            if (found := CLASS_RE.search(source))
        }
        self.problems: list[str] = []

    def of(self, call_re: re.Pattern) -> list[tuple[str, re.Match, list[str]]]:
        """Each call `call_re` finds, up to its "(": its file, the match, its arguments."""
        return [
            (path, call, arguments(source, call.end()))
            for path, source in self.sources.items()
            for call in call_re.finditer(source)
        ]

    def names(self, path: str, call: re.Match, word: str) -> list[str]:
        """What `word`, an argument of `call`, names: a string, a constant's
        value, or one string for each turn of the loop the call is in."""
        found = self._value(path, word)
        if found is not None:
            return [found]
        built = re.fullmatch(r"(?:StringName\()?\"(\w*)\" \+ (\w+)\)?", word)
        built = built or re.fullmatch(r"\"([^\"%]*%s[^\"%]*)\" % (\w+)", word)
        if built is not None:
            turns = re.findall(
                rf"\bfor {built.group(2)}(?:: \w+)? in \[([^\]]*)\]:", self.sources[path][: call.start()]
            )
            if turns:
                shape = built.group(1) if "%s" in built.group(1) else built.group(1) + "%s"
                return [shape % turn for turn in STRING_RE.findall(turns[-1])]
        line = self.sources[path].count("\n", 0, call.start()) + 1
        self.problems.append(f"{path}:{line}: cannot read the name {word}")
        return []

    def _value(self, path: str, word: str) -> str | None:
        """The string `word` is in the script at `path`, through constants."""
        text = STRING_RE.fullmatch(word)
        if text is not None:
            return text.group(1)
        owner, _, constant = word.rpartition(".")
        if owner:
            loaded = re.search(
                rf"^const {re.escape(owner)} := preload\(\"res://addons/wildgrass/([^\"]+)\"\)",
                self.sources[path],
                re.M,
            )
            path = loaded.group(1) if loaded else self.named.get(owner, "")
        given = re.search(
            rf"^const {re.escape(constant)}(?:: \w+)? :?= (.+)$", self.sources.get(path, ""), re.M
        )
        return self._value(path, given.group(1)) if given else None


def arguments(source: str, start: int) -> list[str]:
    """The arguments of the call whose "(" ends at `start`."""
    found, depth, quoted, last = [], 0, False, start
    for at in range(start, len(source)):
        char = source[at]
        if char == '"' and source[at - 1] != "\\":
            quoted = not quoted
        elif quoted:
            continue
        elif char in "([{":
            depth += 1
        elif char in ")]}" and depth:
            depth -= 1
        elif char == ")" or (char == "," and not depth):
            found.append(source[last:at].strip())
            last = at + 1
            if char == ")":
                break
    return [word for word in found if word]


def lists_in_code(sources: dict[str, str], settings: set[str]) -> tuple[dict, list[str]]:
    """What the engine registers: (page, heading) -> its entries; and what
    could not be read. An entry is a name, or a name and what it is."""
    calls = Calls(sources)
    made = {name for path, call, args in calls.of(MADE_RE) for name in calls.names(path, call, args[0])}
    services = {name for name, _type in SERVICE_RE.findall(sources["core/services/services.gd"])}
    hooks: dict[str, set] = {"run": set(), "filter": set()}
    handlers: dict[bool, set] = {False: set(), True: set()}
    for path, call, args in calls.of(HOOK_CALL_RE):
        named = calls.names(path, call, args[0])
        if call.group(1) == "add":
            own = calls.names(path, call, args[1])
            handlers[path.startswith("studio/")] |= {(hook, name) for hook in named for name in own}
        else:
            hooks[call.group(1)] |= set(named)
    configs = {
        (name, args[1])
        for path, call, args in calls.of(REGISTER_RE)
        # The only `register()` of a name, a class and a file.
        if len(args) == 3 and STRING_RE.fullmatch(args[2])
        for name in calls.names(path, call, args[0])
    }
    screens = {
        (name, scene.removeprefix("res://addons/wildgrass/"))
        for path, call, args in calls.of(SCREEN_CALL_RE)
        for name, scene in zip(calls.names(path, call, args[0]), calls.names(path, call, args[1]))
    }
    folders = sources["core/paths/paths.gd"].split("const DEFAULTS", 1)[1].split("\n}", 1)[0]
    kept = {"paths/<kind>", "services/<name>", "screens/<id>"}
    kept |= {
        name.removeprefix("wildgrass/")
        for name in settings
        if name.split("/")[1] not in ("paths", "services", "screens")
    }
    return {
        ("Configure-the-engine", "Replaceable services"): made,
        ("Configure-the-engine", "Services not replaceable"): services - made,
        ("Configure-the-engine", "Every config"): configs,
        ("Configure-the-engine", "The folders"): set(FOLDER_RE.findall(folders)),
        ("Configure-the-engine", "Every project setting"): kept,
        ("Replace-a-screen", "Every screen"): screens,
        ("Hook-into-the-engine", "Run hooks"): hooks["run"],
        ("Hook-into-the-engine", "Filter hooks"): hooks["filter"],
        ("Hook-into-the-engine", "The engine's own handlers"): handlers[False],
        ("Hook-into-the-engine", "The Studio module's handlers"): handlers[True],
    }, calls.problems


def list_in_wiki(text: str, heading: str) -> set | None:
    """The entries `text` lists under `heading`, as `lists_in_code` gives
    them: a table's rows, or the words of a line that starts with one."""
    section = re.search(rf"^##+ {re.escape(heading)}\n(.*?)(?=^#|\Z)", text, re.M | re.S)
    if section is None:
        return None
    lines = section.group(1).split("\n")
    rows = [re.split(r"(?<!\\)\|", line)[1:-1] for line in lines if line.startswith("|")][2:]
    if not rows:
        return {word for line in lines if line.startswith("`") for word in re.findall(r"`(\w+)`", line)}
    if heading == "Every project setting":
        cells = [row[0].strip().strip("*").replace("&lt;", "<").replace("&gt;", ">") for row in rows]
        return {cell.removeprefix("wildgrass/") for cell in cells if cell.startswith("wildgrass/")}
    words = [[re.findall(r"`([^`]+)`", cell) for cell in row] for row in rows]
    if heading.endswith("hooks"):
        return {name for row in words for name in row[0]}
    if heading.endswith("handlers"):
        return {
            (hook, name)
            for row in words
            for hook in row[0]
            for name in row[1]
            if name.startswith("wildgrass_")
        }
    return {(name, (row[1] or [""])[0]) for row in words for name in row[0]}


def check_lists(sources: dict[str, str], settings: set[str], pages: dict[str, str]) -> list[str]:
    """The wiki's whole lists against the code's, both ways."""
    lists, problems = lists_in_code(sources, settings)
    for (page, heading), code in lists.items():
        wiki = list_in_wiki(pages.get(page, ""), heading)
        if wiki is None:
            problems.append(f"{page}: no list '{heading}'")
            continue
        for entries, wrong in ((code - wiki, "lacks"), (wiki - code, "has, not in the engine:")):
            for entry in sorted(entries):
                said = entry if isinstance(entry, str) else ", ".join(entry)
                problems.append(f"{page}: the list '{heading}' {wrong} {said}")
    return problems


def main() -> int:
    sources = scripts()
    known = classes(sources)
    values = enums(sources)
    main_script = sources["wildgrass.gd"]
    services = {name: kind for name, kind in SERVICE_RE.findall(main_script) if kind.startswith("Wg")}
    autoload = {next(g for g in m.groups() if g) for m in MEMBER_RE.finditer(main_script)}
    code = "\n".join(sources.values())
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
        f"no page names the setting '{word}'"
        for word in sorted(settings)
        if not re.search(rf"(?<![\w/]){re.escape(word)}(?![\w/])", everything)
    ]
    problems += check_lists(sources, settings, pages)
    for problem in problems:
        print(problem)
    print(f"{len(pages)} pages, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
