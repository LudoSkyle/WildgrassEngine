This page covers the player's Pokémon: making a `WgPokemon`, every option of `Wildgrass.pokemon.make()`, giving it to the party, what a Pokémon holds, and the `party` config.

> **Example:** in her lab, the professor gives the player an Eevee at level 5, in a Premier Ball, holding an Oran Berry. The party is full, so it goes to a box, and the game says which.

## Principle

A Pokémon of the player is a `WgPokemon` resource: its species and form, level, nature, IVs and EVs, moves, held item, where it was caught… `Wildgrass.pokemon` (a `WgPokemonService`) makes one from a species, drawing what is not given. `Wildgrass.party` (a `WgPartyService`) carries up to six, in order.

- `make()` draws, in this order: a 32-bit code (which makes it shiny, 1 in 4096), its form, its gender, its IVs (0 to 31), its nature, its moves (the last four learnt by level up to its level), its held item (from its form's `held_items`) and its ability. Every option given wins over the draw.
- A Pokémon is **bound** to the game's data (its species, nature, moves) when made, received or loaded. Its stats, HP and moves need it bound.
- `Wildgrass.party.receive()` is the way to give one: the party if it has room, else a box (see [Store Pokémon in boxes](Store-Pokemon-in-boxes)). Received, it is seen and caught in the Pokédex, unless it is an egg.
- The party, the boxes and the level limit are saved with the game (parts `party`, `boxes`, `pokemon`); each Pokémon as plain data.
- An egg is a Pokémon whose `steps_left` is above 0: it shows its egg pictures and the name "Egg" (`wg.pokemon.egg`). Each step the player walks brings it a step closer; at none it hatches (see [Run a day care](Run-a-day-care#eggs-hatching)). `Wildgrass.pokemon.make_egg(pokemon, how)` makes one: its form's `hatch_steps`, no item, received (or `&"found"`) in the player's zone now, unless it has its own `egg_in` and `egg_at`; the day care, the quests and Studio's `add_egg` go through it, and its summary's memo says it.

## Where things go

| What | Where | Format |
|---|---|---|
| The party's size and rules | `res://config/party.json` or `.tres` | `WgPartyConfig` |
| The level limit, EV limits, the game's egg | `res://config/pokemon.json` or `.tres` | `WgPokemonConfig` (see [Make Pokémon grow](Make-Pokemon-grow)) |
| The player's name and id, written on each Pokémon | `Wildgrass.trainer` | see [Set up the introduction](Set-up-the-introduction) |

## Steps

1. **Have the species ready**, with its moves, abilities and a nature list (see [Add a Pokémon](Add-a-Pokemon), [Add a nature](Add-a-nature)).
2. **Make it**, giving only what must not be drawn:

   ```gdscript
   var eevee := Wildgrass.pokemon.make(
   	&"eevee", 5, {"ball": &"premier_ball", "held_item": &"oran_berry"}
   )
   ```

3. **Give it** and tell the player where it went:

   ```gdscript
   var went := Wildgrass.party.receive(eevee)
   if went["where"] == &"box":
   	var box := Wildgrass.boxes.name(went["box"])
   	await Wildgrass.dialogue.say("Eevee was sent to {box}.", {"values": {"box": box}})
   ```

   `receive()` gives `{"where": &"party", "box": -1}`, `{"where": &"box", "box": 2}`, or `{"where": &"none", "box": -1}` when the party and the boxes are full. Ask `Wildgrass.party.can_receive()` first to refuse the gift before making it.
4. **Make the story follow it.** The story term `party:any` holds while the party has a Pokémon (the pause menu's Pokémon entry uses it); the `party` config's `stored_flag` says whether the last one received went to a box.

In an event's script the same is one word: `give_pokemon(&"eevee", 5, {"ball": &"premier_ball"})`, true if received (see [Write an event script](Write-an-event-script)). A quest's earning `pokemon` or `egg` does it too (see [Set up a quest](Set-up-a-quest)).

## The options of `make()`

`Wildgrass.pokemon.make(species, level, options)` returns the bound `WgPokemon`, or null (logged) for an unknown species.

| Option | Value | When not given |
|---|---|---|
| `shiny` | `true` or `false` | drawn |
| `shiny_rate` | shiny once in so many tries; `-1`: never | the `rules` config's, `4096`; three tries with a `shiny_charm` in the bag |
| `shiny_tries` | tries at the code added to the Shiny Charm's (a fishing chain's) | `0` |
| `shiny_chance` | from 0 to 1: one more draw after the code's, shiny below it (`shiny: false` still wins) | none, nothing more drawn |
| `form` | a form number | 0, or the species' rule (below); a form it has not: 0 |
| `nickname` | its name | empty: the species' name |
| `gender` | `WgPokemon.Gender.MALE`, `FEMALE` or `NONE` | drawn by the form's `female_rate`, which wins at -1, 0 and 100 |
| `nature` | a nature's id, or its number | drawn from the code |
| `ivs`, `evs` | `{stat: value}`, stats of `WgPokemon.STATS` | IVs drawn 0 to 31; EVs 0 |
| `friendship` | 0 to 255 | the form's `base_friendship` |
| `moves` | move ids, replacing from the first; `null` keeps one; `""` takes its place away, those after it moving up | the last four learnt by level up to its level |
| `held_item` | an item id; `""`: none | drawn from the form's `held_items` |
| `ability` | an ability id | drawn from the form's `abilities` (49%, 49%, 2%) |
| `conditions` | `{cool, beautiful, cute, clever, tough, sheen}` | 0 each |
| `pokerus` | its strain in the high 4 bits, days in the low 4 | `0` |
| `ball` | an item id | `poke_ball` |
| `caught_at` | seconds since 1970 | now (`Wildgrass.pokemon.now`) |
| `caught_level` | a level | its level |
| `caught_in` | a zone id | the zone the player is in |
| `trainer_name`, `trainer_id` | its original trainer | the player's (`Wildgrass.trainer`) |

A move given that it knows already moves to the place asked, never twice. `caught_by_player` is true when the trainer given is the player.

Species whose form follows the Pokémon when none is given are in `Wildgrass.pokemon.form_rules`: Unown by its code, Meowstic by its gender, Burmy by where it is made (Plant in grass, Trash on bare ground inside, Sandy anywhere else), Deerling and Sawsbuck by the season (Spring from March 21, Summer from June 21, Autumn from September 21, Winter from December 21), worked out again as a game is loaded (the species of `Wildgrass.pokemon.loaded_forms`). Where comes from `Wildgrass.pokemon.where`, a `Callable` giving `{place, outside}` (the engine's: the battle place under the player and whether the map is outside); the date from `Wildgrass.pokemon.date`, giving `{month, day}` (the player's calendar; a Studio project's game calendar off switch 7). Set either for a game of your own. Add your own rule:

```gdscript
Wildgrass.pokemon.form_rules[&"spinda"] = func(made: WgPokemon) -> int: return made.code % 4
```

Species whose form follows their moves are in `Wildgrass.pokemon.move_form_rules`: Keldeo is form 1 while it knows Secret Sword. The form is worked out again whenever a move is learnt, forgotten or replaced, when it is made, and when its form is set, as the reference does; a form the species has not is form 0.

Species whose form follows their held item are in `Wildgrass.pokemon.item_form_rules`: Giratina is Origin holding Griseous Orb or Griseous Core, Dialga holding Adamant Crystal, Palkia holding Lustrous Globe; Genesect, Arceus, Silvally, Zacian, Zamazenta and Ogerpon take the form at their drive's, plate's, memory's, rusted sword's or shield's, or mask's place in `WgPokemonService.ITEM_FORMS`. The form is worked out again whenever the item is given or taken, and after an evolution, which works out the moves' form too.

Every draw goes through `Wildgrass.pokemon.random`, a `RandomNumberGenerator`: seed it for a game that must draw the same each time.

## What a Pokémon holds

| Field | Meaning |
|---|---|
| `species`, `form`, `nickname` | what it is; `display_name()` gives the nickname, else the species' name |
| `level`, `experience` | its level and total experience |
| `code` | 32 bits: the low 16 make it shiny (below 16), the high 16 draw its nature |
| `nature` | its nature's **number** |
| `ivs`, `evs` | `{hp, attack, defense, speed, special_attack, special_defense}` |
| `hp`, `status`, `status_count` | its HP; `poison`, `toxic`, `burn`, `paralysis`, `sleep`, `freeze`, [one of your own](Write-an-ability-or-item-effect#a-status-of-your-own) or empty; how long |
| `friendship` | 0 to 255 |
| `ability`, `ability_index` | its ability; which of its form's (0, 1, 2; -1: given) |
| `gender` | `WgPokemon.Gender`: `NONE`, `MALE`, `FEMALE` |
| `held_item` | an item id; empty: none |
| `moves` | up to four `WgMoveSlot` (`move`, `pp`, `max_pp`) |
| `learnt_moves` | every move it has known |
| `ball`, `caught_at`, `caught_level`, `caught_in`, `trainer_name`, `trainer_id`, `caught_by_player` | where and how it was caught (the summary's memo) |
| `steps_left` | above 0: an egg |
| `egg_how`, `egg_in`, `egg_at` | how its egg was got (`received`, `found`; empty: not from an egg), the zone and when (the summary's memo) |
| `own_catch_rate` | its own catch rate, 0 to 255, over its form's; -1: its form's (`catch_rate()`) |
| `pokerus`, `conditions` | Pokérus (see [Make Pokémon grow](Make-Pokemon-grow#the-pokérus)); contest conditions |
| `evolution_count` | what its counting evolution counted in battle (see [Make Pokémon grow](Make-Pokemon-grow#evolution-conditions)) |
| `ribbons`, `title_ribbon` | see [Add a ribbon](Add-a-ribbon) |
| `extra` | your game's own values, empty by default: see below |

**Values of your own** go in `extra`, a Dictionary: the language it was caught in, a mark, a count. They are saved with the Pokémon, wherever it is kept (party, boxes, day care), and come back in their type (`int`, `StringName`, `Vector2i`…); an object is not kept. Start your keys with your game's or your plugin's name if others may add theirs.

```gdscript
pokemon.extra[&"language"] = &"fr"
if pokemon.extra.get(&"language", &"en") != &"en":
	print("From abroad")
```

Its stats, each division rounded down: HP is `(IV + 2 × base + EV / 4) × level / 100 + 10 + level` (Shedinja: 1); the others `((2 × base + EV / 4 + IV) × level / 100 + 5) × nature / 100`.

| Call | Does |
|---|---|
| `stat(name)`, `max_hp()` | a stat of `WgPokemon.STATS`; 0 if not bound |
| `set_hp(value)` | HP within 0 and the most; at 0 its status ends |
| `heal()` | HP, status and PP restored |
| `is_shiny()`, `set_shiny(shiny)`, `is_egg()`, `is_alive()` | what it is (an egg is never alive) |
| `catch_rate()` | its own catch rate, else its form's: what a ball starts from, 0 blocks it |
| `knows(move)`, `learn(move)`, `forget(move)` | its moves; `learn` past four forgets the first |
| `replace_move(index, move)` | `move` in place of the one at `index`, with its full PP |
| `set_form(form)` | another form its species has, its ability following |
| `follow_moves()` | the form its moves give, for a species of `move_form_rules`; the four above call it |
| `set_level(level)` | within 1 and the level limit, its experience that level's |
| `species_data()`, `form_data()`, `nature_data()` | its `WgSpecies`, `WgSpeciesForm`, `WgNature` |
| `picture(kind)`, `cry()` | its picture as its form, shininess and gender want (an egg: its egg picture); its cry |
| `to_data()`, `WgPokemon.from_data(data)` | as a Dictionary JSON holds, and back (not bound) |

Growing, learning and evolving: see [Make Pokémon grow](Make-Pokemon-grow).

## The party in code

| Call | Does |
|---|---|
| `receive(pokemon)` | the party, else a box; `{where, box}` |
| `store(pokemon)` | a box even with room in the party, caught in the Pokédex unless an egg, the stored flag set; its box, -1 if the boxes are full |
| `can_receive()`, `room()` | the party or a box has room; how many more Pokémon would fit, party and boxes |
| `add(pokemon)` | the party only, seen and caught in the Pokédex unless an egg; false if full or already in it |
| `remove(index)`, `swap(a, b)` | takes one out (the others close up); swaps two |
| `at(index)`, `all()`, `size()`, `is_empty()`, `is_full()` | what it holds |
| `has(species)`, `index_of(species)` | one of that species; its index, -1 if none |
| `first_alive()`, `alive_count(among := -1)` | the first able to fight; how many alive among the first `among` |
| `heal()` | every Pokémon's HP, status and PP |
| `name_text("1")` | what `{party:1}` shows in a text: the first one's nickname, else its species' name; empty without one |
| `give_pokemon(data, level := 5)`, `give_egg(data)`, `can_give()` | a quest's earnings: a species id, or `{"species", "level", …make's options}` |

Signal `changed`: a Pokémon came, left or moved. The save screen's cards get each Pokémon's `{species, form, shiny, female, egg, status, hp_rate}` under `party` (the `save_summary` hook). On `Wildgrass.pokemon`: `bind(pokemon)`, `find_species(id)`, `species_of(pokemon)`, `form_of(pokemon)`, `nature_of(pokemon)`, `move_of(id)`, `draw(from, to)`, `egg_picture(kind)`, `config()`; its signal `pokemon_made(pokemon)` tells each one `make()` made.

## The `party` config

`res://config/party.json`:

```json
{
	"size": 6,
	"stored_flag": "sent_to_box",
	"chosen_value": "party_chosen",
	"actions": { "move": "", "move_item": "" },
	"hold_pockets": [],
	"kept_moves": [],
	"everstone": "everstone",
	"evolutions_of": "own_or_zero",
	"evolution_checks": "",
	"left_behind": { "ninjask": { "species": "shedinja", "item": "poke_ball" } }
}
```

| Field | Meaning | Default |
|---|---|---|
| `size` | the most Pokémon in the party | `6` |
| `stored_flag` | story flag set when a Pokémon received went to a box, cleared when it joined the party; empty: none | `""` |
| `chosen_value` | story value that gets the index of the Pokémon chosen on the party screen, -1 if none | `"party_chosen"` |
| `actions` | input actions of the party screen's keys `move` and `move_item`; empty: none | `""` each |
| `hold_pockets` | the bag's pockets shown to choose an item to hold; empty: all | `[]` |
| `faster_hatching` | the lead's abilities that bring eggs two steps closer at each step | `["magma_armor", "flame_body", "steam_engine"]` |
| `hatched_friendship` | the friendship of a Pokémon just hatched | `120` |
| `kept_moves`, `everstone`, `evolutions_of`, `evolution_checks`, `left_behind` | growing and evolving: see [Make Pokémon grow](Make-Pokemon-grow) | |

## See also

- [Store Pokémon in boxes](Store-Pokemon-in-boxes): where they go when the party is full.
- [Show the party and summary](Show-the-party-and-summary): the party screen, choosing a Pokémon in a script.
- [Make Pokémon grow](Make-Pokemon-grow): levels, moves, evolution.
- [Add a follower](Add-a-follower): the party's first Pokémon walking behind the player.
- [Studio: import a project](Studio-Import-a-project): a Studio project's scripts give Pokémon with Studio's own words.
