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
4. Update the README if it changes how the engine is used.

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
- The README is the user guide until a docs site exists: install and usage
  only.

## Git

- Work on `develop`; one branch and one commit per pull request.
- Commit titles: `type(scope): imperative message` (`feat`, `fix`,
  `refactor`, `docs`, `test`, `chore`).
