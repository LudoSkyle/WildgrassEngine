## A battle's own script (feature 33, step 11): a trainer who talks while
## it fights, the crowd cheering the player. A game extends it and gives
## it to the battle (`WgBattleSetup.battle_script`, `start_trainer`'s
## `battle_script` option); the battle calls its moments, each empty
## here. What it shows, it adds as events (`speak()`, `play_ambience()`…),
## which the screen plays in their turn; it changes the battle as an
## effect does (`battle.side_effects`). Never called once the battle is
## over. Its draws, if any, are its own: the battle's four are left alone.
class_name WgBattleScript
extends RefCounted

const _BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")
const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")


## As the battle starts, before anything is said: its effects added.
func prepare(_battle: WgBattle) -> void:
	pass


## Once the trainer has challenged the player (a wild battle: at once),
## before the first Pokémon come out: the trainer still stands there.
func before_sending(_battle: WgBattle) -> void:
	pass


## Once every first Pokémon is out, before the first choice.
func on_begin(_battle: WgBattle) -> void:
	pass


## After `user`'s `move`, used or failed, `user` fainted or not, before the
## battle may end: its blows in `battle.blows`.
func after_attack(_battle: WgBattle, _user: WgBattler, _move: WgMove) -> void:
	pass


## Each turn, once the player chose, before the foes' and the allies'
## minds choose: `battle.turn` the turn's number, 1 the first.
func before_others_choose(_battle: WgBattle) -> void:
	pass


## What `battler`, a foe's or an ally's, does this turn instead of what its
## mind would choose; null: its mind chooses. Asked each turn, after
## `before_others_choose`, for each on the field, unless a move it goes on
## with chooses for it.
func choice_of(_battle: WgBattle, _battler: WgBattler) -> WgBattleChoice:
	return null


## Once every action of the turn is played, before its end's effects.
func after_actions(_battle: WgBattle) -> void:
	pass


## At each turn's end, after its effects and counters, before the foe's
## fainted Pokémon are replaced.
func on_turn_end(_battle: WgBattle) -> void:
	pass


# --- What a script reads ---------------------------------------------------


## Those of `battler`'s trainer that could come in its place: alive, not
## out, not an egg, in party order.
static func bench(battle: WgBattle, battler: WgBattler) -> Array[WgBattler]:
	return _BattleTrainer.bench(battle, battler)


## False if an effect holds `battler` in (Wrap, Mean Look): it cannot go
## for another; a Ghost always can.
static func can_be_replaced(battle: WgBattle, battler: WgBattler) -> bool:
	return not _BattleAi.held_unsaid(battle, battler)


# --- What a script shows ---------------------------------------------------


## The foe's first trainer comes in, says the lines `keys` (each waiting
## for Confirm, `values` theirs), then goes.
static func speak(battle: WgBattle, keys: Array, values := {}) -> void:
	battle.events.append(_event(&"trainer", &"speak"))
	say_held(battle, keys, values)
	battle.events.append(_event(&"trainer", &"spoken"))


## Says the lines `keys`, each waiting for Confirm (`what` `held`).
static func say_held(battle: WgBattle, keys: Array, values := {}) -> void:
	for key: Variant in keys:
		var said := WgBattleEvent.message(str(key), values)
		said.what = &"held"
		battle.events.append(said)


## Plays the ambience `sound_name` (the `ambience` folder's).
static func play_ambience(
	battle: WgBattle, sound_name: StringName, volume := 1.0, pitch := 1.0
) -> void:
	battle.events.append(_event(&"ambience", sound_name, {"volume": volume, "pitch": pitch}))


## Fades the ambience out over `seconds`.
static func fade_ambience(battle: WgBattle, seconds: float) -> void:
	battle.events.append(_event(&"ambience", &"", {"seconds": seconds}))


## The battle's music goes on at `pitch` (1: its own), from where it is.
static func music_pitch(battle: WgBattle, pitch: float) -> void:
	battle.events.append(_event(&"music", &"", {"pitch": pitch}))


## The screen waits `seconds`.
static func wait(battle: WgBattle, seconds: float) -> void:
	battle.events.append(_event(&"wait", &"", {"seconds": seconds}))


static func _event(kind: StringName, what: StringName, values := {}) -> WgBattleEvent:
	var event := WgBattleEvent.of(kind, null)
	event.what = what
	event.values = values
	return event
