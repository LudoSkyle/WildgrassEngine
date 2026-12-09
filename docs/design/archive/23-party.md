# Feature 23 — Pokémon and the party

Status: done: steps 1 (the data), 2 (the trainer, a Pokémon) and 3 (the
party, the words).

> **Since feature 22b** (05/12/2026): the engine translates no Ruby. A
> developer writes each of Studio's scripts by hand in GDScript
> (`studio/scripts/<hash>.gd`); "the translator" below is history, and
> its rules are the guide to writing them. See `22b-scripts-by-hand.md`.

The player's Pokémon: each one as the reference makes it (its level and
experience, nature, IVs and EVs, stats, gender, shininess, ability, moves,
held item, friendship, status, nickname, where and how it was caught), and
the party that carries up to six of them. A game written in Godot makes
and gives Pokémon with the engine's own words; a Studio project's scripts
do with Studio's (`$actors`, `add_pokemon`, `generate_from_hash`…),
through feature 22.

Not here: battles, evolution, the PC's boxes, the party's screen (feature
25), eggs
hatching, the daycare, contests: each its own feature, on this model.

## The data a Pokémon needs

Species and types are there (features 12, 13). Added, each a catalog as the
species' (feature 12: registered, then `res://<folder>/<id>.tres`, then a
source; the engine ships none), with the Studio layer's source reading
`Data/Studio/…`:

| Service | Resource | Studio |
|---|---|---|
| `Wildgrass.moves` (`res://moves/`) | `WgMove` | `moves/*.json`; texts in files 100006 (name), 100007 (description), 100072 (contests), by its number |
| `Wildgrass.abilities` (`res://abilities/`) | `WgAbility` | `abilities/*.json`; texts in files 100004, 100005, by its `textId` |
| `Wildgrass.natures` (`res://natures/`) | `WgNature` | `natures/*.json`; name in file 100008, by its number |

Each has `register`, `add_source`, `find` (an unknown id logged once),
`has`, `ids`, and `all` by number. Each resource has its `id`, its `number`
and its texts, labels shown through `Wildgrass.texts.label()`.

- **`WgMove`**: `type`, `category` (`PHYSICAL`, `SPECIAL`, `STATUS`),
  `power`, `accuracy`, `pp`, `priority`, `critical_rate` (0 to 6),
  `target` (whom it aims: `user`, `adjacent_foe`, `all_pokemon`…), `flags`
  (`contact`, `punch`, `sound`, `protectable`…: `WgMove.FLAGS`;
  `has_flag()`), `effect` (the battle procedure it runs) and
  `effect_chance`, `stat_changes` (`[{stat, stages}]`), `statuses`
  (`[{status, chance}]`), `map_use` (the common event it runs on the map),
  and for contests `contest_condition`, `appeal`, `jam`, `combo_moves`,
  `contest_effects`. Studio's names (`isDirect`, `ATK_STAGE`, `PARALYZED`…)
  are the Studio layer's alone.
- **`WgAbility`**: its texts.
- **`WgNature`**: `stats` (`{attack, defense, speed, special_attack,
  special_defense}`: 90, 100 or 110; `factor(stat)`, 100 for a stat not
  named), `liked_flavor`, `disliked_flavor` (empty: none). A Pokémon's
  nature is drawn by number, as the reference does: a number modulo
  `natures.count()`, then `natures.of_number(n)`, null and logged if no
  nature has it.

**Experience**: `WgExperience.total(growth, level)`, by the reference's six
formulas (`WgExperience.Growth`: `FAST`, `NORMAL`, `SLOW`, `PARABOLIC`,
`ERRATIC`, `FLUCTUATING`, a species form's `growth_rate`; any other counts
as normal), each division rounded down. The highest level is the `pokemon`
config's `max_level` (100; Studio's `settings_config.json`,
`pokemonMaxLevel`).

**A Godot project made from a Studio project** reads no Studio file: the
Studio layer's `import_data.gd` writes the project's moves, abilities and
natures as the game's resources, each text a key (`move.<id>.name`,
`move.<id>.description`, `move.<id>.contest_description`,
`ability.<id>.name`…; empty when Studio's line says nothing) whose words in
each language go into `locale/data.csv`, and its highest level as
`config/pokemon.json` unless the game has one:

```bash
godot --headless --path <game> -s res://addons/wildgrass/studio/import_data.gd -- <Studio Data folder>
```

## The trainer

`Wildgrass.trainer`, as the reference's: a boy's and a girl's identity, the
one played (`girl`) giving `name` and `id`. At a new game the boy's id is
drawn below 2^30 (`0x3FFFFFFF`), the girl's is it `xor 0x28F4AB4C`; the
names are the engine's words `wg.trainer.boy` and `wg.trainer.girl`, in
the language shown. `shown_id()` is `id % 100000`. Kept by the save. The
`{player}` placeholder says `name`.

## A Pokémon: `WgPokemon`

A `Resource`: a game writes one in the inspector (a gift, a trainer's
team) or has one made; the save keeps the party's as data.

**Made** by `Wildgrass.pokemon.make(species, level, options)`, as the
reference does, in its order:

1. A 32-bit `code`, drawn below `0xFFFFFFFF`, again up to 3 times with
   the shiny charm in the bag, until shiny: shiny when its low 16 bits are
   below 16 (1 in 4096). `shiny_rate: n` draws at one chance in `n`
   instead (its low 16 bits times `n` below 65536; -1: never), the code
   rewritten only when it says otherwise: a wild Pokémon's rate (feature
   14). `shiny: true` or `false` forces it, by setting
   those bits to 0 or `0xFFFF`.
2. Level: at least 1.
3. Form: given, else the species' own rule (Unown: `code % 28`; Meowstic:
   1 if female, decided once its gender is; the others 0), a form the
   species does not have giving 0. Experience: its level's.
4. Caught: with a Poké Ball (or the `ball` given), now (`caught_at`,
   seconds), at its level, in the current zone, by the trainer (each can
   be given); caught by the player when that trainer is the player.
   Gender: given, else female when a draw from 0 to 99 is below the
   species' `female_rate`; a rate of -1 makes it genderless, 0 male and
   100 female, even given.
5. Friendship: given, else the species' base (0 to 255); EVs given, else
   0; IVs given, else drawn from 0 to 31 each; contest conditions given,
   else 0. Nature: the number given (or a nature's id), else the code's
   high 16 bits, modulo the natures' count, then the nature of that
   number. HP full.
6. Moves: those the species learns by level from 0 to its level, the
   highest levels first, each once, until four, then in level order
   (moves of the same level in the order the species lists them; a move
   the game does not have left out, logged); each with its full PP; `moves`
   given replace them from the first (null leaves one). A move given that
   it already knows elsewhere moves to its place, the one there taking
   the old place; past its last move it stays where it is; given twice,
   it ends at its last place. The reference replaces by place alone and
   leaves the Pokémon knowing a move twice; a Pokémon knows a move once,
   and moving it keeps the place asked and every other move.
7. Held item: given, else a draw from 0 to 99 walking down the species'
   chances; none past them.
8. Ability: given, else a draw from 0 to 99: below 49 the species' first,
   below 98 its second, else its third (hidden).

Every draw goes through `Wildgrass.pokemon.draw(from, to)`, on its
`random` (a `RandomNumberGenerator`, which a test or a judge seeds; a span
past 31 bits drawn on 32).

**Stats**, as the reference: HP `((IV + 2 base + EV/4) × level) / 100 +
10 + level` (Shedinja 1); the others `(((2 base + EV/4 + IV) × level /
100) + 5) × nature / 100`, each division rounded down.

**Fields**: `species`, `form`, `nickname` (empty: the species' name),
`level`, `experience`, `code`, `nature` (a number), `ivs`, `evs`
(`{hp, attack, defense, speed, special_attack, special_defense}`), `hp`,
`status` (empty, `poison`, `paralysis`, `burn`, `sleep`, `freeze`,
`toxic`) and `status_count`, `friendship` (kept within 0 and
`MOST_FRIENDSHIP`, 255, by the Pokémon itself), `ability` and
`ability_index`, `gender` (`NONE`, `MALE`, `FEMALE`), `held_item`,
`moves` (up to four `WgMoveSlot`: `move`, `pp`, `max_pp`),
`learnt_moves` (every move it has known), the catch (`ball`,
`caught_at`, `caught_level`, `caught_in`, `trainer_name`, `trainer_id`,
`caught_by_player`), `steps_left` (an egg until 0), `pokerus`,
`conditions` (`{cool, beautiful, cute, clever, tough, sheen}`),
`ribbons`.

**Bound** to its data (its species' form, its nature, the moves) by
`Wildgrass.pokemon.bind(pokemon)`: done when made, given or restored; a
Pokémon written in the inspector is bound when the engine first takes it.
A word that needs the data on a Pokémon not bound logs it once.

**Words** on it: `is_shiny()`, `is_egg()`, `stat(&"attack")`…,
`max_hp()`, `is_alive()`, `set_hp()` (0 clears the status), `heal()` (HP,
status, PP), `display_name()`, `knows(move)`, `learn(move)` (as when it
grows: the oldest forgotten past four), `forget(move)`, `set_level()`
(within 1 and the level limit; its experience that level's), `cry()`.
The level limit is `Wildgrass.pokemon.level_limit`: the `pokemon`
config's `max_level`, which a game may lower or raise during play (kept
by the save).

**A Godot project made from a Studio project** gets its species and types
too from `import_data.gd`: resources in `pokemon/` and `types/`, their
texts as keys in `locale/data.csv` (`species.<id>.name`,
`species.<id>.form_<n>.name`, `type.<id>.name`…), their pictures copied
into the game's `graphics/` where Studio keeps them (`pokedex/pokefront/`,
`characters/`…) and their cries into `audio/cries/`, a file already there
the same not copied again; then Godot imports them.

## The party: `Wildgrass.party`

Up to six (`party` config's `size`, the reference's 6):
`add(pokemon) -> bool`, `remove(index)`, `swap(a, b)`, `at(index)` (null
past the end), `all()`, `size()`, `is_empty()`, `is_full()`,
`alive_count(among := size())` (alive among the first `among`, as the
reference counts), `heal()`, `has(species)`, `index_of(species)` (-1:
none), `first_alive()` (null: none); the signal `changed`. In a text,
`{party:1}` is the first one's name (`name_text()`: its nickname, else its
species', translated; empty without one there).

- **Added**: bound, then the Pokédex told (seen and caught, its form; not
  an egg), as the reference does; full, it is refused (false, logged): the
  reference stores it in the PC, which is a feature of its own.
- **Kept by the save**, each Pokémon as data (`WgPokemon.to_data()`, a
  Dictionary JSON holds; `WgPokemon.from_data()`, its numbers made whole
  again and its keys names), restored without telling the Pokédex again,
  each bound. The `party` part comes after `pokemon`, before `followers`.
- **The followers** (feature 19): `Wildgrass.followers.follow_party`, off by
  default, kept by the save: on, the line's Pokémon is the party's first
  alive, not an egg, followed again each time the party changes; none
  alive, none follows. `heal()` tells the change too: a fainted first one
  follows again.

## Words for events' scripts (feature 22)

**The engine's**: `party`, `trainer`, `give_pokemon(species, level, options
:= {}) -> bool` (made, added: the Pokédex told), and
`next_message_asks(choices, answered: Callable, cancel := -1)`: the list's
next message asks `choices` (texts or keys), `answered` given the index
taken (`cancel`: what cancelling answers, -1 not allowed); RPG Maker's way
of preparing a choice that the next message shows.

**Studio's**, in the Studio layer:

| Studio | Words |
|---|---|
| `$actors` | `actors`: `at(i)` for `$actors[i]` (from the end below 0; null past it), `empty()`, `size()`, `any(func)`, `find(func)`, `index(func)`, `count(func)`; each Pokémon as Studio's view of it |
| `$pokemon_party`, `PFM.game_state` | `pokemon_party`: `heal_party()`, `pokemon_alive(max := size)`, `size()`, `empty()`, `full()`, `has_pokemon(id, level, form, shiny)` (a species by name or number, an egg too; each other argument only if given) |
| a Pokémon (`PFM::Pokemon`) | Studio's view of a `WgPokemon` (`pokemon` gives it): `id` (its species' number), `db_symbol`, `form` (set: only to a form its species has, its ability following), `level`, `loyalty` (0 to 255), `shiny`, `hp`, `max_hp`, `name` (its species' name, in the language shown), `given_name` (its nickname, else `name`; set to `name`, it has none), `egg()`, `dead()`, `cure()` |
| `PFM::Pokemon.generate_from_hash(…)` | `pokemon_from_hash({…})`: made by `Wildgrass.pokemon.make()` from Studio's keys: `id`, `level`, `shiny` (true: shiny), `no_shiny` (not shiny), `form`, `given_name`, `captured_with` or `ball`, `captured_at`, `captured_level`, `trainer_name`, `trainer_id`, `gender`, `nature` (a symbol or a number), `stats` (IVs) and `bonus` (EVs), each a list in Studio's order of the stats (HP, attack, defense, speed, special attack, special defense), `conditions`, `item`, `ability`, `moves`, `loyalty`; `captured_in` given as a zone's number, `rareness`, `memo_text`, the egg's and the Pokérus's keys: not handled yet, logged once |
| `add_pokemon(id_or_pokemon, level = 5, shiny = false)` | made (`shiny`: true always, 0 never, n one chance in n — the maker's `shiny_rate`, one draw, the Shiny Charm counted —, false by the draws) and added; its switch "stored" (9) off; null and logged if the party is full (no PC yet) |
| `add_specific_pokemon({…})`, `add_rename_pokemon(…)` | `pokemon_from_hash` then added; renaming waits for the naming screen: added, logged once |
| `choice(variable, cancel, choices…)` | `next_message_asks`: the choice taken, from 1, into the variable; `cancel` from 1, -1 or 0 not allowed; the choices as a list, or one after another; a choice `"19, 168 …"` is line 168 of Studio's file 19, as Studio reads it; Studio's colors (`\c[18]`) in a script's own text left out, logged once |
| `ext_text(file, line)` | the text of Studio's file `file`, line `line`, in the language shown: the key `dialogs.<file>.<line>` an imported game has, else Studio's text itself |
| `$user_data[:key]` | `user_data.value("key")`, `user_data.set_value("key", kept)`, in the story (one tool for the game's state): a bool is the flag `user_data.<key>` (false: no flag, read null, false alike in a test), a number or a text the value `user_data.<key>`, a Pokémon (the engine's or Studio's view) its data as a text, the value `user_data_pokemon.<key>`; null erases (`$user_data.delete(:key)`). A Pokémon reads as the party's one of the same code if there is one (Elm's egg, as it hatches), else as a copy of the one kept (a wild Froslass met again with its HP): keep it again to keep a change. A list is kept item by item, each its own key (`battle_arena_win.3`, `player_team.0`), its size too where a script counts it (`battle_arena_win.size`). Anything else (a list, a hash, an object) refused, logged with its key and its type |

**The translator** (feature 22's rules): `$actors` is `actors`,
`$actors[i]` is `actors.at(i)`; `$pokemon_party` is `pokemon_party`;
`PFM::Pokemon.generate_from_hash(id: …)` is `pokemon_from_hash({id = …})`;
on a Pokémon, its members above read (`form`, `loyalty`…), `form`,
`loyalty`, `given_name` and `hp` written, `egg?`, `dead?` and `cure`
called; on `actors`, `empty?` and `size` called; on `pokemon_party`, its
words called. A Ruby block (`{ |pokemon| … }`) stays to translate by hand.
The importer gives each `ext_text(file, line)` of a script it writes (its
own translation or the project's), and each of its texts naming a line
(`"19, 168 …"`), its key in `dialogs.csv`. After importing every map, it
removes the files to translate of scripts no longer waiting (now
translated, or gone), unless someone wrote in them.

**Not handled yet**, logged once: the PC (a full party), the naming screen.
A Pokémon roaming (`$user_data[:roaming_eon]`) comes with its own design.

## In steps

1. The data: moves, abilities, natures, experience; their Studio sources.
2. The trainer; `WgPokemon`: made, stats, experience, moves, the words on
   it; the sample's species and types imported, with their pictures and
   cries.
3. The party, saved; the engine's and Studio's words; the sample's tower:
   its team choice translated by hand (credit to its authors), the arch's
   guardian then letting the player through.

## Checked

On the sample project, imported: every move, ability and nature, each
field and each text in English and French, against Studio's files, a key
of theirs neither read nor named as left out failing; the experience of
each curve up to five levels past the highest, against the formulas
written apart in Python (`tools/judge/data.py`); every species and type,
each field and text, each picture and cry the same bytes as Studio's and
loading (`species.py`); Pokémon of every species at five levels, with
options and with the shiny charm, each draw written down and what Studio's
rules make of them computed apart (`pokemon.py`), their stats and moves
too; the scripts with the party's words, written by the importer, against
a translation written apart (`scripts.py`, `conditions.py`); played
headless (`play.gd`): the guardian stops a player with no Pokémon and sends
the player back; the tower's team choice, its third team taken, gives its three
Pokémon, named in the message in English and in French, and the map; the
guardian then lets the player pass.

## Tests

Data and Pokémon built by the tests: each formula (stats, experience of
each curve), each draw (shiny rate, charm, nature from the code, IV range,
ability chances, gender rate, genderless, held items), the options winning,
the moves learnt and their order, `learn` past four, `heal`, `set_form`;
the party full, removed, swapped, saved and loaded through JSON, the
Pokédex told once; the followers walking its first alive; a script's
choices asked by the next message; each word, the engine's and Studio's
(the hash's keys, the shiny chances, the choice into its variable, Studio's
texts), and each translation rule.

## An egg's pictures (feature 30)

`WgPokemon.picture(kind)` gives a Pokémon's picture as its form, shininess
and gender want; the screens ask it, not its form. An egg shows its form's
`egg_icon` and `egg_front`, else the `pokemon` config's `egg_pictures`
(`{icon, front}`), else none: never its species, nor whether it is shiny.
