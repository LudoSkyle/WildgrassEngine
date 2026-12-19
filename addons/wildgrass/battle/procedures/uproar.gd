## `uproar` (design 41, batch 14), as the reference's: used three turns in
## a row, chosen by no one and without PP (`effects/uproar.gd`), on a foe
## drawn each turn. At its first: "{pokemon} caused an uproar!" (19:703),
## each Pokémon asleep wakes, "The uproar woke {pokemon}!" (19:706), and
## no Pokémon falls asleep for three turns (`effects/uproar_quiet.gd`). A
## use that fails ends it, "{pokemon} calmed down." (19:718), its first
## too.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Uproar := preload("res://addons/wildgrass/battle/effects/uproar.gd")
const _UproarQuiet := preload("res://addons/wildgrass/battle/effects/uproar_quiet.gd")
## The turns of an uproar, its first included.
const TURNS := 3


func _init() -> void:
	sure_effect = true


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	if (user.effect(&"forced_move") as _Uproar) != null:
		return true
	user.add_effect(_Uproar.new(move, targets[0], TURNS))
	battle.say("wg.battle.uproar.caused", {"pokemon": user.name()}, user)
	for battler in battle.fighting():
		if battler.status == &"sleep":
			battle.cure(battler)
			battle.say("wg.battle.uproar.woke", {"pokemon": battler.name()}, battler)
	battle.field_effects.append(_UproarQuiet.new(user))
	return true


func on_failure(
	battle: WgBattle,
	user: WgBattler,
	_move: WgMove,
	_targets: Array[WgBattler],
	_reason: StringName
) -> void:
	var uproar := user.effect(&"forced_move") as _Uproar
	if uproar != null:
		uproar.kill()
	battle.say("wg.battle.uproar.calmed", {"pokemon": user.name()}, user)


## True if a Pokémon on the field is making an uproar (Rest fails).
static func roaring(battle: WgBattle) -> bool:
	return battle.fighting().any(
		func(battler: WgBattler) -> bool: return (battler.effect(&"forced_move") as _Uproar) != null
	)
