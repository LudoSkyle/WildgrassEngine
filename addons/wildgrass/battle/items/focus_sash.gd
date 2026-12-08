## Focus Sash (feature 33, step 6f), as the reference's: at full HP, a
## move's blow that would knock the holder out leaves it 1 HP; after the
## HP, the item's banner and "{pokemon} endured the hit!" (19:514-516),
## then the sash used up (`use_up()` of `battle_items.gd`). Not on what is
## not a move's blow (poison, weather, recoil); not when Sturdy or Endure
## already held the blow back.
extends WgItemEffect

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")

## True once it held a blow back: the blow's `on_post_damage` uses it up
## (the effect then gone with the item).
var holding := false


func damage_from_move(
	_battle: WgBattle,
	target: WgBattler,
	amount: int,
	_user: WgBattler,
	move: WgMove,
	said: Array[WgBattleEvent]
) -> int:
	if target != holder or move == null or target.hp < target.max_hp or amount < target.hp:
		return amount
	holding = true
	var banner := WgBattleEvent.of(&"item", holder)
	banner.what = name
	said.append(banner)
	said.append(
		WgBattleEvent.message(target.key("wg.battle.endured"), {"pokemon": target.name()}, target)
	)
	return target.hp - 1


func on_post_damage(
	battle: WgBattle, _target: WgBattler, _lost: int, _launcher: WgBattler, _move: WgMove
) -> void:
	if holding:
		_Items.use_up(battle, holder)
