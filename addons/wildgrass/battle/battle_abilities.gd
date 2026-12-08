## What the abilities share in battle (feature 33, step 6c): Mold Breaker's
## test, the weather an ability reads, Magic Guard's test (step 6e''b).
extends RefCounted

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _MoldBreaker := preload("res://addons/wildgrass/battle/abilities/mold_breaker.gd")

## The abilities that ignore those that can be ignored.
const BREAKERS: Array[StringName] = [&"mold_breaker", &"teravolt", &"turboblaze"]


## True if `launcher` ignores the ability asking (Thick Fat, Clear Body…):
## it has one of `BREAKERS`, whose banner shows once a move, the first time
## asked, as the reference's `can_be_lowered_or_canceled?`. False with no
## launcher.
static func breaks_the_mold(battle: WgBattle, launcher: WgBattler) -> bool:
	if launcher == null or launcher.ability not in BREAKERS:
		return false
	var breaker := (
		_BattleField.ability_of(battle, launcher) as _MoldBreaker if battle != null else null
	)
	if breaker != null and not breaker.shown:
		breaker.shown = true
		breaker.show_banner(battle)
	return true


## The weather `effect`'s battle feels (none under Air Lock); none without
## a battle.
static func weather_of(effect: WgBattleEffect) -> StringName:
	var battle := effect.current_battle
	return _BattleField.weather_felt(battle) if battle != null else &""


## True if `battler` loses HP to what is not a move's blow (poison, a
## burn, Wrap, recoil, a crash, Spiky Shield): not with Magic Guard, as
## the reference's tests in each (step 6e''b).
static func hurt_indirectly(battler: WgBattler) -> bool:
	return battler.ability != &"magic_guard"
