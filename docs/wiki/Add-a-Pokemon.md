This page covers species: a `WgSpecies` and its `WgSpeciesForm`s, every field, their pictures and cry, and how the engine finds them.

> **Example:** your region has Pikachu, national number 25, Electric, with its front, back and party pictures, its walking sheet for when it follows the player, and its cry; a second form of it wears a cap.

## Principle

A species is a `WgSpecies` resource: its national number and texts, and a list of forms. A form (`WgSpeciesForm`) holds everything that can change from one form to the next: types, stats, moves, evolutions, pictures, cry. The first form of the list is form 0.

- `Wildgrass.species` (a `WgSpeciesService`) finds a species by id: one registered in code first, then `res://pokemon/<id>.tres`, then a source you add. The engine ships no species.
- The file name is the id: leave `id` empty and `pikachu.tres` is `pikachu`.
- Every species file is read once while the title shows. Pictures and cries are only loaded the first time they show.
- `name`, `genus` and `description` are labels: the words themselves, or a translation key (`species.pikachu.name`), shown through `Wildgrass.texts.label()`.
- A form the species does not have gives its form 0, logged once. An unknown species gives null, logged once.
- A Pokémon of the player is not a species: it is a `WgPokemon` made from one (see [Give the player a Pokémon](Give-the-player-a-Pokemon)).

## Where things go

| What | Where | Format |
|---|---|---|
| A species | `res://pokemon/<id>.tres` | `WgSpecies` resource |
| The species' numbers, optional | `res://pokemon/index.json` | JSON, id → national number |
| Front and back pictures | anywhere, e.g. `res://graphics/pokedex/pokefront/0025.png` | PNG, any size (96×96 is usual) |
| Party icon | e.g. `res://graphics/pokedex/pokeicon/0025.png` | square drawings side by side, played in turn (64×32: two drawings of 32×32) |
| Walking sheet | e.g. `res://graphics/characters/0025.png` | 4×4 character sheet: four steps a row, rows down, left, right, up |
| Footprint | e.g. `res://graphics/pokedex/footprints/0025.png` | PNG (16×16 is usual) |
| Egg pictures | e.g. `res://graphics/pokedex/pokeicon/egg.png` | one drawing (32×32 icon) |
| Cry | e.g. `res://audio/cries/0025.ogg` | `.ogg`, `.mp3` or `.wav` |

The species folder is the project setting *wildgrass/paths/pokemon*. Pictures and cries are named by path in the form, so they can live anywhere.

## Steps

1. **Create the species.** In the FileSystem dock, right-click `res://pokemon/`, *New Resource…*, choose `WgSpecies`, save it as `pikachu.tres`. In the Inspector set:
   - `number`: `25`, its national number; `generation`: `1` (0: unknown);
   - `name`: `species.pikachu.name`, `genus`: `species.pikachu.genus` ("Mouse Pokémon"), `description`: its Pokédex text.
2. **Add form 0.** In `forms`, add one element, *New WgSpeciesForm*. Fill its fields (table below): at least `types`, `base_stats`, `abilities`, `growth_rate` and `catch_rate`.
3. **Give it its moves.** In the form's `moves`, one Dictionary per move: `{"move": "thunder_shock", "how": "level", "level": 1}`. `how` is `level`, `tm`, `tutor`, `egg` or `evolution` (learnt as it evolves into this form). See [Add a move](Add-a-move).
4. **Give it its pictures and cry.** In the form's `pictures`, add a key per picture (table below), each a `Texture2D` or a path:

   | Key | Value |
   |---|---|
   | `front` | `res://graphics/pokedex/pokefront/0025.png` |
   | `back` | `res://graphics/pokedex/pokeback/0025.png` |
   | `icon` | `res://graphics/pokedex/pokeicon/0025.png` |
   | `character` | `res://graphics/characters/0025.png` |
   | `cry` | `res://audio/cries/0025.ogg` |

   Add `front_shiny`, `front_female`, `front_shiny_female` (and the same for every picture kind) where it looks different.
5. **Add another form**, if it has one: a second `WgSpeciesForm` in `forms`, `form` set to `1`. Leave `name` and `description` empty to keep the species' ones.
6. **Use it.**

   ```gdscript
   var pikachu := Wildgrass.species.find(&"pikachu")         # a WgSpecies; null if unknown
   var capped := Wildgrass.species.form(&"pikachu", 1)       # its form 1; form 0 if it has none
   var shiny_front := capped.picture(&"front", true)         # a Texture2D, or null
   var types: Array[StringName] = capped.types               # [&"electric"]
   ```

A species made in code is registered once, before it is needed. It wins over a file of the same id:

```gdscript
var species := WgSpecies.new()
species.id = &"sparkit"
species.number = 1001
species.name = "species.sparkit.name"
var form := WgSpeciesForm.new()
form.types.assign([&"electric"])
form.base_stats.assign(
	{
		&"hp": 40,
		&"attack": 50,
		&"defense": 40,
		&"speed": 80,
		&"special_attack": 50,
		&"special_defense": 40
	}
)
form.catch_rate = 190
form.abilities.assign([&"static", &"static", &"lightning_rod"])
form.pictures[&"front"] = "res://graphics/pokedex/pokefront/sparkit.png"
species.forms.append(form)
Wildgrass.species.register(species)
```

## The species' fields

| Field | Meaning | Default |
|---|---|---|
| `id` | its id; empty: the file name | `""` |
| `number` | its national number | `0` |
| `generation` | shown by the debug view only; 0: unknown | `0` |
| `name`, `genus`, `description` | labels | `""` |
| `forms` | one form at least; the first is form 0 | `[]` |

## The form's fields

| Field | Meaning | Default |
|---|---|---|
| `form` | its number: 0, 1… | `0` |
| `name`, `description` | labels; empty: the species' | `""` |
| `height`, `weight` | metres, kilograms (Pokédex entry) | `0.0` |
| `types` | one or two type ids (see [Add a type](Add-a-type)) | `[]` |
| `base_stats` | `{hp, attack, defense, speed, special_attack, special_defense}` | `{}` |
| `effort` | the EVs it gives when beaten, keyed as `base_stats` | `{}` |
| `catch_rate` | 1 to 255; **0: it can never be caught** | `0` |
| `base_experience` | the experience it gives when beaten | `0` |
| `growth_rate` | its experience curve: 0 fast, 1 normal, 2 slow, 3 parabolic, 4 erratic, 5 fluctuating (see [Make Pokémon grow](Make-Pokemon-grow)) | `0` |
| `base_friendship` | its friendship when made, 0 to 255 | `0` |
| `female_rate` | percent of females; `-1`: no gender, `0`: always male, `100`: always female | `50.0` |
| `egg_groups`, `baby`, `baby_form` | who it breeds with, and the species its eggs are (see [Run a day care](Run-a-day-care)) | `[]`, `""`, `0` |
| `hatch_steps` | an egg's steps to hatch, given to an egg laid at a day care or made by a quest; each step walked counts one (see [Run a day care](Run-a-day-care#eggs-hatching)) | `0` |
| `held_items` | `[{"item": "light_ball", "chance": 5}]`: what it holds when made, chance in percent | `[]` |
| `abilities` | ability ids: the first, the second, then the hidden one (see [Add an ability](Add-an-ability)) | `[]` |
| `evolutions` | `[{"species": "raichu", "form": 0, "conditions": [{"type": "stone", "value": "thunder_stone"}]}]` (see [Make Pokémon grow](Make-Pokemon-grow)) | `[]` |
| `moves` | `[{"move", "how", "level"}]` (step 3) | `[]` |
| `pictures` | pictures and cry (below) | `{}` |
| `front_offset_y` | lifts the front picture in battle, in pixels | `0` |

## Pictures and cry

| Key | Shown by |
|---|---|
| `icon` | the party screen, the level-up window |
| `front` | the summary, the Pokédex, the evolution, a foe in battle |
| `back` | the player's Pokémon in battle |
| `character` | the Pokémon following the player, a `WgFlyer` |
| `footprint` | none of the engine's screens; there for yours |
| `egg_icon`, `egg_front` | an egg of this form, in place of `icon` and `front` |
| `cry` | `Wildgrass.audio.cry()`, the Pokédex entry, the summary, the evolution |

Each picture kind but the egg's may have `_shiny`, `_female` and `_shiny_female` variants. `picture(kind, shiny, female)` takes the variant asked, else without `_female`, else without `_shiny`, else the plain one. A missing file is reported once in the log (channel `paths`). An egg whose form has no egg picture takes the `pokemon` config's `egg_pictures` (see [Give the player a Pokémon](Give-the-player-a-Pokemon)).

## The species in code

| Call | Does |
|---|---|
| `find(id)` | the `WgSpecies`; null, logged once, if unknown |
| `form(id, form := 0)` | the `WgSpeciesForm`; form 0 if it has not that one |
| `has(id)` | known, nothing read |
| `ids()` | every id known, nothing read |
| `all()` | every species, read, by national number then id |
| `of_number(number)` | the first species of that national number |
| `number_of(id)` | its national number; from `index.json` without reading the species when there |
| `register(species)` | a species made in code; it wins over a file |
| `add_source(read, ids)` | species from elsewhere: `read(id) -> WgSpecies` (or null), `ids() -> Array` |
| `WgSpeciesService.write_index(folder)` | writes `index.json` for the species of `folder` (static) |

On a `WgSpeciesForm`: `picture(kind, shiny := false, female := false)`, `has_picture(kind)` (nothing loaded), `cry()`, `moves_at(level)` (moves learnt by level at that level), `evolution_moves()`, `learns_by_tm(move)`. On a `WgSpecies`: `find_form(number)`, null if it has not that form.

`index.json` lets the national Pokédex and the save screen's counts order and count hundreds of species without reading them. Write it again after adding species, from a tool script run in the editor (an exported game cannot write `res://`):

```gdscript
WgSpeciesService.write_index("res://pokemon/")
```

## Check it

In a debug build, the pause menu's **Debug → Species** opens the species view: every species by number, a star by one that lacks something (a name or description in a language the game offers, a height, a weight, the `icon`, `front` or `character` picture), its card and its walking sheet turning (see [Add a debug option](Add-a-debug-option)).

## See also

- [Add a type](Add-a-type), [Add a move](Add-a-move), [Add an ability](Add-an-ability): what a form names.
- [Give the player a Pokémon](Give-the-player-a-Pokemon): a `WgPokemon` made from a species.
- [Make Pokémon grow](Make-Pokemon-grow): `growth_rate`, `moves`, `evolutions`.
- [Set up the Pokédex](Set-up-the-Pokedex): the national number and the regional ones.
- [Studio: import a project](Studio-Import-a-project): a Studio project's species, pictures and cries become these resources.
