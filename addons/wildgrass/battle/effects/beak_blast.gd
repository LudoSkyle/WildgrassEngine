## Beak Blast's heated beak (design 41, batch 16), as the reference's: till
## its holder moves this turn, another's contact move hitting it burns its
## user, the holder standing or knocked out.
extends "res://addons/wildgrass/battle/effects/prepared.gd"

const _AfterFaint := preload("res://addons/wildgrass/battle/effects/after_faint.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


func _init() -> void:
	super(&"beak_blast")


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target == holder:
		Burn.burn(battle, holder, launcher, move)


func on_battler_fainted(battle: WgBattle, fainted: WgBattler) -> void:
	if fainted != holder:
		return
	var dealer := _AfterFaint.dealer_of(battle, fainted)
	if dealer != null:
		dealer.add_effect(Burn.new(fainted))


## The burn of the foe that knocked a heated holder out, after the blow.
class Burn:
	extends "res://addons/wildgrass/battle/effects/after_faint.gd"

	func act(battle: WgBattle, fainted: WgBattler, launcher: WgBattler, move: WgMove) -> void:
		burn(battle, fainted, launcher, move)

	## `launcher` burnt if `move` touched `heated` before it moved this turn.
	static func burn(
		battle: WgBattle, heated: WgBattler, launcher: WgBattler, move: WgMove
	) -> void:
		if (
			launcher == null
			or launcher == heated
			or move == null
			or not _BattleField.makes_contact(launcher, move)
			or not _BattleStatuses.can_have(battle, launcher, &"burn")
			or heated.history.any(
				func(used: Dictionary) -> bool: return used["turn"] == battle.turn
			)
		):
			return
		_BattleStatuses.give_status(battle, launcher, &"burn", heated)
