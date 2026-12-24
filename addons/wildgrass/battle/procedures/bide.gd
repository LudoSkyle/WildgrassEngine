## `bide` (design 41, batch 14), as the reference's: used three turns in a
## row, chosen by no one and without PP (`effects/bide.gd`). Its first
## turn, "{pokemon} used Bide!" then "{pokemon} is storing energy!"
## (19:745), its second the latter alone; its third, "{pokemon} unleashed
## its energy!" (19:748), it deals twice the HP its user lost to moves
## since its first ("But it failed!" if none) to the last Pokémon that hit
## its user this turn, else to a foe drawn. Typeless, it ignores types,
## Protect and accuracy. Storing, it plays the table's `charge`; its
## animation, only as it is unleashed.
extends "res://addons/wildgrass/battle/procedures/fixed_damage.gd"

const _Bide := preload("res://addons/wildgrass/battle/effects/bide.gd")
## The turns of a Bide, its first included.
const TURNS := 3


func _init() -> void:
	sure_effect = true


func say_used(battle: WgBattle, user: WgBattler, move: WgMove) -> void:
	var bide := _bide(user)
	if bide == null:
		super(battle, user, move)
	var said := (
		"wg.battle.bide.unleashed"
		if bide != null and bide.unleashing()
		else "wg.battle.bide.storing"
	)
	battle.say(said, {"pokemon": user.name()}, user)


func usable(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	var bide := _bide(user)
	if bide != null and bide.unleashing() and bide.stored() == 0:
		return false
	return super(battle, user, move)


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	var aimed := _aimed(battle, user)
	if aimed == null:
		return super(battle, user, move, targets)
	var chosen: Array[WgBattler] = [aimed]
	return super(battle, user, move, chosen)


func on_reached(battle: WgBattle, user: WgBattler, move: WgMove, reached: Array[WgBattler]) -> void:
	if not _unleashes(user):
		animate(battle, user, move, reached, &"charge")


func animation_plays(
	_battle: WgBattle, user: WgBattler, _move: WgMove, _reached: Array[WgBattler]
) -> bool:
	return _unleashes(user)


func reach(_battle: WgBattle, _user: WgBattler, _target: WgBattler, _move: WgMove) -> StringName:
	return &""


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var bide := _bide(user)
	if bide != null and bide.unleashing():
		return super(battle, user, move, targets)
	return true


func deal_effect(
	_battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	if _bide(user) == null:
		user.add_effect(_Bide.new(move, user, targets[0], TURNS))
	return true


func fixed(_battle: WgBattle, user: WgBattler, _target: WgBattler, _move: WgMove) -> int:
	return 2 * _bide(user).stored()


## The last Pokémon on the field whose move hit `user` this turn, else a
## foe drawn; null if none stands.
func _aimed(battle: WgBattle, user: WgBattler) -> WgBattler:
	for index in range(user.damage_taken.size() - 1, -1, -1):
		var taken: Dictionary = user.damage_taken[index]
		if int(taken["turn"]) != battle.turn:
			break
		var dealer := WgBattler.dealer(taken)
		if taken["move"] != null and dealer in battle.fighting():
			return dealer
	var foes := battle.foes_of(user)
	if foes.is_empty():
		return null
	return foes[battle.random.randi_range(0, foes.size() - 1)]


static func _unleashes(user: WgBattler) -> bool:
	var bide := _bide(user)
	return bide != null and bide.unleashing()


static func _bide(user: WgBattler) -> _Bide:
	return user.effect(&"forced_move") as _Bide
