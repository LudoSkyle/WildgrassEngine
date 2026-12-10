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
## Its battle's music; empty: the trainer's, else the `audio` config's.
@export var music: StringName
## A second trainer's id, fighting beside the first, two at a time (step
## 8); empty: none.
@export var with_trainer: StringName
## A trainer's id fighting beside the player, two at a time (step 8);
## empty: none.
@export var ally_trainer: StringName
## The local switch turned off once a battle was played; empty: none.
@export var disable := "A"
## The local switch turned on when the battle is won; empty: none.
@export var enable := "B"


func run(running: _Run) -> bool:
	# The flags named before the battle: a defeat may take the player off
	# the event's map.
	_fight(
		running,
		{
			"trainer": trainer,
			"can_lose": can_lose,
			"music": music,
			"with": with_trainer,
			"ally": ally_trainer
		},
		running.local_switch(disable) if not disable.is_empty() else &"",
		running.local_switch(enable) if not enable.is_empty() else &""
	)
	return true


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
