This page covers wild battles: how one starts (a step, a tool, an event, code), what the player sees, and what the engine does after it: experience, a catch, a defeat and its return point.

> **Example:** a Snorlax sleeps across Route 12. When the player wakes it, a battle starts that the player cannot run from; once it is beaten or caught, the road is free. If the player loses, they wake up in the last Pokémon Center they visited.

## Principle

`Wildgrass.battles.start_wild(found)` plays a wild battle against one Pokémon, or two when it brings another in its `others` (a double), three when it brings two (a triple), and returns how it ended. The engine sets it as `Wildgrass.encounters.start`, so every wild Pokémon that comes out fights (see [Add wild Pokémon](Add-wild-Pokemon)).

A battle, in order:

1. The `battle_start` sound plays on the map. The map's music and ambience are kept.
2. The battle music starts: the one an event chose (the event command `WgEventBattleMusic`, kept in `Wildgrass.audio.battle_music` and saved), else the `wild_battle` sound.
3. The screen `battle_transition` flashes three times white and three times black (1.5 s), then fades to black (0.5 s).
4. The screen `battle` opens: the picture an event chose (`WgEventBattleBackground`, until the next warp), else the map's `battle_background`, or a sky and a ground drawn by the engine. A map marked `outside` gives the battle its weather: rain, harsh sunlight, a sandstorm, hail, snow or fog.
5. "A wild … appeared!", the player's first able Pokémon is sent out. Each turn the player picks **FIGHT**, **BAG**, **POKÉMON** or **RUN**. In a double, both foes slide in together, the player's first two able come out, and each chooses in turn: a move that may hit more than one asks its target, Cancel on the menu goes back to the first one's choice; a ball is refused while two foes stand.
6. The battle ends. The map's music comes back.

The result:

| Result | When |
|---|---|
| `won` | the foe fainted |
| `lost` | the player has no Pokémon able to fight |
| `fled` | the player ran away, or used a fleeing item |
| `caught` | a ball caught the foe |
| `blown_away` | a move (Roar, Whirlwind) blew the wild Pokémon away, or the lone wild Pokémon's blew the player's away |
| `foe_fled` | the foe ran away ("The wild … fled from battle!", `foe_flees`) |
| empty | it could not be played: no species, no party, or no battle screen |

## Where things go

| What | Where | Format |
|---|---|---|
| The battle rules (fleeing, experience, losing, catching) | `res://config/battle.json` or `.tres` | `WgBattleConfig`, see [Tune battles](Tune-battles) |
| The sounds and musics | `res://config/audio.json` | roles `battle_start`, `wild_battle`, `wild_victory`, … (see [Tune battles](Tune-battles)) |
| A map's battle background | the map's `battle_background` | `Texture2D`, 320×240 |
| The return point | story values named in the `battle` config | the map's number and a cell |
| The words | your translations | keys `wg.battle.*`, `wg.wild.appeared` |

## Steps

1. **Give the battle its sounds.** In `res://config/audio.json`, name a file for `wild_battle` (the battle music), `wild_victory` (played once a wild Pokémon is beaten) and the other roles you want. Every role is silent until named. See [Play music and sounds](Play-music-and-sounds).
2. **Give each map its background.** Select the map's root node (`WgMap`), and in the Inspector drop a 320×240 picture on `battle_background`.
3. **Set where a defeat sends the player.** Number your maps in the `map` config's `numbers` (see [Add a map](Add-a-map)), then name three story values in `res://config/battle.json`:

   ```json
   {
   	"return_map_variable": "return_map",
   	"return_x_variable": "return_x",
   	"return_y_variable": "return_y",
   	"defeat_common_event": 3
   }
   ```

   At each Pokémon Center, set them (a nurse's event, or code):

   ```gdscript
   Wildgrass.story.set_value(&"return_map", 3)
   Wildgrass.story.set_value(&"return_x", 18)
   Wildgrass.story.set_value(&"return_y", 42)
   ```

   Common event 3 heals the party there: the engine does not heal it when it sends the player back (see [Add a common event](Add-a-common-event)).
4. **Start a battle of your own.** In an event's script or your code:

   ```gdscript
   var result := await Wildgrass.battles.start_wild(
   	{"species": &"snorlax", "level": 30, "gender": WgPokemon.Gender.MALE, "can_flee": false}
   )
   if result in [&"won", &"caught"]:
   	Wildgrass.story.set_flag(&"snorlax_gone")
   ```

   A battle started this way skips the `wild_encounter` hook, and the foe is not marked seen in the Pokédex. To go through both, call `await Wildgrass.encounters.meet(found)` instead.

## What a battle is given

`start_wild(found)` reads:

| Key | Meaning | Default |
|---|---|---|
| `species`, `level` | the foe | required, `1` |
| `form`, `gender` | its form, its `WgPokemon.Gender` (`MALE`, `FEMALE`): give it, else a species with genders comes out genderless | `0`, `NONE` |
| `shiny_rate`, `shiny` | its chance to be shiny, or `true` to force it | the maker's |
| `nature`, `held_item` | given to it | drawn, none |
| `shiny_chance`, `shiny_tries`, `nickname`, `ball`, `ability`, `friendship`, `moves`, `ivs`, `evs`, `trainer_name`, `trainer_id` | given to the maker as they are (`MAKER_OPTIONS` of `WgEncountersService`; see [Give the player a Pokémon](Give-the-player-a-Pokemon)) | the maker's |
| `pokemon` | a Pokémon you made or kept, fought instead of one made from the species: it keeps its HP, status and PP after the battle, so a quest's Pokémon stays hurt between tries | none |
| `can_flee` | the player may run away | `true` |
| `can_lose` | losing does not send the player back | `false` |
| `foe_flees` | the foe runs away as soon as nothing holds it in (Mean Look, Wrap), after the moves of priority −7 and up, by speed against those of −7; held, it thinks as a trainer's AI of level 3 | `false` |
| `battle_script` | the battle's own `WgBattleScript`, a new one each battle: its rules, its lines (see [Change a battle's rules](Change-battle-rules)); the `wild_encounter` hook may add it | none |
| `safari` | a Safari battle ([below](#a-safari-battle)): one against one, whatever is beside the foe | `false`; `true` during a visit (see [Set up a Safari Zone](Set-up-a-Safari-Zone)) |
| `tool` | a rod (`old_rod`…): the Lure and Dive Balls read it | empty |

The `battle` config's `no_escape_flag`, a story flag, also keeps the player from running away; the battle clears it once over.

A trainer may walk with the player: while the story value the `battle` config's `wild_ally_variable` names holds a trainer's number, every wild encounter brings two Pokémon (a single table's too), and the trainer fights beside the player, two at a time, its Pokémon after the party's, its AI and its own bag (see [Tune battles](Tune-battles)). A wild battle against one Pokémon (a rod, an event's) is fought alone. An unknown trainer, or one with no Pokémon, is logged and the battle fought without it. While `wild_second_ally_variable` names a second trainer, the first named or not, every encounter brings three Pokémon, fought three at a time, the trainers named beside the player; beside two wild Pokémon only the first named comes.

## What the player does

- **FIGHT**: the moves, their type and PP. A move without PP is refused. With no usable move, the Pokémon struggles.
- **BAG**: the bag in its battle mode (see [Make an item work in battle](Make-an-item-work-in-battle)).
- **POKÉMON**: the party screen in its battle mode: switch, or look at a summary. While the Pokémon on the field is held in (Wrap, Mean Look), each switch is refused there, "Pichu can't be switched out!", the screen staying. When the Pokémon on the field faints, the party screen opens to choose the next one, Cancel refused.
- **RUN**: it succeeds if the player's Pokémon is faster; else by a draw that gets better at each try. A Ghost type always gets away. Refused when the battle forbids it: "You can't escape!".

The Pokémon choosing bounces while its menu, its moves or its target show, its bar the other way.

The foe picks a usable move at random, leaving aside a status move that can no longer work (its AI is level 0; see [Add a trainer](Add-a-trainer)). Hold the `battle` config's `fast_action` key to play the screen faster.

## A Safari battle

`await Wildgrass.battles.start_wild({"species": &"chansey", "level": 25, "safari": true})`: the wild Pokémon is not fought. The party stays out of it, and the menu has four choices:

- **BALL**: throws a `safari_ball` from the bag. With none left, the Pokémon flees.
- **BAIT**: easier to catch, and nine times in ten readier to flee.
- **MUD**: less ready to flee, and nine times in ten harder to catch.
- **RUN**: always works.

After each throw that does not catch, the Pokémon flees (`foe_fled`) or watches; the lower its species' catch rate and the faster it is, the sooner it flees. The effects add up, six times at most either way. The keys of the last item and of the bars say how many balls are left.

The ball, the chance of the second effect and the pictures thrown are the `safari` config's (see [Tune battles](Tune-battles#the-safari-config)). For a zone where every wild battle is one, with balls given and steps counted: [Set up a Safari Zone](Set-up-a-Safari-Zone).

## After the battle

- **Experience.** Each foe knocked out or caught gives its experience and its EVs. The gauge fills, a level shows its screen, a new move is learnt or offered (see [Make Pokémon grow](Make-Pokemon-grow)).
- **The Pokédex and quests.** A foe that fought counts toward the quests' `see_pokemon`. One knocked out counts as defeated in the Pokédex (`Wildgrass.pokedex.defeated(species)`) and toward `beat_pokemon`; one caught toward `beat_pokemon` and `catch_pokemon` (see [Set up a quest](Set-up-a-quest)).
- **Caught.** The `caught` jingle, then the `wild_victory` music (it also plays once a beaten foe's turn is all played). A species never caught before is marked caught; if the Pokédex is open, "…'s data was added to the Pokédex." and its entry. If the `battle` config's `nickname_question` is on (default), the player may name it (12 letters). It joins the party, else a box ("… has been transferred to …!"). See [Store Pokémon in boxes](Store-Pokemon-in-boxes).
- **Won, fled or caught.** Each Pokémon that gained a level and can evolve evolves now, over the battle screen, which closes after the last.
- **Lost** (unless `can_lose`):
  1. "… has no more Pokémon that can fight!", "… panicked and dropped $…", "… blacked out!".
  2. The money lost is `payout[badges] × the party's highest level`, at most what the player holds. `payout` is `[8, 16, 24, 36, 48, 64, 80, 100, 120]`; the badges are the trainer's (see [Give badges](Give-badges)).
  3. With a return point: the player is sent there, facing up; the wild countdowns are drawn again; `defeat_common_event` starts. The event that started the battle stops.
  4. Without one: the party is healed where the player stands.
- **Lost with `can_lose`**: nothing is said, nothing is taken, the party stays as it is, the event goes on.

Every Pokémon keeps its HP, status, PP and held item from the battle.

## The battles in code

| Call | Does |
|---|---|
| `start_wild(found)` | the wild battle above; its result |
| `play(battle)` | plays a `WgBattle` you made on the screens, with everything above; its result |
| `return_point()` | `{map, cell}` a defeat sends the player to; `{}` if none |
| `lose_money()` | takes and returns the money a defeat costs |
| `keep_caught(battle)` | gives the caught Pokémon its ball and sends it to the party or a box: `{where, box}` |
| `dex_shows()` | the Pokédex is open (its config's `condition`) |
| `seed(value)` | the same battles again |
| `config()` | the `battle` config (`WgBattleConfig`) |
| `has_room()` | a caught Pokémon has somewhere to go: the party, else a box |

`Wildgrass.battles` is a `WgBattlesService`. To play a battle step by step without a screen, see [Drive a battle in code](Drive-a-battle-in-code).

## Check it

Set the `encounters` debug tool to **Encounters: always** (pause menu, **Debug → Engine**): each step in the grass starts a battle. A battle that cannot be played says why in the log, channel `battle` (see [Read the log](Read-the-log)).

## See also

- [Add wild Pokémon](Add-wild-Pokemon): where they come from.
- [Add a trainer](Add-a-trainer): a trainer's battle.
- [Tune battles](Tune-battles): every rule and the screens.
- [Event commands](Event-commands): **Wild Battle** and **Battle Music**.
