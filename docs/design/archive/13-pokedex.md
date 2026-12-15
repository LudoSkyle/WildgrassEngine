# Feature 13 — Pokédex

Status: implemented.

What the player has seen and caught, the Pokédexes that list species in a
region's order, and the screens that show them. It reads the species
(feature 12); encounters (14) and, later, catching call it.

## Seen and caught

```gdscript
Wildgrass.pokedex.see(&"rattata", 1)        # true the first time this form is seen
Wildgrass.pokedex.catch(&"pikachu")         # caught, so seen too
Wildgrass.pokedex.is_seen(&"rattata")       # any form; is_seen(&"rattata", 1): that one
Wildgrass.pokedex.forms_caught(&"rattata")  # [0, 1]
```

- Each species keeps the forms seen and the forms caught; a form caught is
  seen. `see()` and `catch()` return true the first time, signals
  `seen(id, form, first)` and `caught(id, form, first)`. An unknown species
  is refused, logged once (feature 12).
- Everything is recorded, whichever Pokédexes the player has: a species out
  of the region counts nowhere, until a Pokédex that lists it is shown.
- `forget(id)`: as never seen (the debug tools).
- A part of the game (feature 9), `pokedex`: `{"seen": {id: [forms]},
  "caught": {id: [forms]}, "dexes": [ids], "dex": id}`; a new game has
  nothing seen. The `save_summary` hook adds `pokedex`: the species seen in
  the current Pokédex, for the cards.

## Pokédexes

```gdscript
var region := Wildgrass.pokedex.find(&"regional")   # a WgDex
region.number_of(&"bulbasaur")                       # its number in this Pokédex; 0 if not listed
Wildgrass.pokedex.number_of(&"pikachu")              # in the Pokédex shown (the national one by national number); 0 if not listed
Wildgrass.pokedex.seen_count(&"regional")            # species of it seen
Wildgrass.pokedex.caught_count(&"regional")
```

`WgDex` (`Resource`): `id`, `name` (a label), `start` (the first number, 1),
`creatures` (`[{species, form}]`, in order). A species' number is `start`
plus its place in it.

- Registered, else `res://dex/<id>.tres` (paths, `dex`), else a source, as
  species are. A species the list names but the engine does not know is
  logged once and skipped.
- `national`: if no Pokédex has that id, the engine's own, made of every
  species by national number, form 0, each numbered by its national number.
- `entries(id)`: the species of a Pokédex the engine knows, each `{species,
  form, number}`, in order.
- **The player's Pokédexes**: `Wildgrass.pokedex.dexes`, the ids the screen
  offers, in order, from the `pokedex` config's `dexes` (`["national"]`) at a
  new game; `add_dex(id)` gives another (the national one, late in the
  story). `dex`: the one shown, the first by default. Both are saved.

The national Pokédex orders every species by its number: reading the 807
of a Studio project to know their numbers took over a second (seven with
a window) each time the Pokédex opened or a game was saved. The species
folder has an index, `index.json` (id -> number), written by the importer
(`WgSpeciesData.write_index()`); with it, nothing is read to order or
count. Without it, the species are read once. The counts read no species;
the screen reads only those shown with their name.

The reference reads its Pokédexes as it starts. The national one is
ordered once the data is read (`Wildgrass.data.loaded`), not at the first
opening; and a catalog lists its folder once (listing the 807 species'
files took 20 to 30 ms each time). The first opening of the sample's
national Pokédex went from 88-97 ms to 5 ms, the next ones from 51-54 ms
to 4.

## The screens

A replaceable screen, `pokedex` (`WgPokedexScreen`), opened from the pause
menu's `pokedex` entry, before Bag, shown while the `pokedex` config's
`condition` holds (`""`: always).

- **The list**: a row per species of the Pokédex shown, its number and its
  name, marked seen or caught; a species never seen is a row of dashes.
  `hide_after_last_seen` (true): the list stops at the last species seen;
  nothing seen, every row in dashes. With the config's `seen_only`, it
  opens on the species seen only (the reference's list), and the config's
  `list` key shows every species, or the species seen again, the cursor
  kept on the same species (else on the nearest row); each opening starts
  on the species seen again. Beside it, the species under the
  cursor (its front picture once seen) and the counts seen and caught.
- **Only the rows in view are drawn.** The reference makes six buttons
  once and fills them with the creatures around the cursor as it moves,
  with a scroll bar for the place in the list. We do the same:
  `shown_rows` cards (6, as many as fit), made once as the screen opens and filled with
  the rows in view; the view moves as little as it can to keep the cursor
  in it (`_first_in_view(at, first)`, a game's scene may place it its own
  way: the reference keeps the cursor on the third card, the first cards
  empty near the top), the cards filled again only when it moves; a scroll bar
  (`scroll_bar`) shows where the view stands. Before, a card was made for
  every row at each opening: 807 for the sample's national Pokédex,
  about 50 ms.
- Up and down move one row, going round; left and right ten; confirm on a
  species seen opens its entry, on one never seen (or an empty list) it
  plays the `buzzer` sound; cancel closes. With several Pokédexes, the
  `switch` action of the config (none by default) shows the next one.
  `quiet_moves`: the moves make no `cursor` sound (the reference's are
  silent).
- **The entry**, `pokedex_entry` (`WgPokedexEntryScreen`): the picture, the
  number, the name and the genus; once caught, the types (their names), the
  weight, the height and the description, else question marks. The species
  cries as it opens (`cry_on_open`), and at the config's `cry` key. Up and
  down go to the species seen before or after, stopping at the ends
  (`wraps`: going round, as the reference does); cancel goes back to the
  list, on that species. It is given the list's `rows` and the `index`
  shown.
- **Forms**: the config's `forms` key shows the next form seen of the
  species, up to `max_form` (29: Studio numbers Mega Evolutions and other
  battle forms from 30), each followed by its female picture when it has
  one and the species is not all one gender (a female rate from 1 to 99);
  the entry opens on the form listed, else on the first seen. With a
  single one, the `buzzer` sound. The name shown is the form's if it has
  one, the picture, types, weight, height, description and cry are the
  form's.
- **Weight and height** are two labels, `wg.pokedex.weight` (`{weight}`, in
  kilograms) and `wg.pokedex.height` (`{height}`, in metres), written with
  `size_decimals` figures (1) and the language's decimal point,
  `wg.decimal_point` (`,` in French, where the reference writes `310.00`).
- A game's scenes extend them: the cards (`_make_card()`, an empty one;
  `_show_row(card, row)`, a row on it, `{}` past the list's end;
  `_show_selected(card, selected)`), the species beside the list
  (`_show_species(row)`), what the entry is given (`_entry_args()`), the
  entry's fields (`_show_entry(row)`); `rows()`
  gives each row's `{species, form, number, seen, caught}`, `shown()` the
  rows in view.

## The `pokedex` config

`config/pokedex.json`:

| Field | Default | |
|---|---|---|
| `dexes` | `["national"]` | the Pokédexes of a new game |
| `condition` | `""` | the menu entry shows while it holds |
| `switch` | `""` | the input action showing the next Pokédex |
| `seen_only` | `false` | the list opens on the species seen only |
| `actions` | `{"list": "ui_focus_prev", "forms": "ui_focus_next", "cry": "ui_focus_prev"}` | the screens' own keys (Studio's Y on the list, X and Y on the entry); empty: the key does nothing; an unknown one is dropped, logged; an input action Godot does not have is logged once |

## A Studio project

| Studio | Engine |
|---|---|
| `Data/Studio/dex/<dbSymbol>.json`: `dbSymbol`, `startId`, `creatures` | a `WgDex`: `id`, `start`, `creatures` |
| `csv`: `csvFileId`, `csvTextIndex` | `name`, that text |
| `regional.json` there | the `pokedex` config's `dexes`: `["regional"]` |
| the list of the species seen, every species at Y | the `pokedex` config's `seen_only`: true |
| the menu's Pokédex shown while switch 100 is on | the `pokedex` config's `condition`: `switch_100`; the layer gives it, the map importer writes it into `pokedex.json` |
| the list and the entry as Studio draws them | `WgStudioPokedexScreen`, `WgStudioPokedexEntryScreen` (feature 27, step 7), named by the importer for `wildgrass/screens/pokedex` and `pokedex_entry` |

A Pokédex of the game's own wins over Studio's.

## Pokémon Mirage, step by step

| In Pokémon Mirage | In the engine |
|---|---|
| `regional.json`, Studio's format, the region's 151 species | a Pokédex, read through the Studio layer (`Data/Studio/dex/regional.json`); `dexes` `["regional"]` |
| `Pokedex.see()`, `catch()`: lists of species seen and caught, saved | `Wildgrass.pokedex`, with forms; the `pokedex` part |
| species out of the region recorded, never shown or counted | recorded, counted only among a Pokédex's species |
| the list: number and name, seen and caught marks, the frame on the row, the scroll bar; the last species seen ends it, dashes in the middle | `WgPokedexScreen`, `hide_after_last_seen`; Mirage's scene draws its cards (`_make_card()`, `_show_row()`) |
| up and down round, left and right ten, confirm the entry, the menu key closes | the same keys |
| the entry: picture, number, name; once caught genus, types, height, weight, description; else question marks; the cry | `WgPokedexEntryScreen`, `_show_entry()` |
| up and down in the entry: the species seen before or after | the same |
| the card's Pokédex count: species of the region seen | the `pokedex` summary |
| Debug → Fill the Pokédex | `see()`, `catch()` from the debug tools (feature 20) |

## Later

- Where a species lives (Studio's world maps and zones): with encounters
  and zones.
- Times caught and fought: with catching and battles.
- Searching and sorting the list: not built, the reference has none (its
  list's search key is hidden and silent). Ludovic, 2026-12-15.

## Tests

Species, Pokédexes, configs and Studio files are built by the tests; input
is simulated with Godot's input actions.
Covered: forms seen and caught, the first time told, a form caught seen,
forgetting, an unknown species refused; a Pokédex numbering from its start,
an unknown species in it skipped and logged once; registered, else the
folder's, else a source's, an unknown one logged; the national one by
national number unless the game has its own; counts among a Pokédex's
species; the player's Pokédexes from the config, given one more, the one
shown, an empty list corrected; saved and restored whole, a new game seeing
nothing, the cards' count. The list stopping at the last species seen,
dashes, every row when nothing is seen, the header and the side, moving
round and by ten, closing; six cards made once for a long list, filled
with the rows in view as the view moves as little as it can, the scroll
bar, a short list hiding the cards past its end and the bar, the cards
fitting the list; the seen-only list, its key turning to every species
and back on the same one, the key with no action, the buzzer on a species
never seen or an empty list, quiet moves; the entry of a species seen, its
fields once caught, question marks before, going to the species seen
before or after and stopping, or round, a lone species staying, back on
that species, its cry as it opens or not, the cry key crying the form
shown; the forms key through the forms seen and a female picture, the
buzzer with a single form or a one-gender species, the entry opening on
the form seen; the weight and height in the language's decimal point;
the screens' keys from the config, defaults kept, an unknown one dropped,
a missing input action logged once; a game's scene placing the view its
own way, the first cards empty, filled again only when the view moves;
the entry opened on a form starting on it; the switch action, a single
Pokédex keeping the cursor; texts in the language; the pause menu's entry
and the engine's screens. Studio's Pokédexes, the regional one shown
first, the national one without it, a broken file logged, a game's winning;
the list of the species seen.
