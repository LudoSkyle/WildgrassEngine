## Poison Point (feature 33, step 6d'), Static and Flame Body (step 6e'),
## as the reference's: a contact move of another, the holder still
## standing, gives its user a status 3 times in 10 (Poison Point: poison;
## Static: paralysis; Flame Body: a burn), its banner then the status'
## words. Drawn only when the user, standing, could have it.
## Cute Charm (design 41, batch 36), as the reference's: drawn once the
## user stands, then, of the other gender and not in love, it falls in love
## with the holder past Oblivious and Aroma Veil, its banner then "{pokemon}
## fell in love!" (19:327); holding a Destiny Knot, the item's banner and
## the holder in love with it too, unless in love already.
extends WgAbilityEffect

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _Attract := preload("res://addons/wildgrass/battle/procedures/attract.gd")

## The status each gives.
const STATUSES: Dictionary[StringName, StringName] = {
	&"poison_point": &"poison",
	&"static": &"paralysis",
	&"flame_body": &"burn",
}


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder or move == null:
		return
	if name == &"cute_charm":
		_charm(battle, launcher, move)
		return
	var status: StringName = STATUSES.get(name, &"poison")
	if (
		not _BattleField.makes_contact(launcher, move)
		or not _BattleStatuses.can_have(battle, launcher, status)
	):
		return
	if battle.random.randi_range(0, 99) >= 30:
		return
	show_banner(battle)
	_BattleStatuses.give_status(battle, launcher, status, holder)


## Cute Charm on `launcher` of contact `move`.
func _charm(battle: WgBattle, launcher: WgBattler, move: WgMove) -> void:
	if not _BattleField.makes_contact(launcher, move) or not launcher.is_alive():
		return
	if battle.random.randi_range(0, 99) >= 30:
		return
	if not _Attract.may_love(launcher, holder) or launcher.effect(&"attract") != null:
		return
	show_banner(battle)
	_Attract.fall(battle, launcher, holder)
	if launcher.active_item(battle) == &"destiny_knot" and holder.effect(&"attract") == null:
		var banner := WgBattleEvent.of(&"item", launcher)
		banner.what = launcher.held_item
		battle.events.append(banner)
		_Attract.fall(battle, holder, launcher)
