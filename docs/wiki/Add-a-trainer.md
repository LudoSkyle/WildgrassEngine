This page covers trainers: making one, its Pokémon, its money, how it fights (its AI and its bag), starting its battle, and what the player wins or loses.

> **Example:** Youngster Joey stands on Route 30 with a Rattata of level 4. When the player talks to him, he challenges them; beaten, he says "My Rattata is the best… in a way!" and pays 64 money.

## Principle

A trainer is a `WgTrainer` resource. `Wildgrass.battles.start_trainer(id)` fights it on the battle screen and returns `won` or `lost`.

- Its Pokémon are **made fresh for each battle** from its `party` rows: a rematch finds them healed.
- The player cannot run away. A ball thrown at its Pokémon is blocked ("Don't be a thief!") and goes back to the bag, unless the ball's `data` says `thief`.
- Its Pokémon give 1.5 times the experience of a wild one.
- Won: the trainer's words, then its money: `money × the level of its last Pokémon on the field`, doubled when one of the player's Pokémon that fought holds an item of the `battle` config's `prize_items` (`amulet_coin`, `luck_incense`).
- Lost: the trainer's `lost_text`, then the player gives money to the winner and is sent back, as after a wild battle (see [Start a wild battle](Start-a-wild-battle)). With `can_lose`, only the `lost_text`: nothing is taken, the player stays.
- Its **AI level** (`ai`, 0 to 7, default 1) decides how its Pokémon choose: from level 1 they weigh their moves, from level 4 they may switch and use the items of its `bag` (below).
- On the battle screen its artworks come over the sixth generation's VS: the small one slides in, the big one shows, it challenges the player, its big one leaves as it sends its first out, and its first Pokémon comes out of its ball. It comes back once the battle is over, won or lost, before its last words, each of its own Pokémon still out (in a rotation battle, the two at its back too) first gone back to its ball; the player's stay out. A battle whose transition id is not 0 opens as the first games' instead: no VS, its `picture` slides in from the left as the player's from the right, goes right as it sends its first out, and comes back from the right at the end. While the player chooses, the party balls of both sides show (fine, a status, fainted, or none): the screen's `PartyBalls` node, a `WgBattlePartyBalls` a look can extend to draw them its own way.
- When one of its Pokémon faints and another comes, the player is asked "Youngster Joey is about to send in Rattata. Will you switch your Pokémon?" first: yes opens the party (which may be cancelled) and the player's switch comes first. Not when the player's Pokémon fainted too or has no other able to fight, nor with the `battle_style` option set to "Set" (see [Add an option](Add-an-option)).
- Its musics: the battle's, `start_trainer`'s `music`, else its `music`, else the `trainer_battle` sound; won, its `won_music`, else the one an event chose (`WgEventBattleMusic` with `won`), else `trainer_victory`; lost, its `lost_music`, played as the player's last Pokémon faints (none: the battle's goes on). The music an event chose for wild battles (`WgEventBattleMusic`) is not used.

## Where things go

| What | Where | Format |
|---|---|---|
| A trainer | `res://trainers/<id>.tres` | `WgTrainer` resource |
| Its words | its `won_text`, `lost_text`: a text key or the words | text |
| The battle's words | your translations | keys `wg.battle.trainer.challenge`, `.sent_out`, `.withdrew`, `.switch_offer`, `.defeated`, `.prize`, `.paid`, `wg.battle.item.used`, `wg.battle.no_running` |
| What each AI level does | `res://config/battle.json`, `ai_levels` | lists of words (below) |

The folder is the project setting *wildgrass/paths/trainers*. A Studio project's trainers come with its data import ([Studio: import a project](Studio-Import-a-project)), `trainer_<number>` each.

## Steps

1. **Create the trainer.** In the FileSystem dock, right-click `res://trainers/`, *New Resource…*, choose `WgTrainer`, save it as `joey.tres`. Set:

   | Field | Meaning | Joey |
   |---|---|---|
   | `id` | the name `start_trainer` uses | `joey` |
   | `title`, `name` | its class and its name: "Youngster Joey" | `Youngster`, `Joey` |
   | `party` | its Pokémon, in order (below) | one row |
   | `money` | the money won: this times its last Pokémon's level (fighting double, each place's last) | `16` |
   | `double` | it fights two at a time: its first two come together (below) | off |
   | `triple` | it fights three at a time, alone: its first three come together (below) | off |
   | `rotation` | it fights in rotation, alone: one at the front, two at its back (below) | off |
   | `ai` | its AI level, 0 to 7 (below) | `1` |
   | `bag` | the items it may use in battle and how many (below) | empty |
   | `won_text` | said once the player won; empty: nothing | `trainer.joey.won` |
   | `lost_text` | said once the player lost; empty: nothing | `trainer.joey.lost` |
   | `picture` | its picture in battle, in the middle of the VS's band when it has no artworks, and the one shown when its battle opens as the first games'; none: no picture | `joey.png` |
   | `artwork_big` | its big artwork as its battle starts, its foot at the screen's; none: its `picture` | `joey_big.png` |
   | `artwork_small` | its small artwork, sliding in first; none: its big one | `joey_small.png` |
   | `vs_bar`, `mugshot` | its bar and its mugshot as a gym leader's or Team Rocket's battle starts (Studio's look, transitions 3, 10 and 11); none: not drawn, the rest plays | none |
   | `music`, `won_music`, `lost_music` | music names (see [Play music and sounds](Play-music-and-sounds)); empty: the `audio` config's | empty |
   | `battle_script` | its battles' own script, a script of yours extending `WgBattleScript`, a new one each battle; with several trainers, the last of the foes', then the allies', that has one; `start_trainer`'s `battle_script` option goes first (see [Drive a battle in code](Drive-a-battle-in-code)) | none |

2. **Give it its Pokémon.** Each row of `party` is a Dictionary: `species` and `level`, or a level drawn between `min_level` and `max_level`, plus any option of `Wildgrass.pokemon.make()`: `form`, `shiny`, `shiny_rate`, `shiny_chance`, `gender`, `nature`, `ability`, `held_item`, `moves`, `ivs`, `evs`, `friendship`, `nickname`, `ball` (see [Give the player a Pokémon](Give-the-player-a-Pokemon)). A `form` of -1 is drawn for each battle among the species' forms below 30, unless the species has a form rule (`Wildgrass.pokemon.form_rules`), which then decides; a wild encounter's -1 too. A row of an unknown species is left out and logged. A row may instead hold a Pokémon ready, `{"pokemon": made}`: each battle fights a copy of it, so it is the same in the next one.

   | Key | Joey's Rattata |
   |---|---|
   | `species` | `rattata` |
   | `level` | `4` |
   | `moves` | `["tackle", "tail_whip"]` |

3. **Start the battle** from the trainer's event: a **Trainer Battle** command (`WgEventTrainerBattle`, its `trainer` set to `joey`). Once fought, it turns the event's local switch `A` off and, won, `B` on: give the event a page with the condition local switch `B` for the trainer beaten for good; a trainer that won is back at its first page and fights again. `can_lose` and `music` are `start_trainer`'s options below; `disable` and `enable` name other switches, or none. Or from a script, or your code:

   ```gdscript
   var result := await Wildgrass.battles.start_trainer(&"joey")
   if result == &"won":
   	Wildgrass.story.set_flag(&"joey_beaten")
   ```

   For a rival the player may lose to, `start_trainer(&"rival_1", {"can_lose": true})`: losing sends no one back, and the story goes on either way. `{"music": &"rival_theme"}` gives this battle its own music.

   **Two trainers together**: `start_trainer(&"amy", {"with": &"lou"})`, or the command's `with_trainer`. They challenge together ("You are challenged by Twins Amy and Ace Lou!"), fight two at a time, each sending its own to its place (Amy's on the left; their two lines in one box), each with its AI level and its bag. Once one has no Pokémon left, its place stays empty. Beaten, both are named, each says its `won_text`, and the money is each place's trainer's `money` times its last Pokémon's level. The music is the first's. A trainer alone fighting two at a time: its `double` on.

   **Three trainers together**: `start_trainer(&"amy", {"with": &"lou", "third": &"kim"})`, or the command's `with_trainer` and `third_trainer`: a triple, three at a time. They challenge together ("You are challenged by Twins Amy, Ace Lou and Kid Kim!"), each sends its own to its place, left to right (three lines in one box: the third comes up at Confirm), and, beaten, each is said defeated, one line each. A trainer alone fighting three at a time: its `triple` on; beside it an ally (`ally`) stands in the middle, the player's at the ends. A trainer of three beside another one fights double.

   **Beside an ally**: `start_trainer(&"amy", {"ally": &"lou"})`, or the command's `ally_trainer`: Lou fights beside the player, two at a time ("Red sent out Plainmon!" and "Ace Lou sent out Aquamon!", one under the other in one box). The player chooses for their own; Lou's Pokémon think at Lou's AI level, use Lou's bag, and are replaced from Lou's party. The battle is lost once the player's own are down, unless `ally_can_win` (the command's too): then Lou fights on alone, the player choosing nothing more, and the battle is won if Lou beats the foes, lost once Lou's are down too. Only the player's gain experience. On the screen, Lou's `picture` stands beside the player's from behind, cut in frames as the player's, and leaves with it. In the wild, see [Start a wild battle](Start-a-wild-battle).

   **In rotation**: a trainer whose `rotation` is on, or `start_trainer(&"amy", {"rotation": true})` for one battle, or the command's `rotation`: a rotation battle, as the main games' fifth generation. The first three of each side come out together ("Ace Amy sent out Flamon, Aquamon, and Icemon!"): the first at the front, fighting, the two others at its back, out of reach. With a move, the front may rotate one at its back in ("Amy's Pokémon rotated to the right!"), before any move, and that one uses the move. A fainted front is replaced from the bench; with none left, the one at the back on the left rotates in by itself. No player is asked to switch. A trainer whose `ai` may switch (level 4 and up) rotates too, when the one at its back has a better move than its front's; below, it never rotates. Beside another trainer or an ally, `rotation` is unread. A Studio trainer has no such field: start the battle from a script with the option. The battle in code: [Drive a battle in code](Drive-a-battle-in-code).

   **Beside two allies**: add `second_ally` (`{"ally": &"lou", "second_ally": &"kim"}`), or the command's `second_ally_trainer`: a triple, the player's, Lou's and Kim's Pokémon in turn in the three places, each said by its own in one box. Each ally thinks, uses its bag and Mega Evolves on its own; Kim's picture stands a step right of Lou's (the screen's `Ally2` node).
4. **Hide the battle once won** from a script: give the trainer's talk a state with the condition `joey_beaten` (see [Add an NPC](Add-an-NPC) and [Set story flags](Set-story-flags)).

**A trainer made in code**: `start_trainer` also takes a `WgTrainer` you built, in no `trainers` folder, as do `with`, `third`, `ally` and `second_ally`:

```gdscript
var marie := WgTrainer.new()
marie.title = "Scientist"
marie.name = "Marie"
marie.party.assign([{"pokemon": razor}])
var result := await Wildgrass.battles.start_trainer(marie, {"max_level": 32})
```

**A level cap**: `{"max_level": 32}`. Every Pokémon above 32, on both sides, fights at 32: its stats are recomputed, and it keeps its share of its HP. The player's Pokémon fight as copies, and no experience is gained. Once the battle ends, the party is as it was: HP, status, PP, held items, friendship and forms. Items used from the bag stay used, and money is won or lost as usual.

`start_trainer` returns empty, logged, when the trainer (or the one `with` names) is unknown, has no Pokémon, or the party has none able to fight.

## Its sight

A trainer that sees the player walks up to it and challenges it. Give its event three pages:

1. **It watches.** No condition, trigger parallel. Its list: a `WgEventIf` of kind `PLAYER_SEEN` (`number` `0`, this event; its `reach`, e.g. `4`; `able_to_fight` on; the player talking to it counts too), and in its block a `WgEventSetLocalSwitch` turning `A` on.
2. **It walks up and fights.** Condition `local:A`, trigger autorun, so the player cannot move meanwhile. Its list: a **Trainer Sight** command (`WgEventTrainerSight`: `trainer` `joey`, `text` its challenge), then the **Trainer Battle** command (above), which turns `A` off and, won, `B` on.
3. **Beaten, it talks.** Condition `local:B`, trigger action.

A trainer that won is back at its first page and sees the player again. What it sees: the player on its level, at most `reach` cells ahead, nothing in the way (a wall, another character); with a band (`side`), also on the lines beside, the way across clear. A trainer that goes through walls sees as any other. Without `able_to_fight`, `PLAYER_SEEN` sees a player with no Pokémon able to fight too (an event may stop a player that has none); with it, the trainer does not, so `A` is never on without a battle to fight, and it sees the player once a Pokémon can fight. Mid-step, the player counts on the cell it steps to: seen as its step onto the line starts, it stops there. A running player it sees ends its step at its pace. The page `A` shows starts in the same frame, so the player never takes another step in between.

The sight command turns the trainer to the player; unless the player spoke to it (the action key), next to it or not, the command's `sound` (else the `exclamation` sound) and the emotion (the particle `exclamation`) show over it; its eye music plays (the command's `music`, else its `eye_music`, else the `trainer_eye` sound), and the map's comes back after the battle. `sound_volume`, `sound_pitch`, `music_volume` and `music_pitch` (1: as the file) play them louder, softer, higher or lower. It walks up a step at a time, the longer way first; blocked both ways, it stops where it is and speaks there.

## Its AI

Each turn, each of its Pokémon weighs every move it may use, plus a switch and an item when its level allows; the heaviest is chosen, a tie drawn. What a level sees is the `battle` config's `ai_levels`, one list per level:

| Level | Default list |
|---|---|
| 0 | none: a wild Pokémon's level |
| 1 | `power` |
| 2 | `power`, `effectiveness` |
| 3 | `power`, `effectiveness`, `kind` |
| 4 | `power`, `effectiveness`, `kind`, `switch`, `items`, `mega` |
| 5 | level 4's, `target` |
| 6 | level 5's, `heal` |
| 7 | level 6's, `read_moves` |

| Word | What the Pokémon does |
|---|---|
| `power` | a damaging move weighs more as its power grows, against the game's other moves; a status move weighs less each turn since it came out |
| `effectiveness` | the type effectiveness and the same-type bonus count, of the type the move would be played with (Weather Ball in the rain is Water, a skin's Normal moves its type); a move that cannot touch its target weighs nothing |
| `kind` | its Attack against the target's Defense (special ones for a special move) counts, and a move's own weighing (see [Write a move effect](Write-a-move-effect)) |
| `switch` | when no move weighs more than the danger it is in (a draw), it may switch to the Pokémon of its bench whose best damaging move weighs most; not while held in (Wrap, Mean Look; a Ghost always may), seldom just after coming out |
| `items` | it may use a boost from its bag |
| `heal` | it may also use an HP item from its bag at `ai_heal_threshold` of its HP or less (10 %), and a cure for its status |
| `read_moves` | the danger of `switch` is the heaviest move its foes used, not a draw |
| `target` | in a double, a move on one target is weighed on each foe it may aim at, and aims at the one it weighs most on (a tie drawn); below it, the foe is drawn first, and the move weighed on it |
| `mega` | it Mega Evolves whenever it can, unless it switches: once a battle, with an item of its trainer's bag allowing it (see [Tune battles](Tune-battles)) |

At every level:

- A trainer's Pokémon never chooses a move whose procedure the engine does not have. With no move left: Struggle.
- A status move whose every status can no longer work (Thunder Wave on a paralysed Pokémon) weighs little.
- A move on several Pokémon (Earthquake, Heal Bell, Rain Dance) weighs the mean of its weights on all it reaches, its partner included: Earthquake against a Flying type and another foe weighs about half.
- When its Pokémon faints, the next one is the bench Pokémon whose best damaging move weighs most on the player's.

A wild Pokémon is level 0: a usable move at random, and the first able Pokémon of its side comes next.

## Its bag

`bag` lists the items its AI may use, by id, and how many: `{&"potion": 2, &"x_attack": 1}`. Each battle uses a copy, so a rematch finds it full. Only the items of the `battle` config's lists are ever used: `ai_boost_items` (X items, Dire Hit, Guard Spec), `ai_heal_items` (Potion… Full Restore, Oran and Sitrus Berries) and `ai_cure_items` (by status); see [Tune battles](Tune-battles). Each must exist in your items with a battle kind (see [Make an item work in battle](Make-an-item-work-in-battle)), and is used only when it would work. The battle says "{name} used {item}.", with the trainer's name.

## Fields kept for later

`WgTrainer` also has `eye_music` (the music as it spots the player). The engine does not read it yet.

## Trainers in code

`Wildgrass.battles.trainers` finds trainers: registered first, then `res://trainers/<id>.tres`, then the sources.

```gdscript
var trainer := WgTrainer.new()
trainer.id = &"lass_1"
trainer.title = "Lass"
trainer.name = "Dana"
trainer.money = 24
trainer.ai = 4
trainer.bag[&"x_attack"] = 1
trainer.party.assign([{"species": &"pidgey", "min_level": 5, "max_level": 7}])
Wildgrass.battles.trainers.register(trainer)
```

| Call | Does |
|---|---|
| `trainers.register(trainer)` | makes it known by its `id`; it wins over a resource |
| `trainers.add_source(read, ids)` | trainers from another origin: `read(id)` returns a `WgTrainer` or null, `ids()` the ids it has |
| `trainers.find(id)` | the trainer, or null (logged once) |
| `trainers.ids()` | every trainer known |
| `start_trainer(id, options)` | its battle (`id` an id, or a `WgTrainer` made in code); `options`: `can_lose` (`false`), `ally_can_win` (`false`: beside an ally, the battle goes on once the player's own are down), `music` (none), `with` (none: a second trainer's id or `WgTrainer`, fighting beside it), `ally` (none: a trainer's id or `WgTrainer` fighting beside the player), `second_ally` (none: a second one beside them, three at a time), `team` (the party: the Pokémon fighting for the player, as `Wildgrass.party.chosen_team()` after the party screen chose a team), `max_level` (`0`, none: the level cap, the party given nothing back), `battle_script` (none: the battle's own script, see [Drive a battle in code](Drive-a-battle-in-code)) |
| `trainer.make_party(Wildgrass.pokemon)` | its Pokémon, made as a battle makes them |

## See also

- [Start a wild battle](Start-a-wild-battle): the screen, experience, a defeat.
- [Tune battles](Tune-battles): `prize_items`, the AI's item lists, the losing rules.
- [Drive a battle in code](Drive-a-battle-in-code): a trainer's battle without a screen (`WgBattleSetup.trainers`).
