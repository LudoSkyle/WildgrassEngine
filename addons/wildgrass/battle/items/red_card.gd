## Red Card (design 39, batch 5), as the reference's: a move's blow on the
## standing holder: the item's banner, the card used up (`use_up()` of
## `battle_items.gd`), and its user dragged out, one of its trainer's
## drawn to come ("{pokemon} was dragged out!", a `dragged` request of
## `switch_requests`), even once knocked out (recoil, Rough Skin). No
## words of its own. Nothing, the card kept, when the user has no one to
## come (a wild Pokémon, a trainer's last), is in the middle of its
## rampage (Outrage), had its move's added effects taken off by its Sheer
## Force, or already leaves. A user with Guard Dog stays, the card used up
## all the same; one with Suction Cups (`HELD_FAST_BY` of `roar.gd`) too,
## as the main games (the reference drags it out).
extends WgItemEffect

const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const _Roar := preload("res://addons/wildgrass/battle/procedures/roar.gd")


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or not _replaceable(battle, launcher):
		return
	if (
		launcher.ability == &"sheer_force"
		and battle.procedures.procedure_for(move).has_added_effect(launcher, move)
	):
		return
	if battle.switch_requests.any(func(asked: Dictionary) -> bool: return asked["who"] == launcher):
		return
	show_banner(battle)
	_Items.use_up(battle, holder)
	if launcher.ability != &"guard_dog" and launcher.ability not in _Roar.HELD_FAST_BY:
		battle.switch_requests.append({"who": launcher, "dragged": true})


## True if one of `launcher`'s trainer's can come in its place and no
## rampage of its own holds it.
static func _replaceable(battle: WgBattle, launcher: WgBattler) -> bool:
	if launcher.effect(&"forced_move") != null:
		return false
	return not _BattleTrainer.bench(battle, launcher).is_empty()
