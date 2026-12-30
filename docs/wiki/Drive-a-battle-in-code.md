This page covers a battle without its screen: making one from a setup, giving the player's choices, reading what happened, and the classes a battle is made of.

> **Example:** your game has a "battle simulator" in the Pokémon Center that fights the player's party against a test Pokémon and prints who would win; or a test of your own move effect that plays three turns and checks the damage.

## Principle

A battle's logic is a `WgBattle`: no node, no screen. The battle screen only plays what it writes.

- `WgBattleSetup` says who fights and the rules; `Wildgrass.battles.create(setup)` makes the battle.
- Each call returns what happened as a list of `WgBattleEvent`s, in order: a message, HP going down, a faint…
- `needs()` says what the battle waits for: the player's **choice** for its Pokémon on the field (in a double, for each in turn), a **replacement** for one that fainted, an **offer** to switch before a trainer sends its next Pokémon, or **none** once over.
- The foe chooses by itself, by its trainer's AI level; a wild one, a usable move at random (see [Add a trainer](Add-a-trainer)).
- The battle works on `WgBattler`s, copies of the Pokémon. At its end, it writes back on each Pokémon its HP, status, PP and held item; experience and levels are written as they come.
- Its four draws (damage, critical hits, accuracy, the rest) are seeded by `seed_all(value)`: the same seed plays the same battle.

A battle made in code does nothing around it: no transition, no music, no money, no evolution, no return point. It only uses the bag's items the player chooses, and sees each foe in the Pokédex as it comes out. `await Wildgrass.battles.play(battle)` plays it on the screens with all of that (see [Start a wild battle](Start-a-wild-battle)). Once a battle so played ends, `Wildgrass.battles.ended` is emitted with its result (`won`, `lost`, `fled`, `caught`, `blown_away`, `foe_fled`), before the player is sent back.

## Where things go

| What | Where | Format |
|---|---|---|
| Your code | any script | GDScript |
| The rules it reads | `res://config/battle.json` | `WgBattleConfig`, see [Tune battles](Tune-battles) |
| The words of its messages | your translations | keys `wg.battle.*` |

## Steps

1. **Make the setup and the battle**, seeded:

   ```gdscript
   var foe := Wildgrass.pokemon.make(&"rattata", 3)
   var setup := WgBattleSetup.wild(Wildgrass.party.all(), [foe])
   setup.can_flee = false
   var battle := Wildgrass.battles.create(setup)
   battle.seed_all(42)
   ```

2. **Play it to its end.** Start it, then answer what it needs:

   ```gdscript
   var events := battle.start()
   while not battle.is_over():
   	if battle.needs()["kind"] == &"offer":
   		events.append_array(battle.replace(-1))  # no switch
   	elif battle.needs()["kind"] == &"replace":
   		var next := battle.sides[0].find_custom(
   			func(other: WgBattler) -> bool:
   				return other.is_alive() and not other.on_field() and not other.pokemon.is_egg()
   		)
   		events.append_array(battle.replace(next))
   	elif battle.needs()["kind"] == &"revive":
   		var fainted := battle.sides[0].find_custom(
   			func(other: WgBattler) -> bool:
   				return not other.is_alive() and other.trainer_index == 0
   		)
   		events.append_array(battle.replace(fainted))
   	else:
   		var own: WgBattler = battle.needs()["battler"]
   		var usable := battle.usable_moves(own)
   		events.append_array(battle.choose(WgBattleChoice.use(usable[0] if not usable.is_empty() else 0)))
   		if battle.has_chosen():
   			events.append_array(battle.play_turn())
   ```

   With no usable move left, any move choice struggles.
3. **Read what happened.**

   ```gdscript
   for event in events:
   	if event.kind == &"message":
   		print(Wildgrass.texts.label(event.key, event.values))
   	elif event.kind == &"hp":
   		print("%s: %d → %d HP" % [event.battler.name(), event.from, event.to])
   print(battle.result)   # won, lost, fled, caught, blown_away, foe_fled
   ```

A double in code: `setup.double = true`, two foes or more in the setup's foe side. Each of the player's Pokémon on the field chooses in turn, `needs()["battler"]` the one choosing; `take_back()` undoes the last choice (an item goes back to the bag); `play_turn()` once `has_chosen()`. A move on one target asks its place, `WgBattleChoice.use(index, side, position)`; `choosable_targets(user, move)` lists who it may aim at (none: it needs no aim).

A triple in code: `setup.triple = true`. A move on one, or on all, next to its user reaches the places one apart from its own: the middle reaches all three, an end not the far end; `choosable_targets()` lists those. Beside an ally, or against two trainers, the places are dealt to each one's Pokémon in turn (the player's at the ends, the ally's in the middle). A Pokémon at an end may shift to the middle as its action, before any move, `WgBattleChoice.shift()` (`can_shift(battler)` says if it may); once one is left on each side, two places apart, both shift to the middle at the turn's end. A `swap` event tells the screen two changed places. On the battle screen, the six places stand as the reference's (`triple_anchors`, `triple_bars`, `triple_banners`), the targets three a row, and the `description_action` key (X) shifts the one choosing instead of showing the last item.

A rotation battle in code: `setup.rotation = true`. One of each side fights at the front (`places()` 1); the next two stand at its back, out but off the field (`WgBattler.ring`, `left` or `right`; `in_ball()` false), and `ring(side)` gives the three, `[front, left, right]`, null where none stands. A move choice may rotate first: `var choice := WgBattleChoice.use(0)` then `choice.rotate = &"left"` brings the one at the left in, which uses its move 0; `can_rotate(battler, way)` says if it may. The rotation goes with the switches, before any move; it keeps the stages, the status and the effects, and at the back nothing counts down. The three turn as a wheel (the left one in: left, right, front), "{trainer}'s Pokémon rotated to the right!" (`wg.battle.rotate.right`, `wg.battle.rotate.left`), and a `rotate` event tells the screen. A switch takes one in its ball, never one at the back; a fainted front is replaced from the bench, else the one at the back on the left rotates in at the turn's end.

What a rotation is not: a switch. No ability of coming in or going out acts (no Intimidate, no Natural Cure, no Regenerator), no hazard, no Pursuit chasing it; a primal weather still ends as its holder rotates out, and a Pokémon carried up by Sky Drop is let go, unhurt. The one rotated in has its first turn out (`WgBattler.first_turn_out()`): Fake Out works. Only the front plays: no ally, so Helping Hand and Ally Switch fail; nothing of the field reaches one at the back (Leech Seed, Perish Song's count), but Heal Bell cures the whole party. Nothing holds a rotation in (Mean Look, Shadow Tag), a forced move (recharging) takes none, and Roar or U-turn reach only the bench.

A trainer's battle in code: `setup.kind = &"trainer"` and `setup.trainers.assign([trainer])`; its words, its AI level and its prize come with it; `setup.trainer_bags.assign([trainer.bag.duplicate()])` gives its AI its items (see [Add a trainer](Add-a-trainer)). Two trainers: both in `trainers`, a bag each in `trainer_bags`, the foe's side holding the first's Pokémon then the second's, and `setup.trainer_indexes[1]` saying whose each one is (`[0, 0, 1]`), before `create()`; with `double` on, each sends its own to its place.

## `WgBattleSetup`

| Field | Meaning | Default |
|---|---|---|
| `kind` | `wild` or `trainer` | `wild` |
| `sides` | the player's Pokémon, then the foe's: `[[…], […]]` | empty |
| `trainers` | the foe's `WgTrainer`s | none |
| `trainer_bags` | each trainer's items its AI may use and how many, used up by the battle (`start_trainer` puts a copy of each trainer's `bag`) | empty |
| `trainer_indexes` | each side's Pokémon's trainer, by party order: on the foe's side, an index into `trainers`; on the player's, 1 for the ally's | none: the first's |
| `ally`, `ally_bag` | the trainer beside the player and its items (its Pokémon after the party's on the player's side) | none |
| `can_flee`, `can_lose` | the player may run; losing sends nobody back | `true`, `false` |
| `ally_can_win` | beside an ally, the battle goes on once the player's own are down, the ally fighting alone | `false` |
| `foe_flees` | the wild foe runs away as soon as it may (see [Start a wild battle](Start-a-wild-battle)) | `false` |
| `safari` | a Safari battle: the foe alone on the field, the player's side unread; choose `use_item(&"safari_ball")`, `bait()`, `mud()` or `run()`, then `play_turn()` (see [Start a wild battle](Start-a-wild-battle#a-safari-battle)) | `false` |
| `bait_picture`, `mud_picture` | the pictures thrown in it | the `safari` config's in `play()` |
| `offers_switch` | in a trainer's battle, the player is asked to switch before its next Pokémon comes (`start_trainer` puts the `battle_style` option's) | `true` |
| `experience`, `scaled_experience`, `hard_experience`, `exp_share` | the experience rules | `true`, `false`, `false`, `false` |
| `evolves` | `func(pokemon) -> bool`: it would evolve now (the experience bonus) | none |
| `ev_limits` | each stat's most EVs, and the total's | `[252, 510]` |
| `player` | the player's name in messages | empty |
| `no_catch`, `fishing`, `surfing`, `in_cave`, `night` | what the balls read | `false` |
| `weather` | the weather at the start: `rain`, `sunny`, `sandstorm`, `hail`, `snow`, `fog`, or [one of your own](Write-an-ability-or-item-effect#a-weather-of-your-own) | none |
| `place` | where the battle is fought, for Secret Power: `grass`, `cave`, `water`, `building`…; a terrain on goes first (`current_place()`) | the tile's `battle_place` under the player, else regular ground |
| `outside` | whether the battle is fought outside: Burmy's cloak as it ends | the current map's `outside` in `play()`; else `false` |
| `foe_without_ball` | the foe's first Pokémon sent out glides in without a ball; the screen clears it once it came | the `battle` config's `no_ball_flag` in `play()`; else `false` |
| `double` | two against two: the first two able of each side come out (`start_wild` sets it for an encounter with another) | `false` |
| `triple` | three against three: the first three able of each side come out; `double` then unread | `false` |
| `rotation` | a rotation battle: one of each side at the front, its next two at its back (above); `double` and `triple` then false | `false` |
| `caught_count`, `caught` | species caught; `func(species) -> bool` | `0`, none |
| `battle_script` | the battle's own script (`WgBattleScript`, below) | none |

`WgBattleSetup.wild(party, foes)` fills `sides`. `Wildgrass.battles.experience_rules(setup)` and `catch_rules_of(setup, found)` fill the rest from the configs, the bag and the Pokédex, as `start_wild` does.

## `WgBattleChoice`

| Made by | Does |
|---|---|
| `WgBattleChoice.use(index, side, position)` | its move `index` (-1: Struggle) on the foe (`side` 1, `position` 0) |
| `WgBattleChoice.switch_to(index)` | sends out the party's Pokémon `index` |
| `WgBattleChoice.run()` | tries to run away, at once |
| `WgBattleChoice.shift()` | in a triple, an end's Pokémon to the middle, the middle's to that end |
| `WgBattleChoice.use_item(id, index, move_index)` | an item from the bag on the party's Pokémon `index` (-1: none, a ball), a move's PP `move_index` |
| `WgBattleChoice.bait()`, `mud()` | in a Safari battle, throws it at the wild Pokémon, at once |
| `WgBattleChoice.force(move, side, position)` | a move an effect forces, no PP spent |

Its fields: `kind` (`move`, `switch`, `run`, `item`, `shift`, `bait`, `mud`), `move`, `target_side`, `target_position`, `party_index`, `item`, `forced`, `mega` (with a move: Mega Evolve first; left out if it may not, or with a rotation), `rotate` (in a rotation battle, `left` or `right`: the one at the back that way comes in first and uses the move; refused if it may not). A refused choice (a move without PP, a switch while held) is said in the events and `has_chosen()` stays false: choose again.

## `WgBattle`

| Call or field | Does |
|---|---|
| `seed_all(value)` | seeds the four draws: `damage_random`, `critical_random`, `accuracy_random`, `random` |
| `start()` | the foe appears, the player's first able Pokémon comes out (two of each in a double) |
| `needs()` | `{kind: choice, battler}` (the one choosing), `{kind: replace, position}` (the place to fill), `{kind: revive, battler}` (whom its Revival Blessing brings back), `{kind: offer, battler}` (the trainer's next Pokémon, kept in `offered`) or `{kind: none}` |
| `choose(choice)` | the choice of the Pokémon choosing; running and balls act at once |
| `take_back()` | undoes the last choice this turn, an item back in the bag; false if none |
| `has_chosen()` | every choice is made, or forced |
| `places()` | the places of each side: 1, 2 in a double, 3 in a triple |
| `allies_of(battler)`, `choosable_targets(user, move)` | its partner on the field; who a move may aim at (empty: it asks none) |
| `play_turn()` | the foe chooses, every action in order, the end of the turn |
| `replace(party_index)` | sends out a Pokémon in place of a fainted one, or one leaving (U-turn); for an offer, the player's switch (-1: none), then the trainer's Pokémon; for `revive`, the fainted one revived |
| `is_over()`, `result` | `won`, `lost`, `fled`, `caught`, `blown_away`, `foe_fled`; empty while it goes on |
| `active(side, position)`, `fighting()`, `foes_of(battler)` | who is on the field |
| `usable_moves(battler)` | the moves it may choose |
| `can_shift(battler)` | it may shift to a triple's middle this turn: at an end, nothing holding it in |
| `can_rotate(battler, way)`, `ring(side)` | in a rotation battle, the front may bring the one at its back on the `way` side in; a side's three, `[front, left, right]` |
| `can_mega_evolve(battler)`, `mega_used` | it may Mega Evolve this turn; the trainers who did (`player`, `ally`, `foe0`…) |
| `turn`, `prize`, `flee_tries`, `sides`, `leveled`, `caught`, `caught_ball` | its state: the turn, money won, run tries, battlers, Pokémon that levelled, the foe caught and its ball |
| `weather`, `terrain`, `side_effects`, `field_effects` | effects on the field |
| `place_effects_at(side, position)` | the effects of a place: whoever stands there feels them, through a switch (Future Sight's attack) |
| `blows` | the blows of the move being played: `{target, critical, effectiveness}` each (what a battle's script reads after an attack) |
| `scripted(moment, values)` | calls the battle's script's `moment`, given the battle then `values`; nothing once it is over |
| `say(key, values, about)`, `hurt(battler, amount)`, `cure(battler, told)`, `struggle()`, `use_move(…)`, `each_effects(battlers)` | what procedures and effects use |
| `write_back_party()` | writes the battle's HP, status, PP and items back now |
| `setup`, `config`, `events`, `switch_requests` | its setup, the `battle` config, the events not yet taken, switches asked |
| `types`, `moves`, `procedures`, `log` | the services it reads: the type chart, the moves, `Wildgrass.battles` |
| `STATUS_EFFECTS`, `STAT_ORDER`, `STAT_KEY`, `STAT_CHANGES`, `BRACKETS`, … | its constants: the statuses' effects, stat words, the actions' order |

## `WgBattleEvent`

| Field | Meaning |
|---|---|
| `kind` | what happened (below) |
| `battler` | the `WgBattler` concerned, or null |
| `key`, `values` | a message's text key and its values |
| `from`, `to` | HP before and after; a stat's stages; experience; levels |
| `what` | a hit's strength (`effective`, `very_effective`, `not_very_effective`), a stat, a status, a ball, a move, an ability, an item |

| `kind` | When |
|---|---|
| `message` | words to show (`what` `held`: they wait for Confirm) |
| `send_out`, `recall` | a Pokémon comes out (`values` its `position` and its `hp` as it comes), is called back |
| `hp`, `faint` | HP changes, a Pokémon faints |
| `stat`, `status` | a stage changes; a status is given, or cured (`what` empty) |
| `experience`, `level`, `learn` | experience gained; a level (`values`: stats `before` and `after`, its `hp` then); a move to learn with four known |
| `throw`, `caught` | a ball (`values`: `shakes`, `caught`, `critical`, `blocked`); the foe caught |
| `trainer` | the trainer's picture (`what`: `in` as the battle starts, `out` before its first Pokémon, `back` at the end; `speak` and `spoken`, a battle's script's trainer coming in to speak and going); no `battler` |
| `ambience`, `music`, `wait` | a battle's script's: an ambience (`what`, `values` its `volume` and `pitch`; `what` empty: it fades out over `values`' `seconds`); the battle's music goes on at `values`' `pitch`; the screen waits `values`' `seconds` |
| `sound` | a sound effect the screen plays, `what` its audio role (`escape` as the player gets away) |
| `ability`, `item` | an ability's or a held item's banner |
| `form` | a Pokémon changes form (Schooling) |

`WgBattleEvent.message(key, values, battler)` and `WgBattleEvent.of(kind, battler)` make one, for an effect that writes its own.

## A battle's own script

A trainer who talks while it fights, the crowd cheering the player: extend `WgBattleScript` and give it to the battle, `start_trainer(id, {"battle_script": MyScript.new()})`, `start_wild({…, "battle_script": MyScript.new()})` or `setup.battle_script`. The battle calls its moments; each is empty unless you write it:

| Moment | When |
|---|---|
| `prepare(battle)` | as the battle starts, before anything is said: add its effects there |
| `before_sending(battle)` | once the trainer has challenged the player, its picture still there, before the first Pokémon come out |
| `on_begin(battle)` | once every first Pokémon is out, before the first choice |
| `after_attack(battle, user, move)` | after each Pokémon's move, used or failed, `user` fainted or not, before the battle may end; its blows in `battle.blows` |
| `before_others_choose(battle)` | each turn, once the player chose, before the foes' and allies' minds choose; `battle.turn` the turn's number, 1 the first |
| `choice_of(battle, battler)` | each turn, for each foe and ally on the field: a `WgBattleChoice` it makes instead of what its mind would choose (`WgBattleChoice.switch_to(other.party_index)`, `use(…)`), or null for its mind's; `bench(battle, battler)` lists those that could come in its place, `can_be_replaced(battle, battler)` is false while Wrap or Mean Look holds it in |
| `after_actions(battle)` | once every action of the turn is played, before its end's effects |
| `on_turn_end(battle)` | at each turn's end, after its effects, before the foe's fainted Pokémon are replaced |

None is called once the battle is over. What a moment shows, it adds as events, which the screen plays in their turn:

| Call | Shows |
|---|---|
| `speak(battle, keys, values)` | the foe's first trainer slides in from the right, the bars going; each line waits for Confirm; it slides back out |
| `say_held(battle, keys, values)` | lines waiting for Confirm, nothing moving |

A line naming its speaker, `[speaker=Name]` (and `[speaker_color=#ff8000]`), as a dialogue's, shows the name, translated, in a window over the box while it is said.
| `play_ambience(battle, name, volume, pitch)`, `fade_ambience(battle, seconds)` | an ambience of the `ambience` folder, and its fading |
| `music_pitch(battle, pitch)` | the battle's music goes on at `pitch`, from where it is |
| `wait(battle, seconds)` | the screen waits |

```gdscript
extends WgBattleScript

const Cheering := preload("res://battle/cheering.gd")

var _spoken := false


func prepare(battle: WgBattle) -> void:
	# The crowd doubles the player's stats (an effect on the player's side;
	# `battle.place_effects_at(0, 0)` for its first place only).
	battle.side_effects[0].append(Cheering.new())


func on_begin(battle: WgBattle) -> void:
	speak(battle, ["arena.master.first"])


func after_attack(battle: WgBattle, user: WgBattler, _move: WgMove) -> void:
	if _spoken or user.side != 0 or not user.is_alive():
		return
	for blow: Dictionary in battle.blows:
		if blow["effectiveness"] >= 2.0:
			_spoken = true
			speak(battle, ["arena.master.well_aimed"])
			return
```

A script's state lives in its own fields: give each battle a new one. It changes the battle as an effect does; its draws, if any, are its own, the battle's four left alone.

## `WgBattler`

A Pokémon in a battle: `pokemon` (its `WgPokemon`), `side` (0: the player's), `party_index`, `position` (-1: not on the field), `wild`, `level`, `hp`, `max_hp`, `status`, `status_count` (sleep's), `held_item`, `kept_item` (what its Pokémon holds after the battle), `used_up_item` (the item it lost last, till it holds one: Recycle), `ate_berry` (Belch), `ability`, `ability_effect`, `item_effect`, `types`, `added_type`, `moves` (copies of its `WgMoveSlot`s), `stages` (-6 to 6, `WgBattler.STAGED`, `MOST_STAGE`), `status_effect`, `effects`, `history` (the moves it used), `met` (the foes it met), `came_out` and `last_battle_turn` (turns), `attack_order`, `acted`, `foe_share_seen`, `experience_given`, `critical_taken` (the last blow was critical), `form`.

Its calls: `WgBattler.of(pokemon, side, index)` (made by the battle), `name()`, `is_alive()`, `on_field()`, `has_type(type)`, `add_type(type)`, `basis(stat)` (a stat without stages), `weight()`, `form_data()`, `change_form(form)`, `picture(kind)`, `effect(name)`, `add_effect(effect)`, `all_effects()`, `reset_stages()`, `remember(move, turn, success)`, `last_used(success)`, `refresh()`, `refresh_moves()`, `key(base)` (a message key for its side), `write_back()`.

## Show a battler in your own interface

A `WgBattleBar` (scene `addons/wildgrass/battle/battle_bar.tscn`) shows a battler's name, gender, level, status, HP gauge and experience. Instance it in your scene, then:

```gdscript
@onready var bar: WgBattleBar = $BattleBar


func show_lead(battle: WgBattle) -> void:
	bar.texts = Wildgrass.texts
	bar.show_battler(battle.active(0))
```

`show_battler(battler, hp)` shows it at `hp` HP instead (a turn played after the logic: the HP its `send_out` event gives). `show_hp(value)` and `show_experience(value)` move the gauges; `refresh()` writes it all again. `WgBattleBar.gauge_width(hp, max_hp)` and `gauge_state(share)` (0 red, 1 yellow, 2 green) give the gauge's look.

## See also

- [Start a wild battle](Start-a-wild-battle): a battle on the screen.
- [Write a move effect](Write-a-move-effect) and [Write an ability or item effect](Write-an-ability-or-item-effect): what plays inside.
- [Tune battles](Tune-battles): the numbers.
