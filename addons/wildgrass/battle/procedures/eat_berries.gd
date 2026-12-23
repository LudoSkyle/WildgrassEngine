## Berries eaten by force (spec MOV-433, MOV-434), whatever keeps their
## holder from eating (Unnerve, Magic Room) and whatever they would do
## (`eat()` of `battle_items.gd`, the holder's Cheek Pouch told once), then
## used up:
## - `stuff_cheeks`: its user's, then its stages (the move's own, else
##   `STAGES`); refused, "You can't use this move!" (60:508), then "But it
##   failed!" with no berry held;
## - `teatime`: "It's teatime! Everyone dug in to their Berries!" (60:404),
##   then each target's, behind a doll or not; "But nothing happened!"
##   when none holds one.
## Why: Better than the reference: Teatime's berries are used up, as the
## main games; the reference's stay held.
extends WgMoveProcedure

const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")

## Stuff Cheeks's stages when its move says none.
const STAGES: Dictionary[StringName, int] = {&"defense": 2}


func refusal(battle: WgBattle, user: WgBattler, move: WgMove) -> Array[WgBattleEvent]:
	if move.effect != &"stuff_cheeks" or berry_of(battle, user) != null:
		return []
	return [WgBattleEvent.message("wg.battle.cannot_use_it")]


func usable(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	if move.effect == &"stuff_cheeks" and berry_of(battle, user) == null:
		return false
	return super(battle, user, move)


## Stuff Cheeks: the berry first, then the stages.
func deal_stats(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if move.effect != &"stuff_cheeks":
		return super(battle, user, move, targets)
	eat(battle, user, user, move)
	if not move.stat_changes.is_empty():
		return super(battle, user, move, targets)
	for stat in STAGES:
		_BattleStatuses.change_stage(battle, user, stat, STAGES[stat], user, move)
	return true


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	if move.effect == &"stuff_cheeks":
		return true
	var eating := targets.filter(
		func(target: WgBattler) -> bool: return berry_of(battle, target) != null
	)
	if eating.is_empty():
		battle.say("wg.battle.nothing")
		return true
	battle.say("wg.battle.teatime")
	for target: WgBattler in eating:
		eat(battle, target, user, move)
	return true


## `battler` eats the berry it holds, by `launcher`'s `move`; used up here
## unless its own effect did so as it was eaten (Sitrus Berry), whatever
## Symbiosis then gave in its place.
static func eat(battle: WgBattle, battler: WgBattler, launcher: WgBattler, move: WgMove) -> void:
	var berry := berry_of(battle, battler)
	_Items.eat(battle, battler, berry)
	if battler.held_item == berry.id:
		_Items.use_up(battle, battler, launcher, move)


## The berry `battler`, still standing, holds, its use kept off or not;
## null if none.
static func berry_of(battle: WgBattle, battler: WgBattler) -> WgItem:
	var item := _BattleBag.item_of(battle, battler.held_item)
	return item if item != null and battler.is_alive() and item.data.has("berry") else null
