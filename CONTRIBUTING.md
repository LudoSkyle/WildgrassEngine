# Contributing

## Principles

- **English only**: code, comments, docs, commits.
- **No assets**: code and texture-free scenes only. No images, sounds, fonts
  or tilesets.
- **Godot first**: maps, TileSets and scenes are made in Godot's own editor
  and work as they are. Pokémon Studio support is added on top, never instead.
- **Pokémon Studio formats** for game data.
- **Extensible**: configs, replaceable screens, hooks, conventional paths
  (see `docs/design/00-foundation.md`).

## Features

One feature at a time:

1. Write its design in `docs/design/`, get it approved. Read how the
   reference handles the feature, not only what it shows: when it reads
   each resource, how many objects it makes, what it does again at each
   use. The design says it, and the engine does at least as well
   (`docs/design/00-foundation.md`, Performance).
2. Implement it in `addons/wildgrass/`.
3. Test it.
4. Update the wiki's pages (`docs/wiki/`) in the same pull request: each
   class, service, config, hook, screen or setting it adds or changes, on
   the task page a game developer would open (see Docs).
5. If its domain has a spec page (`docs/spec/`), update it in the same pull
   request: a requirement for each behaviour it adds or changes, its
   scenario, the tests that prove it, and why when it differs from the
   reference (see Docs).

## Code

- Statically typed GDScript. Untyped declarations are errors.
- Classes prefixed with `Wg`. A `class_name` only for types a game extends or
  declares; everything else is reached through `Wildgrass` and `preload`.
- A preloaded script's constant starts with `_` (`const _Maps := preload(…)`):
  Godot lets a game's global class of the same name win over it in types, so
  a game's `class_name Weather` would break the engine.
- Never a class name Godot already uses.
- One class per file, `snake_case` file names.
- Signals in the past tense, methods in the imperative.
- Formatted by `gdformat --line-length=100 addons/wildgrass tests` (tabs,
  100 columns); the CI checks it with `--check`. A string too long is cut
  as `("…" + "…")`; a comment is wrapped by hand. A lambda that does
  not fit its line goes in a local variable first: gdformat would spread it
  over lines Godot refuses to parse inside a call.
- Godot's GDScript style guide: its naming and its order of declarations
  (signals, enums, constants, variables public then private, then
  functions). `gdlint addons/wildgrass`, then `gdlint .` in `tests/`,
  check them with the rules of `gdlintrc` and `tests/gdlintrc`
  (`pip install gdtoolkit==4.5.0`); the CI runs both.
- Files under 1000 lines, at most 20 public methods, 6 returns a function,
  10 arguments. A service games call into may keep more public methods,
  a function that is one flat `match` more returns: a
  `# gdlint: disable=` comment says why. Otherwise, split by subject into
  preloaded helpers.

## Tests

- One test, one behaviour, named after what it guarantees.
- No duplicates: check that no other test already covers it.
- No obsolete tests: when behaviour changes, fix or delete them.
- Cover edge cases: empty, missing, wrong type, duplicates, order, limits,
  replacement by a game.
- Only useful tests: each one must be able to fail on a real regression.
- Every claim in a design doc has a test, or leaves the doc.

Run them:

```bash
tools/install_gdunit4.sh
GODOT=/path/to/godot tools/run_tests.sh
GODOT=/path/to/godot tools/run_tests.sh res://tests/walking res://tests/tiles/tiles_test.gd
```

With paths, only those folders and files run.

The CI (`.github/workflows/tests.yml`) runs the whole suite headless on Linux
for every pull request to `develop` and every push to it.

## Docs

- Short, clear, straight to the point. No filler.
- **The wiki is the user guide.** Its pages live in `docs/wiki/`, one file
  per task (`Add-a-map.md` is the page "Add a map"); the `Wiki` workflow
  copies them to the GitHub wiki at each push to `develop`. Never edit the
  wiki on GitHub: the next copy replaces it.
- **Every feature pull request updates its pages**: a new page for a new
  task, the existing ones for what changed, and `_Sidebar.md` for a new page.
  A page opens with "This page covers …", then "> **Example:** …", a
  concrete situation of a game; then Principle, Where things go, Steps,
  and the reference tables. Links to other pages are their file names
  without `.md`. Every example is checked against the code and run.
- `python3 tools/check_wiki.py` checks the pages: their first lines, their
  links, every `Wg…` class and `Wildgrass.…` call they name, and that each
  class, service, hook, screen and `wildgrass/…` setting of the engine is on
  a page. The CI runs it on every pull request.
- The README says what the engine is, its status and how to install it,
  and sends to the wiki. It teaches nothing the wiki does not: a feature
  updates its wiki pages, and the README's status once it is done.
- `docs/design/` holds each feature's design: why and how it works inside.
- **The spec states what the engine does today.** `docs/spec/` has a page
  by domain (trainers only, for now): short requirements, each with an ID,
  a "Given … when … then …" scenario, the tests that prove it, and a "Why"
  where the engine differs from the reference or a choice was made. A
  feature pull request in a domain that has a page updates it; one whose
  domain has none does not add one yet. Its form: `docs/spec/README.md`.
  `python3 tools/check_spec.py` checks that each requirement cites a test
  and that each test cited exists; the CI runs it.

## Git

- Work on `develop`; one branch and one commit per pull request.
- Commit titles: `type(scope): imperative message` (`feat`, `fix`,
  `refactor`, `docs`, `test`, `chore`).
