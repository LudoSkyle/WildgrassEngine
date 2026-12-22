## Confusion (feature 33): 2 to 5 turns (`confusion_min`, `confusion_max`)
## or the turns given (Berserk Gene), one less at each end of turn; at its
## last, it ends as its holder tries to act. Before, 1 in 3
## (`confusion_chance`) it hurts itself instead: a typeless physical blow
## of 40 power, the formula of any move (the reference leaves out its +2
## and its random factor). Not while asleep or frozen.
extends WgBattleEffect

const _BattleAnimate := preload("res://addons/wildgrass/battle/battle_animate.gd")
const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")

var _chance := 33
var _power := 40


func _init(battle: WgBattle, battler: WgBattler, turns := 0) -> void:
	name = &"confusion"
	holder = battler
	counter = turns
	if turns <= 0:
		counter = battle.random.randi_range(
			battle.config.confusion_min, battle.config.confusion_max
		)
	_chance = battle.config.confusion_chance
	_power = battle.config.confusion_power


func on_status_prevention(
	battle: WgBattle, target: WgBattler, status: StringName, _launcher: WgBattler, _move: WgMove
) -> StringName:
	if target != holder or status != &"confusion":
		return &""
	battle.say("wg.battle.already.confusion", {"pokemon": target.name()}, target)
	return PREVENT


func on_move_prevention_user(
	battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], _move: WgMove
) -> StringName:
	if user != holder or user.status in [&"sleep", &"freeze"]:
		return &""
	if counter == 1:
		battle.say("wg.battle.snapped_out", {"pokemon": user.name()}, user)
		kill()
		return &""
	_BattleAnimate.play(battle, user, &"statuses", &"confusion")
	battle.say("wg.battle.is_confused", {"pokemon": user.name()}, user)
	if not _BattleFormulas.chance(battle, _chance):
		return &""
	battle.say("wg.battle.hurt_itself")
	battle.hurt(user, blow(battle, user))
	return PREVENT


## The blow's damage: `(level × 2 / 5 + 2) × power × attack / 50 / defense
## + 2`, × 85–100 %, its attack and defense as they count now; no type, no
## critical hit, no burn (the reference's).
func blow(battle: WgBattle, user: WgBattler) -> int:
	@warning_ignore("integer_division")
	var dealt := (user.level * 2 / 5 + 2) * _power
	@warning_ignore("integer_division")
	dealt = dealt * _BattleFormulas.stat_of(battle, user, &"attack") / 50
	dealt = floori(float(dealt) / maxi(_BattleFormulas.stat_of(battle, user, &"defense"), 1)) + 2
	dealt *= battle.damage_random.randi_range(battle.config.random_min, battle.config.random_max)
	@warning_ignore("integer_division")
	return maxi(dealt / 100, 1)
