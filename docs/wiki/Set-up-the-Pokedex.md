This page covers the Pokédex: what the player has seen and caught, regional Pokédexes (`WgDex`), the `pokedex` config, its two screens and `Wildgrass.pokedex` in code.

> **Example:** the player gets the Pokédex from the professor after choosing a starter. It lists the 151 species of your region in your own order; after the eighth badge, the professor adds the national Pokédex.

## Principle

`Wildgrass.pokedex` (a `WgPokedexService`) records every species seen and caught, **form by form**, whatever Pokédex the player has. A Pokédex (`WgDex`) is only a list: the species of a region in its order, numbered from its `start`.

- **Recorded by the engine:** a wild Pokémon met is seen, and each foe as it comes on the battle field (each of a trainer's Pokémon); a Pokémon received, caught or evolved is caught (so seen too), unless it is an egg; each foe knocked out in battle is counted defeated; each Pokémon taken in (party or box) or evolved into counts its species caught once more.
- `national` is the engine's own Pokédex, every species by national number, unless you make one with that id.
- The player's Pokédexes are a list (`dexes`), from the config at a new game; the screen shows one at a time (`dex`). Both are saved with what was seen (part `pokedex`).
- A species out of the Pokédex shown counts nowhere in it, until a Pokédex that lists it is shown.
- The pause menu's **Pokédex** entry opens the `pokedex` screen, shown while the config's `condition` holds.

## Where things go

| What | Where | Format |
|---|---|---|
| A regional Pokédex | `res://dex/<id>.tres` | `WgDex` resource |
| The Pokédexes of a new game, the menu entry, the keys | `res://config/pokedex.json` or `.tres` | `WgPokedexConfig` |
| The list screen | *wildgrass/screens/pokedex* | default `res://addons/wildgrass/pokedex/pokedex_screen.tscn` (`WgPokedexScreen`) |
| A species' entry | *wildgrass/screens/pokedex_entry* | default `res://addons/wildgrass/pokedex/pokedex_entry_screen.tscn` (`WgPokedexEntryScreen`) |

The Pokédexes' folder is the project setting *wildgrass/paths/dex*.

## Steps

1. **Make the regional Pokédex.** In the FileSystem dock, right-click `res://dex/`, *New Resource…*, choose `WgDex`, save it as `regional.tres`. Set `name` (a label, `dex.regional.name`), `start` (`1`, the number of its first species), and in `creatures` one Dictionary per species, in order: `{"species": "bulbasaur", "form": 0}`.
2. **Give it at a new game** and hide the menu entry until the player has it, in `res://config/pokedex.json`:

   ```json
   { "dexes": ["regional"], "condition": "has_pokedex" }
   ```

3. **Hand it over** in the professor's scene: set the flag the condition reads.

   ```gdscript
   Wildgrass.story.set_flag(&"has_pokedex")
   ```

4. **Add the national one** late in the story; set a `switch` action in the config to let the player turn between them on the screen.

   ```gdscript
   Wildgrass.pokedex.add_dex(&"national")   # false if unknown or already given
   ```

5. **Record what your game shows** outside battles and gifts, e.g. a Pokémon seen in a cutscene:

   ```gdscript
   Wildgrass.pokedex.see(&"rayquaza")      # true the first time
   ```

## The `pokedex` config

| Field | Meaning | Default |
|---|---|---|
| `dexes` | the Pokédexes of a new game, in order; the first is shown | `["national"]` |
| `condition` | the menu entry shows while this story condition holds; empty: always | `""` |
| `switch` | the input action showing the next Pokédex; empty: none | `""` |
| `seen_only` | the list opens on the species seen only, and its `list` key shows every species | `false` |
| `actions` | the screens' own keys: `list` (on the list), `forms`, `cry` and `habitat` (on the entry), each an input action; empty: the key does nothing | `{"list": "ui_focus_prev", "forms": "ui_focus_next", "cry": "ui_focus_prev", "habitat": "ui_accept"}` |

## The screens

**The list** (`pokedex`): a row per species of the Pokédex shown, its number and name once seen, marked seen or caught; a species never seen is a row of dashes. Beside it, the species under the cursor and the counts. Up and down move a row, going round; left and right ten; confirm on a species seen opens its entry (the `buzzer` sound on another); cancel closes. In the scene's Inspector:

| Field | Meaning | Default |
|---|---|---|
| `hide_after_last_seen` | the list stops at the last species seen | `true` |
| `page` | rows left and right move | `10` |
| `shown_rows` | rows in view at once (only those are drawn) | `6` |
| `quiet_moves` | moving makes no `cursor` sound | `false` |
| `row_text`, `unknown_row_text`, `header_text` | `{number}  {name}`, `{number}  -----`, `wg.pokedex.header` (`{dex}`, `{seen}`, `{caught}`) | |

**The entry** (`pokedex_entry`): the picture, number, name and genus; once caught, the types, weight, height and description, else `?????`. Up and down go to the species seen before or after; the `forms` key shows the next form seen (and its female picture), any form seen, in a regional Pokédex too, unlike the reference's, which keeps to its region's; the `cry` key plays its cry; the `habitat` key opens the world map where it lives ([Name places](Name-places)), the `buzzer` sound with no world map; cancel goes back to the list. Opened alone, with `species` (and `form`, `female`) instead of the list, as a script does, it is that one page: cancel closes it, the `cry` key cries a species seen, the `forms` and `habitat` keys buzz.

| Field | Meaning | Default |
|---|---|---|
| `cry_on_open` | it cries as it shows a species | `true` |
| `wraps` | up and down go round | `false` |
| `quiet_moves` | moving makes no `cursor` sound | `false` |
| `max_form` | the highest form the `forms` key offers | `29` |
| `shows_habitat` | the `habitat` key opens the world map; off, it does nothing | `true` |
| `size_decimals` | figures after the point of weight and height | `1` |
| `weight_text`, `height_text`, `decimal_text` | `wg.pokedex.weight` (`{weight}` in kilograms or `{pounds}`), `wg.pokedex.height` (`{height}` in metres, or `{feet}` and `{inches}`, two figures), `wg.decimal_point` | each language's line chooses its units: `Height: {feet}'{inches}"` |

To draw them your way, inherit the scenes and override `_make_card()`, `_show_row(card, row)`, `_show_selected(card, selected)`, `_show_species(row)`, `_first_in_view(at, first)`, `_entry_args()` on the list, `_show_entry(row)` on the entry; `rows()` gives each row's `{species, form, number, seen, caught}`. Then set *wildgrass/screens/pokedex* to your scene (see [Replace a screen](Replace-a-screen)).

## The Pokédex in code

| Call | Does |
|---|---|
| `see(id, form := 0)`, `catch(id, form := 0)` | records it; true the first time (an unknown species: false) |
| `is_seen(id, form := -1)`, `is_caught(id, form := -1)` | -1: any form |
| `forms_seen(id)`, `forms_caught(id)` | the forms, sorted |
| `forget(id)` | as never seen |
| `defeat(id)`, `defeated(id)` | how many of that species the player knocked out |
| `count_caught(id)`, `times_caught(id)`, `set_times_caught(id, count)` | how many of that species the player caught (taken in or evolved into, never an egg); the party counts them |
| `seen_count(id := dex)`, `caught_count(id := dex)` | species of that Pokédex seen, caught |
| `entries(id := dex)` | each `{species, form, number}`, in order; an unknown species skipped, logged once |
| `number_of(species, id := dex)` | its number in that Pokédex; 0 if not listed |
| `dexes`, `dex` | the player's Pokédexes; the one shown (set it to choose) |
| `add_dex(id)`, `remove_dex(id)` | gives one more, last; takes one, the player's last one staying |
| `find(id)`, `national()` | a `WgDex`; the engine's national one |
| `register(dex)`, `add_source(read, ids)` | Pokédexes made in code, or from elsewhere |
| `is_action(event, key)` | the config's `list`, `forms`, `cry` or `habitat` key pressed |
| `config()` | the `WgPokedexConfig` |

Signals `seen(id, form, first)` and `caught(id, form, first)`. On a `WgDex`: `number_of(species)`, `has(species)` (true for a species numbered 0). The save screen's cards get `pokedex`, the species seen in the Pokédex shown (the `save_summary` hook).

## Check it

In a debug build, the pause menu's **Debug** page has **Fill the Pokédex** (of the Pokédex shown, one species in three caught, one in three seen) and **Empty the Pokédex** (see [Add a debug option](Add-a-debug-option)).

## See also

- [Add a Pokémon](Add-a-Pokemon): the national number, `index.json` for long lists.
- [Add a menu entry](Add-a-menu-entry): the pause menu's order.
- [Add wild Pokémon](Add-wild-Pokemon): what is seen on the way.
- [Studio: import a project](Studio-Import-a-project): a Studio project's Pokédexes and its config come with it, and Studio's look for both screens.
