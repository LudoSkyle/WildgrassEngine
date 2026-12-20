## Heals that land later on a place (design 41, batch 27), as the
## reference's. Wish: at the end of the next turn, whoever stands in its
## user's place gets back half its user's max HP (`effects/wish.gd`); "But
## it failed!" while one waits there. Healing Wish and Lunar Dance: their
## user faints, the next to come in its place is healed
## (`effects/healing_wish.gd`); "But it failed!" with no one to come.
extends WgMoveProcedure

const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const _Wish := preload("res://addons/wildgrass/battle/effects/wish.gd")
const _HealingWish := preload("res://addons/wildgrass/battle/effects/healing_wish.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	var failed := (
		_wished(battle, user)
		if move.effect == &"wish"
		else _BattleTrainer.bench(battle, user).is_empty()
	)
	if failed:
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, _user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		var place := battle.place_effects_at(target.side, target.position)
		if move.effect == &"wish":
			place.append(_Wish.new(target))
			continue
		place.append(_HealingWish.new(move.effect, target))
		battle.hurt(target, target.hp)
	return true


## True if a wish already waits in `battler`'s place.
static func _wished(battle: WgBattle, battler: WgBattler) -> bool:
	for effect: WgBattleEffect in battle.place_effects_at(battler.side, battler.position):
		if effect is _Wish:
			return true
	return false
