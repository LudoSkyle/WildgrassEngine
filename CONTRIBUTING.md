# Contributing

## Principles

- **English only**: code, comments, docs, commits.
- **Godot first**: everything works with Godot's own tools alone: maps,
  TileSets and scenes are made in Godot's editor and work as they are. The
  core has its own configs, names and resources. Pokémon Studio is a layer
  on top, never a dependency: everything that reads Studio lives in
  `addons/wildgrass/studio/`, and removing that folder leaves an engine
  that works.
- **No assets and no words in the engine**: no images, sounds, fonts or
  tilesets, and no text shown to the player. The engine names its words
  with `wg.*` keys; the game gives the words.
- **Everything the reference handles, the engine handles.** A feature of a
  Studio project lost on import is a change to the engine, never a
  workaround in the game.
- **Better than the reference where it is wrong**, but what it shows
  (places, durations, data, texts) stays exact. The spec's "Why" says where
  the engine chose otherwise.
- **Performance**: never slower than the reference, faster where it can
  be. Nothing heavy is read again at each use (fonts, textures, themes,
  screens' scenes are built once and kept). A screen opens at once,
  reading no list: data is read as the game starts. Measure the first use
  in a fresh process.
- **Every look can be changed**: a game changes how each feature looks
  through its configs or by replacing its scenes.
- **One tool per subject**: before adding a service, a key or a save part,
  look for the one that exists (`story` for state, `bag` for items…) and
  use it.
- **Extensible**: configs, replaceable screens, hooks, conventional paths
  ([Foundation](docs/spec/foundation.md)).

## Features

One feature at a time:

1. **Propose it** in `docs/design/` (see [its README](docs/design/README.md))
   and get it approved by Ludovic. Read how the reference handles the
   feature, not only what it shows: when it reads each resource, how many
   objects it makes, what it does again at each use. The proposal says it,
   and the engine does at least as well.
2. **Build it** in `addons/wildgrass/` (what reads Studio in `studio/`),
   with its tests.
3. **In the same pull request**:
   - its spec page (`docs/spec/`): a requirement for each behaviour it adds
     or changes, its scenario, the tests that prove it, and why when it
     differs from the reference (see Docs);
   - its wiki pages (`docs/wiki/`): each class, service, config, hook,
     screen or setting it adds or changes, on the task page a game maker
     would open (see Docs);
   - its proposal moved to `docs/design/archive/`.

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
- The CI warns about a script over 800 lines (gdlint refuses 1000): split
  it by subject before adding code, and a split brings every file under 800.

## Tests

- **Every test passes, all the time.** Before a push, run the folders the
  change touches (and those of what calls it); the CI runs the whole suite
  before a merge. Something already broken is fixed too.
- One test, one behaviour, named after what it guarantees.
- No duplicates: check that no other test already covers it.
- No obsolete tests: when behaviour changes, fix or delete them.
- Cover edge cases: empty, missing, wrong type, duplicates, order, limits,
  replacement by a game.
- Only useful tests: each one must be able to fail on a real regression.
  Each feature is checked by mutation: every change made to its code is
  caught by a test.
- **Every requirement in the spec has a test**, or leaves the spec.
- **Both paths**: a plain Godot project and a Studio project.
- Everything runs `--headless`: no window. To reproduce what a 60 Hz
  screen shows, add `--fixed-fps 60`.
- Measure cold: a load or a first opening is measured in a fresh process,
  or a slow read goes unseen.

Run them:

```bash
tools/install_gdunit4.sh
GODOT=/path/to/godot tools/run_tests.sh
GODOT=/path/to/godot tools/run_tests.sh res://tests/walking res://tests/tiles/tiles_test.gd
```

With paths, only those folders and files run.

The CI (`.github/workflows/tests.yml`) runs the whole suite headless on Linux
for every pull request to `develop` and every push to it, in four parts side
by side (`tools/test_shard.py`), beside the format, lint, spec and wiki
checks. A pull request that changes only `docs/` runs the checks alone.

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
  links, every `Wg…` class and `Wildgrass.…` call they name, that each
  class, service and `wildgrass/…` setting of the engine is on a page, and
  that the whole lists (services, configs, folders, settings, screens, hooks,
  the engine's own handlers) are the code's, entry for entry. The CI runs it
  on every pull request.
- The README says what the engine is, its status and how to install it,
  and sends to the wiki. It teaches nothing the wiki does not: a feature
  updates its wiki pages, and the README's status once it is done.
- `docs/design/` holds the proposals not built yet; a proposal goes to
  `docs/design/archive/` once its feature is merged.
- **The spec states what the engine does today**, and is its truth.
  `docs/spec/` has a page by domain: short requirements, each with an ID,
  a "Given … when … then …" scenario, the tests that prove it, and a "Why"
  where the engine differs from the reference or a choice was made. A
  page stands on its own: it links to the wiki, never to a design. A
  feature pull request updates the page of its domain. Its form:
  `docs/spec/README.md`. `python3 tools/check_spec.py` checks the pages;
  the CI runs it.

## Godot pitfalls

- A lambda that captures `self` in a `RefCounted` makes a cycle, so a
  leak: use a method instead.
- A `load_threaded_request` must be collected by `load_threaded_get`, even
  when it failed, or it leaks; Godot does not end cleanly with a request
  still running (read errors, leaks, a crash or a hang). The maps collect
  every request they made before they go (`maps/maps.gd`).
- Godot 4.7.2 can leak a load record (`ResourceLoader::LoadToken`, a
  `RefCounted` at count 0 at exit) when a resource is collected between
  "loaded" and the loader thread's `unreference()`; scenes whose scripts
  compile in Godot's threads almost always do, a data file a few times in
  a thousand. The engine reads its screens and its data with `load()` in
  threads of its own (`core/screens/screen_registry.gd`,
  `core/data/file_reader.gd`).
- `JSON.stringify` sorts the keys unless told not to; the order of a
  Studio file matters (`save/save.gd` keeps it).
- A `Button` draws no text shadow: choices with a shadow write their text
  in a child `Label` (`studio/look/studio_message_box.gd`).
- `FontFile.load_dynamic_font` accepts a path that does not exist: check
  the file first (`studio/look/studio_look.gd`).
- A method named `_set` replaces `Object._set`; a service's `get()` clashes
  with `Object.get`: name them otherwise.
- `Input.action_press` sends no input event, so nothing listening for one
  (a message box waiting for a key) hears it: use
  `Input.parse_input_event` with an `InputEventAction`.
- A `--headless` probe runs faster than real time: count frames or ticks,
  not seconds, or add `--fixed-fps 60`.

## Git

- Work on `develop`; one branch and one commit per pull request.
- Commit titles: `type(scope): imperative message` (`feat`, `fix`,
  `refactor`, `docs`, `test`, `chore`).
