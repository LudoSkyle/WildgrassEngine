## A battle against a trainer an event starts (feature 33, step 7): the
## list waits for it and stops after a defeat that sends the player back,
## as a wild battle's. Once a battle was played, its event's local switch
## `disable` is off and, won, `enable` is on: a trainer beaten for good
## shows its page `B`, one that won is back at its first page and fights
## again. Nothing changes if no battle was played (an unknown trainer, no
## Pokémon able to fight).
class_name WgEventTrainerBattle
extends WgEventCommand

## The trainer's id (`Wildgrass.battles.trainers`).
@export var trainer: StringName
## Losing does not send the player back: the list goes on.
@export var can_lose := false
## Beside an ally, the battle goes on once the player's own are down, the
## ally fighting alone (`WgBattleSetup.ally_can_win`).
@export var ally_can_win := false
## Its battle's music; empty: the trainer's, else the `audio` config's.
@export var music: StringName
## A second trainer's id, fighting beside the first, two at a time (step
## 8); empty: none.
@export var with_trainer: StringName
## A third trainer's id, fighting beside the two others, three at a time
## (a triple); empty: none.
@export var third_trainer: StringName
## A trainer's id fighting beside the player, two at a time (step 8);
## empty: none.
@export var ally_trainer: StringName
## A second trainer's id beside the player, three at a time (a triple);
## empty: none.
@export var second_ally_trainer: StringName
## The battle is fought in rotation (feature 46), whatever the trainer's
## own flag; unread beside another trainer.
@export var rotation := false
## The local switch turned off once a battle was played; empty: none.
@export var disable := "A"
## The local switch turned on when the battle is won; empty: none.
@export var enable := "B"
@export_group("By variables")
## The trainers are read from variables as the battle starts, each value
## `n` naming the trainer `id_format % n`: `trainer_variable`'s always,
## `with_variable`'s, `third_variable`'s, `ally_variable`'s and
## `second_ally_variable`'s unless 0 (none). A variable 0: not read.
@export var by_variables := false
@export var trainer_variable := 0
@export var with_variable := 0
@export var third_variable := 0
@export var ally_variable := 0
@export var second_ally_variable := 0
@export var id_format := "%d"


func run(running: _Run) -> bool:
	# The flags named before the battle: a defeat may take the player off
	# the event's map.
	_fight(
		running,
		rules(running),
		running.local_switch(disable) if not disable.is_empty() else &"",
		running.local_switch(enable) if not enable.is_empty() else &""
	)
	return true


## Its battle's rules for `_Run.meet()` (`trainer`, `with`, `third`,
## `ally`, `second_ally`, `can_lose`, `ally_can_win`, `music`, `rotation`),
## its trainers read now if by variables.
func rules(running: _Run) -> Dictionary:
	var ids := [trainer, with_trainer, third_trainer, ally_trainer, second_ally_trainer]
	if by_variables:
		ids = [
			_by_variable(running, trainer_variable, true),
			_by_variable(running, with_variable, false),
			_by_variable(running, third_variable, false),
			_by_variable(running, ally_variable, false),
			_by_variable(running, second_ally_variable, false)
		]
	return {
		"trainer": ids[0],
		"can_lose": can_lose,
		"ally_can_win": ally_can_win,
		"music": music,
		"with": ids[1],
		"third": ids[2],
		"ally": ids[3],
		"second_ally": ids[4],
		"rotation": rotation
	}


## Static: a defeat that sends the player back ends the list, which lets
## go of its commands, this one too.
static func _fight(running: _Run, rules: Dictionary, off: StringName, on: StringName) -> void:
	var result := await running.meet(rules)
	if result.is_empty():
		return
	# An empty flag is none: nothing to clear.
	running.story.clear_flag(off)
	if result == &"won" and not on.is_empty():
		running.story.set_flag(on)


## The trainer variable `number`'s value names; none for 0 if not `always`.
func _by_variable(running: _Run, number: int, always: bool) -> StringName:
	if number <= 0:
		return &""
	var value := int(running.story.value(StringName("variable_%d" % number)))
	if value == 0 and not always:
		return &""
	return StringName(id_format % value)
