## Substitute's doll (design 39, batch 1), as the reference's: its `hp`, a
## quarter of its holder's max HP, takes the blows of the others' moves
## without the `bypasses_substitute` flag (`doll_blow()` of the formulas),
## "The substitute took damage for {pokemon}!" (19:791); emptied, it fades,
## the Pokémon's picture back, "{pokemon}'s substitute faded!" (19:794).
## Such a move's status says "But it failed to affect {pokemon}!" (19:24),
## its stat changes are refused, unsaid. The holder's own move shows the
## Pokémon's picture, then the doll again. Gone when the holder leaves,
## unsaid.
extends WgBattleEffect

## The HP it has left.
var hp := 0
## True while its holder's own move shows the Pokémon's picture.
var own_shown := false


func _init(battle: WgBattle, battler: WgBattler) -> void:
	name = &"substitute"
	@warning_ignore("integer_division")
	hp = battler.max_hp / 4
	current_battle = battle


## The substitute's test (design 39): true if `move` of `user` meets
## `target`'s doll: `target` has one, `user` is another without
## Infiltrator, and `move` lacks the `bypasses_substitute` flag (the
## reference's `authentic`, sound moves among them). Infiltrator goes past
## the doll with any move, its damage, status, stages and effects, as the
## main games; the reference's, with its damage only.
static func meets(user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	return (
		target.effect(&"substitute") != null
		and user != target
		and user.ability != &"infiltrator"
		and move != null
		and not &"bypasses_substitute" in move.flags
	)


## The doll takes `amount` (at most its HP), said; emptied, it fades.
func take(battle: WgBattle, amount: int) -> void:
	hp -= amount
	if hp > 0:
		battle.say("wg.battle.substitute.took", {"pokemon": holder.name()}, holder)
		return
	kill()
	battle.say("wg.battle.substitute.faded", {"pokemon": holder.name()}, holder)


## Passed by Baton Pass, as the reference's: a new doll, a quarter of
## `to`'s max HP, shown in its place.
func on_baton_pass(battle: WgBattle, to: WgBattler) -> WgBattleEffect:
	battle.events.append(picture(to, true))
	return (get_script() as GDScript).new(battle, to) as WgBattleEffect


## Gone: faded, its holder recalled or fainted; the Pokémon's picture back.
func kill() -> void:
	if is_dead():
		return
	super()
	var battle := current_battle
	if battle != null and holder != null:
		battle.events.append(picture(holder, false))


func on_status_prevention(
	battle: WgBattle, target: WgBattler, _status: StringName, launcher: WgBattler, move: WgMove
) -> StringName:
	if target != holder or launcher == null or not meets(launcher, holder, move):
		return &""
	battle.say("wg.battle.failed_to_affect", {"pokemon": holder.name()}, holder)
	return PREVENT


func on_stat_change_prevention(
	_battle: WgBattle,
	target: WgBattler,
	_stat: StringName,
	_stages: int,
	launcher: WgBattler,
	move: WgMove
) -> StringName:
	if target != holder or launcher == null or not meets(launcher, holder, move):
		return &""
	return PREVENT


func on_pre_accuracy_check(
	battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], _move: WgMove
) -> void:
	if user != holder or own_shown:
		return
	own_shown = true
	battle.events.append(picture(holder, false))


func on_post_action_event(battle: WgBattle) -> void:
	if not own_shown or is_dead():
		return
	own_shown = false
	battle.events.append(picture(holder, true))


## `battler`'s picture shown: its doll's, or its own as it is now
## (`look_values()` of `battler.gd`: a transformed one's copy).
static func picture(battler: WgBattler, doll: bool) -> WgBattleEvent:
	var event := WgBattleEvent.of(&"form", battler)
	event.what = &"substitute" if doll else &"own"
	event.values = battler.look_values()
	return event
