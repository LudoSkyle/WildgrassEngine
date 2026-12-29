This page covers rules of your own in battle: another damage formula, reversed types, a turn limit, no items, Pokémon that do not obey, for one battle or for all of them.

> **Example:** in the Upside-down Tower, Fire moves are weak against Grass and strong against Water. A battle there lasts ten turns at most, and the bag stays shut. Outside, battles are as ever.

## Principle

- **Numbers** (critical hits, a burn's damage, the money lost) are fields of the `battle` config: see [Tune battles](Tune-battles). A generation's numbers at once: [Choose a generation's rules](Choose-a-generation).
- **A rule** is an effect (`WgBattleEffect`) put on the whole field, `battle.field_effects`. The battle asks it at every moment, as it asks an ability: its methods are those of [Write an ability or item effect](Write-an-ability-or-item-effect).
- **For one battle**, its script (`WgBattleScript`) adds the rule in `prepare()`.
- **For every battle**, a `battles` service of your own adds it in `create()`.

## Where things go

| What | Where | Format |
|---|---|---|
| A rule | anywhere, `res://battle/rules/` here | a script extending `WgBattleEffect` |
| A battle's script | anywhere, `res://battle/scripts/` here | a script extending `WgBattleScript` |
| Your `battles` service | the project setting *wildgrass/services/battles* | a script extending `WgBattlesService` |

## Steps

1. **Write the rule.** Reversed types, in `res://battle/rules/reversed.gd`:

   ```gdscript
   extends WgBattleEffect


   func type_factor(type: StringName, defending: StringName) -> float:
   	var usual := Wildgrass.types.factor(type, [defending])
   	if usual < 1.0:
   		return 2.0
   	return 0.5 if usual > 1.0 else 1.0
   ```

2. **Give it to one battle.** A script, in `res://battle/scripts/tower.gd`:

   ```gdscript
   extends WgBattleScript

   const Reversed := preload("res://battle/rules/reversed.gd")


   func prepare(battle: WgBattle) -> void:
   	battle.field_effects.append(Reversed.new())
   ```

   Then the battle, a new script each time:

   ```gdscript
   const Tower := preload("res://battle/scripts/tower.gd")

   await Wildgrass.battles.start_trainer(&"tower_boss", {"battle_script": Tower.new()})
   await Wildgrass.battles.start_wild(
   	{"species": &"snorlax", "level": 30, "battle_script": Tower.new()}
   )
   ```

   A trainer's file may name its script (`battle_script` of `WgTrainer`). For the wild Pokémon of a map, add it to the Pokémon found with the `wild_encounter` hook (see [Add wild Pokémon](Add-wild-Pokemon)):

   ```gdscript
   func _in_the_tower(pokemon: Dictionary) -> Dictionary:
   	if Wildgrass.maps.current_id == &"tower":
   		pokemon["battle_script"] = Tower.new()
   	return pokemon
   ```

3. **Or give it to every battle**, a trainer's or a wild one. Extend the service, in `res://battle/my_battles.gd`, and set *wildgrass/services/battles* to it (see [Configure the engine](Configure-the-engine)):

   ```gdscript
   extends WgBattlesService

   const Reversed := preload("res://battle/rules/reversed.gd")


   func create(setup: WgBattleSetup) -> WgBattle:
   	var battle := super(setup)
   	battle.field_effects.append(Reversed.new())
   	return battle
   ```

## The damage formula

`damage_from_move()` gets what a blow is about to deal and returns what it deals. A flat formula:

```gdscript
extends WgBattleEffect


func damage_from_move(
	_battle: WgBattle,
	_target: WgBattler,
	_amount: int,
	user: WgBattler,
	move: WgMove,
	_said: Array[WgBattleEvent]
) -> int:
	return user.level + floori(move.power / 2.0) + 7
```

- It is asked of every blow, those of a fixed damage (Seismic Toss) too: return `amount` for the moves to leave alone.
- The engine's formula is still played: the critical hits, "It's super effective!" and the immunities stay. To change a part only, use the factors instead (`base_power_multiplier()`, `mod1_multiplier()`…).
- A trainer's AI weighs its moves without it: give it a weighing if your formula changes what is worth playing (see [Write a move effect](Write-a-move-effect)).

## A turn limit

In a script, `battle.result` ends the battle. Write the party's HP back, as nothing else will:

```gdscript
extends WgBattleScript


func on_turn_end(battle: WgBattle) -> void:
	if battle.turn >= 10:
		battle.result = &"won"
		battle.write_back_party()
```

## No items

In your `battles` service, `item_use_of()` says what an item of a kind does in battle; `{}` is "nothing", and the bag refuses it. Here a story flag shuts the bag:

```gdscript
func item_use_of(kind: StringName) -> Dictionary:
	if Wildgrass.story.has(&"no_items"):
		return {}
	return super(kind)
```

It stops the trainers' items too, and some held berries (those that cure a status, Leppa Berry). The balls and the items that flee do not ask it: they still work.

## Obedience

`on_move_prevention_user()` stops a move. A Pokémon from another trainer, over the level your badges allow, does nothing:

```gdscript
extends WgBattleEffect


func on_move_prevention_user(
	battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], _move: WgMove
) -> StringName:
	var most := 10 + 10 * Wildgrass.trainer.badge_count()
	if user.side != 0 or user.pokemon.trainer_id == Wildgrass.trainer.id or user.level <= most:
		return &""
	battle.say("game.disobeys", {"pokemon": user.name()}, user)
	return PREVENT
```

`game.disobeys` is a key of your translations: "{pokemon} won't obey!".

## See also

- [Tune battles](Tune-battles): the numbers, the experience.
- [Write an ability or item effect](Write-an-ability-or-item-effect): every method of an effect, and when it is asked.
- [Drive a battle in code](Drive-a-battle-in-code): every moment of a battle's script.
- [Start a wild battle](Start-a-wild-battle), [Add a trainer](Add-a-trainer): starting them.
