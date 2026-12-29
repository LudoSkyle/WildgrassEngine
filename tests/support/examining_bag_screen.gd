## A game's bag screen that asks its own way: a choice of its own put after
## those it is given, and each confirm counted.
extends WgBagScreen

## The items examined, by the choice it adds itself.
var examined: Array[StringName] = []
var confirms := 0


func _act() -> void:
	confirms += 1
	await super._act()


func _choose(text: String, choices: Array, values := {}, cancel := -1) -> int:
	if text != selected_text:
		return await super._choose(text, choices, values, cancel)
	var last := choices.size() - 1
	var picked := await super._choose(
		text, choices.slice(0, last) + ["Examine", choices[last]], values, cancel
	)
	if picked == last:
		examined.append(selected())
		return last
	return mini(picked, last)
