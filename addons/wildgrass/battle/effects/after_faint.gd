## What a Pokémon's effect does once a move's blow knocked it out (design
## 41, batch 16): its own effects gone with it, a mark on the move's user
## does it after the blow (`on_post_damage_death()`: `act()`, which each
## kind overrides: Destiny Bond, Beak Blast), then goes; gone after the
## action anyway.
extends WgBattleEffect

var _fainted: WeakRef


func _init(fainted: WgBattler) -> void:
	name = &"after_faint"
	_fainted = weakref(fainted)


## The Pokémon whose move's blow just knocked `fainted` out, this turn;
## null if none: not a move's, or gone (its own blow: it fainted too).
static func dealer_of(battle: WgBattle, fainted: WgBattler) -> WgBattler:
	if fainted.damage_taken.is_empty():
		return null
	var taken: Dictionary = fainted.damage_taken.back()
	var dealer := WgBattler.dealer(taken)
	if (
		int(taken["turn"]) != battle.turn
		or not taken["ko"]
		or taken["move"] == null
		or dealer == null
		or not dealer.is_alive()
	):
		return null
	return dealer


func on_post_damage_death(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target == _fainted.get_ref():
		kill()
		act(battle, target, launcher, move)


func on_post_action_event(_battle: WgBattle) -> void:
	kill()


## What is done once `fainted` fainted to `move` of `launcher`.
func act(_battle: WgBattle, _fainted: WgBattler, _launcher: WgBattler, _move: WgMove) -> void:
	pass
