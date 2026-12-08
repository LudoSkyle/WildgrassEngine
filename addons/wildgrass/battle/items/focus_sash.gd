## Focus Sash (feature 33, step 6f), as the reference's: at full HP, a
## move's blow that would knock the holder out leaves it 1 HP; after the
## HP, the item's banner and "{pokemon} endured the hit!" (19:514-516).
## The sash is used up as it holds (`use_up()` of `battle_items.gd`), so
## that no Magician takes it; what that change tells (Unburden's banner)
## comes after those words. Not on what is not a move's blow (poison,
## weather, recoil); not when Sturdy or Endure already held the blow back.
extends WgItemEffect

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")


func damage_from_move(
	battle: WgBattle,
	target: WgBattler,
	amount: int,
	_user: WgBattler,
	move: WgMove,
	said: Array[WgBattleEvent]
) -> int:
	if target != holder or move == null or target.hp < target.max_hp or amount < target.hp:
		return amount
	var banner := WgBattleEvent.of(&"item", holder)
	banner.what = name
	said.append(banner)
	said.append(
		WgBattleEvent.message(target.key("wg.battle.endured"), {"pokemon": target.name()}, target)
	)
	var start := battle.events.size()
	_Items.use_up(battle, holder)
	said.append_array(battle.events.slice(start))
	battle.events.resize(start)
	return target.hp - 1
