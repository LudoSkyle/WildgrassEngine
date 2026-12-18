## Its holder held by `user` (feature 33, step 5c: Mean Look, Block,
## Anchor Shot…): it can neither run away nor switch out, "{pokemon} can't
## escape!", while its user stays on the field.
extends WgBattleEffect

var user: WgBattler:
	get:
		return _user.get_ref() as WgBattler if _user != null else null

var _user: WeakRef


func _init(by: WgBattler) -> void:
	name = &"cant_escape"
	_user = weakref(by)


## Passed by Baton Pass, as the reference's: held by the same user.
func on_baton_pass(_battle: WgBattle, _to: WgBattler) -> WgBattleEffect:
	return (get_script() as GDScript).new(user) as WgBattleEffect


func is_dead() -> bool:
	return super() or user == null or not user.on_field() or not user.is_alive()


func escape_refusal(battle: WgBattle, battler: WgBattler, _running: bool) -> bool:
	if battler != holder:
		return false
	battle.say("wg.battle.cant_escape", {"pokemon": battler.name()}, battler)
	return true
