This page covers using items outside battle: the kinds the engine knows and the `data` each reads, and how to give an item or a kind a use of your own, on the map or on a Pokémon.

> **Example:** a Super Potion heals 60 HP of the Pokémon the player picks; a Rare Candy raises a level; a Repel keeps wild Pokémon away for 100 steps; the Old Rod fishes only when the player faces water; a Coin Case, the game's own, says how many coins the player has.

## Principle

The bag offers **Use** for an item that is `usable`, held, and has a use. The use is found by the item's `id` first, then by its `kind`. There are two sorts:

- **A use on the map** (`Wildgrass.items.add_use`): a function given the item's id. It returns `false` (or `0`) when nothing was used up, `true` for one, or an `int` for how many. It may `await` (a message, a question).
- **A use on a Pokémon** (`Wildgrass.items.add_pokemon_use`): the party screen opens in its `use` mode, the player picks a Pokémon (and a move, for PP items), and the use works on it. A Pokémon it would not help says "It won't have any effect." (`wg.bag.no_effect`).

A `consumed` item is taken from the bag as many times as the use says; one not consumed stays. The engine's own kinds are added as it starts; a use you add for the same id or kind replaces it.

## Where things go

| What | Where | Format |
|---|---|---|
| The item and its numbers | `res://items/<id>.tres` | `WgItem`: `kind`, `data`, `usable` on (see [Add an item](Add-an-item)) |
| A use of your own | your game's script, run once as the game starts | `Wildgrass.items.add_use()` / `add_pokemon_use()` |
| The words | your translations | the keys listed under *The words* below |

## Steps

1. **Use an engine kind.** Open the item, set `kind` and `data` from the table below, and turn on `usable`. A Super Potion: `kind` `heal`, `data` `{"hp": 60}`.
2. **Or write a use on the map**, for an item or a whole kind. Add it once, as the game starts:

   ```gdscript
   func _ready() -> void:
       Wildgrass.items.add_use(&"coin_case", _show_coins)


   func _show_coins(_id: StringName) -> bool:
       var coins := int(Wildgrass.story.value(&"coins"))
       await Wildgrass.dialogue.say("You have %d coins." % coins)
       return false    # nothing used up
   ```

3. **Or write a use on a Pokémon.** `can` says whether it would help (the party screen marks each Pokémon by it); `use` does it and returns how many were used up:

   ```gdscript
   func _ready() -> void:
       Wildgrass.items.add_pokemon_use(&"friend_cookie", {"can": _cookie_can, "use": _cookie_use})


   func _cookie_can(_item: WgItem, pokemon: WgPokemon) -> bool:
       return not pokemon.is_egg() and pokemon.friendship < 255


   func _cookie_use(_item: WgItem, pokemon: WgPokemon) -> int:
       pokemon.friendship = mini(pokemon.friendship + 10, 255)
       await Wildgrass.dialogue.say("%s looks happy!" % pokemon.display_name())
       return 1
   ```

4. **Reuse an engine kind for another kind**, when your items name their numbers their own way: `Wildgrass.item_effects` (a `WgItemEffectsService`) makes each engine use, given a function that reads an item's fields:

   ```gdscript
   Wildgrass.items.add_pokemon_use(&"drink", Wildgrass.item_effects.heal(_drink_fields))


   func _drink_fields(item: WgItem) -> Dictionary:
       return {"hp": item.data.get("restores", 0)}
   ```

## The engine's kinds

On a Pokémon (the party screen opens):

| `kind` | `data` | Does |
|---|---|---|
| `heal` | `hp` (HP healed), `hp_rate` (a share of the most HP, `1.0`: all), `statuses` (`poison`, `toxic`, `paralysis`, `burn`, `freeze`, `sleep`, `fainted`), `friendship` | heals HP and cures the statuses listed; only an item listing `fainted` works on a fainted Pokémon, and only it |
| `pp` | `pp`, `friendship` | restores `pp` PP of one move, asked |
| `all_pp` | `pp`, `friendship` | restores `pp` PP of every move |
| `pp_up` | `max` (`true`: to the most at once), `friendship` | raises one move's most PP by a fifth of its base, up to 8/5 of it; its PP full |
| `ev` | `stat` (`hp`, `attack`, `defense`, `special_attack`, `special_defense`, `speed`), `count` (signed), `friendship` | asks how many; never past the `pokemon` config's `max_ev` (252) and `max_ev_total` (510), nor below 0 |
| `nature` | `nature` (a nature id), `friendship` | changes the Pokémon's nature |
| `level_increase` | `levels` (1), `friendship` | asks how many, then grows: each level shown, moves learned, evolving on the way |
| `experience` | `experience` | asks how many, then gives that much experience a level at a time: each level said (`wg.party.grew_by_experience`), no stats shown, moves learned, evolving on the way; what goes past the level limit is lost |
| `tech` | `move` (a move id) | teaches the move to a Pokémon whose form learns it by TM; the party screen stays open for another |
| `stone` | none: its id | evolves a Pokémon one of whose evolutions needs this item; the screen stays open while one more is held |
| `ability` | `swap` (`first`: the first and second abilities swapped, an Ability Capsule; `hidden`: the hidden one and the first, an Ability Patch), `refused` (species ids, or `species:ability` with that ability held), `friendship` | the `level_up` sound, then "`{pokemon}` acquired `{ability}`!"; `first` is refused to a Pokémon holding its hidden ability or whose form's two abilities are one, `hidden` to a form with no other hidden ability |
| `form` | `species` (species ids), `form`, `back` (`true`: in that form, back to form 0), `days` (the days the form lasts), `moments` (the moments of the day it works in), `not_frozen`, `not_fainted`, `friendship` | the species listed take the form, their share of HP kept, their cry played, then "`{pokemon}` changed Forme!" (`wg.party.changed_form`); already in it, refused, unless `back`; refused at another moment while the day and night are on, frozen with `not_frozen`, fainted with `not_fainted`. With `days`, the form lasts so many days (`form_days`, see [Make Pokémon grow](Make-Pokemon-grow#forms-worn-for-a-while)). Gracidea: `{"species": ["shaymin"], "form": 1, "moments": ["dawn", "day"], "not_frozen": true, "not_fainted": true}`; Prison Bottle: `{"species": ["hoopa"], "form": 1, "back": true, "days": 3}` |

`friendship` (signed) changes the Pokémon's friendship each use, kept between 0 and 255. These kinds, `stone` aside, never work on an egg. A `nature` item whose nature changes the same stats as the Pokémon's (two neutral natures) would not help, and one used plays the `level_up` sound.

On the map:

| `kind` | `data` | Does |
|---|---|---|
| `repel` | `steps` | no wild Pokémon for that many steps, then "`{player}` used the `{item}`." (`wg.bag.used`); one still working says so and none is used (see [Add wild Pokémon](Add-wild-Pokemon)) |
| `poke_radar` | none | in the grass, shuts the bag and the menu, then patches rustle; else says why not (see [Set up the Poké Radar](Set-up-the-Poke-Radar)) |
| `honey` | none | under a weather, or on ordinary ground (no `encounter` tile data): `wg.bag.not_now`, nothing used. Else `wg.bag.used`, used up, then a wild Pokémon of the ground the player stands on comes out once the bag and menu shut, as by Sweet Scent; no table for that ground: `wg.field_moves.nothing_here` |
| `revive_all` | `pp` (`true`: their PP too) | no Pokémon chosen: `wg.bag.used`, then every fainted Pokémon of the party, eggs aside, gets all its HP back and its status cured, `wg.use.revived` said for each; none fainted: `wg.bag.not_now`, nothing used |
| `event` | `common_event` (a number), `condition` (a story condition; empty: always) | says "`{player}` used the `{item}`." (`wg.bag.used`), the bag and menu close, then the common event runs; the condition failing says `wg.bag.not_now` and uses nothing |
| `watering_can` | none | waters the berry tree faced, never used up (see [Plant berries](Plant-berries)) |

An `event` item: an Old Rod with `{"common_event": 5, "condition": "faces:water"}` runs common event 5 only when the cell faced has the tile data `water` set ([Set up tiles](Set-up-tiles), [Set story flags](Set-story-flags)). No such common event: logged, nothing used. A `consumed` one is used up before its event runs.

## A use on a Pokémon, field by field

The dictionary given to `add_pokemon_use(id_or_kind, use)`:

| Key | Called with | Returns |
|---|---|---|
| `can` | the item, the Pokémon | `true` if it would help; `null`: it may not help again (a TM's move known), a third note on the party screen |
| `use` | the item, the Pokémon | how many were used up (0: none); may `await` |
| `move_text` | | for an item that works on a move: the question asked |
| `move_can` | the item, the Pokémon, a `WgMoveSlot` | `true` if it would help that move |
| `move_use` | the item, the Pokémon, a `WgMoveSlot` | how many were used up; replaces `use` |
| `notes` | | the party screen's three notes: able, unable, `null`'s |
| `stays` | | `true`: the party screen stays open while the bag holds one more |

`Wildgrass.item_effects` gives the engine's: `heal(read)`, `pp(read)`, `all_pp(read)`, `pp_up(read)`, `ev(read)`, `nature(read)`, `ability(read)`, `form(read)`, `level_increase(read)`, `experience(read)`, `tech()`, `stone()`; `read` (optional) gives an item's fields, its `data` without it.

## The words

| Key | Said | Values |
|---|---|---|
| `wg.use.hp` | HP healed | `{pokemon}`, `{count}` |
| `wg.use.cured_poison`, `wg.use.cured_paralysis`, `wg.use.cured_burn`, `wg.use.cured_freeze`, `wg.use.woke_up` | a status cured | `{pokemon}` |
| `wg.use.pp`, `wg.use.pp_up` | PP restored, raised | `{pokemon}`, `{move}` |
| `wg.use.how_many` | the number asked | `{item}` |
| `wg.use.ev_up`, `wg.use.ev_down` | an EV item | `{pokemon}`, `{stat}` |
| `wg.use.nature` | a nature changed | `{pokemon}`, `{item}` |
| `wg.use.ability` | an ability changed | `{pokemon}`, `{ability}` |
| `wg.use.revived` | a Pokémon revived by a `revive_all` item | `{pokemon}` |
| `wg.party.changed_form` | a form changed by a `form` item | `{pokemon}` |
| `wg.party.which_move_pp`, `wg.party.which_move_pp_up` | which move | |
| `wg.party.apt`, `wg.party.not_apt`, `wg.party.learned` | a TM's or a stone's notes | |
| `wg.bag.no_effect` | it would not help | |
| `wg.party.grew_by_experience` | a level grown by an `experience` item | `{pokemon}`, `{level}` |
| `wg.bag.no_pokemon` | an item for a Pokémon, with an empty party | |
| `wg.bag.used`, `wg.bag.not_now` | an `event`, `repel`, `honey` or `revive_all` item | `{player}`, `{item}` |

The variables of `Wildgrass.item_effects` (`hp_text`, `pp_text`, `pp_up_text`, `how_many_text`, `ev_up_text`, `ev_down_text`, `nature_text`, `ability_text`, `revived_text`, `changed_form_text`, `used_text`, `not_now_text`, `which_pp_text`, `which_pp_up_text`, `apt_notes`) name other keys.

## The uses in code

| Call | Does |
|---|---|
| `Wildgrass.items.add_use(id_or_kind, use)` | a use on the map |
| `Wildgrass.items.add_pokemon_use(id_or_kind, use)` | a use on a Pokémon |
| `Wildgrass.items.use_of(item)`, `pokemon_use_of(item)` | the use found for an item; invalid / empty if none |
| `Wildgrass.bag.can_use(id)` | held, `usable`, and a use found |
| `await Wildgrass.bag.use(id)` | uses it as the bag's Use does; false if not used |
| `Wildgrass.items.pokemon_user` | what a use on a Pokémon goes through: the party's `use_item` |

## See also

- [Add an item](Add-an-item): `kind`, `data`, `usable`.
- [Make an item work in battle](Make-an-item-work-in-battle): uses in a battle, balls.
- [Write an ability or item effect](Write-an-ability-or-item-effect): held items.
- [Make Pokémon grow](Make-Pokemon-grow): levels, TMs and stones' evolutions.
- [Add a common event](Add-a-common-event): what an `event` item runs.
- [Show the party and summary](Show-the-party-and-summary): the party screen's `use` mode.
