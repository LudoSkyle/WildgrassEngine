This page covers abilities: a `WgAbility`, how a Pokémon gets one, and where its battle effect comes from.

> **Example:** Pikachu has Static, or more rarely its hidden ability Lightning Rod; the summary shows the ability's name and description, and in battle Static may paralyse a foe that touches it.

## Principle

An ability is a `WgAbility` resource: its id, number, name and description. `Wildgrass.abilities` (a `WgAbilitiesService`) finds one by id: registered in code first, then `res://abilities/<id>.tres`, then a source you add. The engine ships no ability.

- The file name is the id. `name` and `description` are labels (words, or translation keys), shown on the summary's Stats page.
- A form lists its abilities by id: the first, the second, then the hidden one. A Pokémon made without an ability given draws one: below 49 out of 100 the first, below 98 the second, else the third. `ability_index` keeps which (0, 1, 2; -1: given), so an evolved or changed form takes the ability at the same index.
- What it does in battle is not in the resource: it is an effect script keyed by the ability's **id**. The engine has effects for many ids (`intimidate`, `levitate`, `guts`…); an id it has none for does nothing in battle until you register one (see [Write an ability or item effect](Write-an-ability-or-item-effect)).

## Where things go

| What | Where | Format |
|---|---|---|
| An ability | `res://abilities/<id>.tres` | `WgAbility` resource |
| Its texts | your translations | e.g. keys `ability.static.name`, `ability.static.description` |

The folder is the project setting *wildgrass/paths/abilities*.

## Steps

1. **Create the ability.** In the FileSystem dock, right-click `res://abilities/`, *New Resource…*, choose `WgAbility`, save it as `static.tres`.
2. **Set its texts:** `name` `ability.static.name`, `description` `ability.static.description`; `number` if your texts or screens follow one.
3. **Give it to species.** In a form's `abilities`: `static`, `static`, `lightning_rod`. Write the first one twice for a species with a single ordinary ability.
4. **Force it** on a Pokémon made in code, if you want:

   ```gdscript
   var pikachu := Wildgrass.pokemon.make(&"pikachu", 5, {"ability": &"lightning_rod"})
   var ability := Wildgrass.abilities.find(pikachu.ability)    # a WgAbility
   ```

## The abilities in code

| Call | Does |
|---|---|
| `find(id)` | the `WgAbility`; null, logged once, if unknown |
| `has(id)` | true if known |
| `ids()` | every id known, nothing read |
| `all()` | every ability, read, by number then id |
| `register(ability)` | an ability made in code; it wins over a file |
| `add_source(read, ids)` | abilities from elsewhere: `read(id) -> WgAbility` (or null), `ids() -> Array` |

## See also

- [Write an ability or item effect](Write-an-ability-or-item-effect): what it does in battle.
- [Add a Pokémon](Add-a-Pokemon): a form's `abilities`.
- [Studio: import a project](Studio-Import-a-project): a Studio project's abilities become these resources.
