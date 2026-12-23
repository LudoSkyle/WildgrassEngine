## Berserk Gene, as the reference's: as its holder comes in, the item's
## banner, Attack +2, the gene used up, then a confusion of 256 turns
## unless it is confused already: its own animation (`effects`'s
## `berserk_gene`), the usual words. Nothing prevents that confusion (Own
## Tempo, Safeguard, Misty Terrain).
extends WgItemEffect

const _BattleAnimate := preload("res://addons/wildgrass/battle/battle_animate.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _Confusion := preload("res://addons/wildgrass/battle/effects/confusion.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")

const TURNS := 256


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with != holder or not with.is_alive():
		return
	show_banner(battle)
	_BattleStatuses.change_stage(battle, with, &"attack", 2)
	_Items.use_up(battle, with)
	if with.effect(&"confusion") != null:
		return
	with.add_effect(_Confusion.new(battle, with, TURNS))
	_BattleAnimate.play(battle, with, &"effects", &"berserk_gene")
	battle.say("wg.battle.confused", {"pokemon": with.name()}, with)
