## `incinerate` (design 41, batch 11): Incinerate, as the reference's:
## `basic`; on each target its blow reaches, before the HP fall, one
## whose item it can take (`can_lose()` of `battle_items.gd`) loses a gem
## of `GEMS`, silently, or a berry, "{pokemon}'s {item} was burned up!"
## (19:1114): used up for good (`use_up()`), so a Sitrus Berry the blow
## would set off is gone first.
##
## Why: Better than the reference: the berry is destroyed, as Poképédia and
## the Pokémon fandom wiki say (the reference leaves it held but dead till
## its holder leaves the field).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const GEMS: Array[StringName] = [
	&"fire_gem",
	&"water_gem",
	&"electric_gem",
	&"grass_gem",
	&"ice_gem",
	&"fighting_gem",
	&"poison_gem",
	&"ground_gem",
	&"flying_gem",
	&"psychic_gem",
	&"bug_gem",
	&"rock_gem",
	&"ghost_gem",
	&"dragon_gem",
	&"dark_gem",
	&"steel_gem",
	&"normal_gem",
	&"fairy_gem",
]


func hit(battle: WgBattle, user: WgBattler, move: WgMove, target: WgBattler, told := true) -> int:
	var critical := is_critical(battle, user, target, move)
	var damage := damage_of(battle, user, target, move, critical)
	if _Items.can_lose(battle, target, user):
		_burn(battle, user, move, target)
	return _BattleFormulas.hurt_by_move(
		battle,
		user,
		move,
		target,
		damage,
		critical,
		effectiveness_of(battle, user, target, move),
		told
	)


func _burn(battle: WgBattle, user: WgBattler, move: WgMove, target: WgBattler) -> void:
	if target.held_item in GEMS:
		_Items.use_up(battle, target, user, move)
		return
	var berry := _BattleBag.item_of(battle, target.held_item)
	if berry == null or not berry.data.has("berry"):
		return
	battle.say("wg.battle.burned_up", {"pokemon": target.name(), "item": berry.name}, target)
	_Items.use_up(battle, target, user, move)
