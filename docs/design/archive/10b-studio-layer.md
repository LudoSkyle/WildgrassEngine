# Feature 10 bis — The Studio layer

Status: implemented.

The engine does not depend on Pokémon Studio. Its configs, texts and data are
its own, made with Godot's editor. A Studio project still runs as it is,
through a layer of its own: it recognises the project, reads Studio's files,
and turns them into the engine's settings and data, through the engine's
public API. What Studio can describe is a floor, never a ceiling: a game goes
as far as the engine goes, Studio or not.

Before it, Studio was mixed into the core: configs with Studio's names and
format in Studio's folder, items and quests read from Studio's JSON by their
services, the bag's pockets numbered as Studio's sockets, the engine's labels
written as Studio's text lines. This feature moved all of it into the layer.
No game ran on the engine yet: nothing is kept for older layouts.

## The core, without Studio

**Configs** are in the project's `config` folder (paths, `res://config/`), one
per name, as a Godot resource (`save.tres`, edited in the inspector) or as
JSON (`save.json`), the resource winning. JSON keys are the fields' own
names, and problems name them (`path_cells`, `letters_per_second`).

| Config | Fields |
|---|---|
| `display` | `resolution`, `window_scale`, `fullscreen` |
| `log` | unchanged |
| `language` | `default`, `choosable` (codes), `names` (each written in its language) |
| `bag` | `pockets` (`{id, name, reveal}`), `max_count`, `max_money`, `reveal_seconds` |
| `save` | `slots` (0: no limit, 1: a single game), `file` (`saves/game`), `save_anywhere` |
| `options` | `order` |
| `map`, `movement`, `dialogue` | unchanged, snake_case keys |
| `studio` | `columns`: the Studio layer's (below) |
| `title` | feature 11 |

- A plugin gives values for a config with `Wildgrass.config.add_source(name,
  callable)`: the callable returns a dictionary of fields, applied over the
  defaults; the project's own file is applied last, field by field.
  `is_given(name)`: a file or a source gives values; a given `display`
  config is applied at start even over Godot's window settings.
- The engine writes none of its words: each is a **key** (`wg.menu.bag`,
  `wg.options.text_speed`), shown through `Wildgrass.texts.label(text,
  values)`: Godot's translations, then placeholders. A game gives their text
  as any Godot text; a message's own `values` are labels too. `{text:…}`, and its fallback syntax, leave the
  core.
- `Wildgrass.texts.add_placeholder(name, callable)`: a plugin adds a
  placeholder (`{name:argument}`); the filter hook `text_tokens(text)` lets
  it rewrite a text before placeholders are read.
- **Items** are `WgItem` resources, registered by the game or found as
  `res://items/<id>.tres` (paths, `items`) the first time they are asked for.
  `Wildgrass.items.add_source(callable, lister)`: another origin, given an
  id the engine does not have, returning a `WgItem` or null; `lister` lists
  its ids (Studio's, by their files).
- **Quests** are `WgQuest` resources, registered or found in
  `res://quests/*.tres` (paths, `quests`).
  `Wildgrass.quests.add_source(callable)` gives others: the callable returns
  an array of quests.
- The bag's default pockets are the engine's: Items, Medicine, Poké Balls,
  TMs, Berries, Key Items (revealed), named by keys, with no Studio number.
- The engine's own default for saves: `user://saves/game-1.json`, a single
  game `saves/game.json`.

## The layer

`addons/wildgrass/studio/`, an import module (foundation: Import modules):
`studio/wildgrass_module.gd` declares it, `Wildgrass.module(&"studio")`
finds it and its `service` is the layer, `WgStudioService` (a game may
replace it: setting `wildgrass/services/studio`). It turns itself on when
the project is a Studio project (`project.studio` in the folder of paths
`studio`, `res://`), or by the project setting `wildgrass/studio/enabled`
(`auto`, `on`, `off`), before any config is read, and only calls the core's
public API. It installs once; `uninstall()` takes back the labels'
translations (tests, a project switched). Studio's data folder is paths
`data`, `res://Data/`; both kinds of folder are the module's. Its `studio`
config is declared by its texts, not by the engine. Its editor side,
`studio/wildgrass_editor.gd`, keeps Studio's text files as files.

**Configs** (`Data/configs/*.json`, Studio's keys, the others and `klass`
ignored), each a source of an engine config:

| Studio | Engine |
|---|---|
| `display_config`: `gameResolution`, `windowScale`, `isFullscreen` | `display`: `resolution`, `window_scale`, `fullscreen` |
| `language_config`: `defaultLanguage`, `choosableLanguageCode`, `choosableLanguageTexts` | `language`: `default`, `choosable`, `names` |
| `save_config`: `maximumSave`, `baseFilename`, `isCanSaveOnAnySave` (`saveKey` set: logged) | `save`: `slots`, `file`, `save_anywhere` |
| `game_options_config`: `order` (its `volume` as the three volumes, `screen_scale` left out, `language` added last) | `options`: `order`, with Studio's `message_speeds` (1, 2, 3) and `message_speed` (3); `dialogue`: `letters_per_second` (60) |
| `settings_config`: `maxBagItemCount` | `bag`: `max_count` |
| `scene_title_config`, `infos_config` | `title` (feature 11) |

A file that is not a JSON object is logged. A Studio key the engine has no
use for yet is read when its feature comes: `introMovieMapId` with maps, the
Pokémon settings with the party.

**Texts** (`Data/Text/Dialogs/*.csv`), the layer's `texts`:

- read as data, in the current language: `line(file, line)`,
  `file_lines(file)`, `cells(file, line)`. The current language's column,
  else the fallback locale's, else the first with a text; a cell Studio left
  untranslated (`[~ 0]`) is empty; `fr_FR` reads `fr`; a column differing
  from the Godot locale is mapped by the `studio` config's `columns`
  (`{"ja": "kana"}`); an `index` column first is not a language, and an
  empty line keeps its number. The import of Studio's events reads them
  through the same reader (`studio_dialog_files.gd`), so a line number names
  the same words in both. A missing file or line gives `""`, logged once. The
  module's editor side keeps these files as files (*Keep File*), not
  translations;
- `{text:file:line}` in any text: a placeholder the layer adds;
- Studio's codes, rewritten by the `text_tokens` hook as the import of
  Studio's events writes them (`studio_codes.gd`, one converter for both
  and for the labels below): `[VAR PKNICK(0001)]` → `{pknick_1}`,
  `[VAR NAME]` → `{name}`; a token of digits alone (a format code),
  `[VAR ITEMPLUR0]` and `[VAR iCOLOR2(0001)]` show nothing; a plural branch
  `[VAR NUMBRNCH(000n,PPSS)]` → `{plural_n?more|one}`, a gender branch
  `[VAR GENDBR(00FF,GGBB)]` → `{flag:switch_1?girl|boy}`; `[WAIT n]` →
  `[pause=n/60]`;
- the engine's keys shown with Studio's words: at install, the layer makes
  a Godot translation per column from a table of the engine's keys and their
  Studio lines (`wg.menu.bag` → `100014:2`, `wg.options.text_speed` →
  `100042:3`…), so a Studio project reads "Sac" without the core knowing
  why. A key Studio has no line for is the game's to give, as in a Godot
  project ([the keys](../../spec/texts.md#every-key-the-engine-writes) say which).

**Items** (`Data/Studio/items/<dbSymbol>.json`): a source of the items
service, turned into `WgItem` as before (`klass` → `kind`, `isLimited` →
`consumed`, `socket` → pocket, icon from `graphics/icons/`; name,
description and plural `{text:…}` of files `100012`, `100013`, `9001`).
Studio's pockets, in Studio's order, their names from Studio's texts
(`{text:100015:4}`…), become the bag config's pockets; the socket numbers
stay in the layer.

**Quests** (`Data/Studio/quests/*.json`): a source of the quests service,
read as before (names `{text:100045:<id>}`, descriptions
`{text:100046:<id>}`), each numbered by Studio's `id`, a Pokémon to catch
asked by its species and conditions (feature 7). The data importer writes
them into `res://quests/` (`write_quests`), their names and descriptions
keyed (`quest.<id>.name`, `.description`), for a game that is not a Studio
project. **The quests' banner**: the `quest_banner` config, from the look
(`quest/quest_bg`, colours 13 and 12 of `_colors.png`, font 0); the maps
importer copies the picture and writes the config with the look's.

**Species and types** (`Data/Studio/pokemon`, `types`): sources of the
species and types services (feature 12). **Pokédexes**
(`Data/Studio/dex`): the Pokédex service's, the regional one shown first
(feature 13). **Wild groups** (`Data/Studio/groups`): encounter tables
found by id (feature 14). **Sound design** (`sound_design_config`,
`scene_title_config`'s `bgmName`): the `audio` config and the title's music
(feature 15).

**Keys** (`studio_keys.gd`): Studio's buttons are the Godot actions the
engine already takes for them (A `ui_accept`, B `ui_cancel`, X
`ui_focus_next`, Y `ui_focus_prev`, the directions `ui_up`…). Each gets
Studio's keyboard keys, by their place on the keyboard (Z Q S D on an
AZERTY keyboard are W A S D), Godot's own kept:

| Button | Keys added |
|---|---|
| A | C, Space, Enter, numpad Enter |
| B | X, Backspace, Escape, left Shift |
| X | V, Menu, numpad 3 |
| Y | B, numpad 1, right Shift |
| directions | arrows, W A S D, numpad 8 2 4 6 |

On the map, the `movement` config's `menu` is an action of its own, `menu`:
V, Studio's X, and Escape, as in Pokémon Mirage (Escape closes the menu
too, as B). Its `run` is B held (`ui_cancel`); `shortcuts` stays Y. A
Studio project gets the keys in Godot's input map as the layer installs
(taken back by `uninstall()`); the map importer writes them into a Godot
project's `project.godot` (Project Settings > Input Map), only what an
action lacks, so a project imported again is left as it is. Studio's
screen to change the keys (F1) is a feature of its own, later; the
gamepad's buttons are Godot's.

**Maps** are imported once into Godot scenes: feature 10 ter
(`10c-studio-maps.md`). **Later**, with their features: zones, the
introduction map, music.

## A Studio project and a game's own

A Studio project needs nothing more: it runs. A game made in Godot never
meets the layer. A Studio project that grows past Studio adds its own: a
config file in `res://config/` wins over Studio's values field by field, an
item in `res://items/` over Studio's, a screen of its own over the engine's.

## Steps

1. Configs: the `config` folder, resources and JSON, sources, the engine's
   names and fields.
2. Texts: keys of the engine's words, placeholders and the tokens hook added by plugins.
3. Items and quests: folders of resources, sources; the engine's pockets.
4. The layer: recognising a project, configs, texts and labels, items and
   pockets, quests; the editor keeping Studio's text files.
5. Docs: this one implemented, the earlier ones without Studio in the core.

## Tests

The core's tests use no Studio file. The layer's, in `tests/studio/`, make
their sandbox a small Studio project (`tests/studio/support/studio_project.gd`) and
install the layer on their own services.
Covered: the config registry's sources over the defaults and the project's
file over them field by field, a resource winning over its JSON, one of
another class ignored; items registered, else resources of the items folder,
else a source's, the engine's pockets by default; quests registered, else in
the quests folder, else a source's; placeholders a plugin adds, the tokens
hook, labels translated then filled. The layer: a project recognised by its
file unless the setting says otherwise, Studio's configs becoming the
engine's, the project's own winning field by field, a save key and a broken
file logged, Studio's pockets in Studio's order with their names, the
engine's labels in Studio's words until uninstalled, installed once, a Godot
project never meeting it; Studio's texts in the current language, a regional
locale, a mapped column, the fallback locale then the first column,
untranslated cells, whole files, read once, missing files and lines logged
once, set to *Keep File*, `{text:…}` and tokens in any text; Studio items read
once on demand, icons loaded when shown and a missing one reported once, a
game's item winning; Studio quests read, their names following the language,
played like any other, a game's winning, bad files logged, numbered, a
Pokémon to catch asked each way Studio writes it, the banner's look from
the palette (none too small), the project giving it; quests written by the
data importer, keyed, the Pokémon asked kept.
