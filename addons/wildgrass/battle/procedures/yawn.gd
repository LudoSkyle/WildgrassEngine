## `yawn` (design 39, batch 3), as the reference's: its target grows
## drowsy, "{pokemon} grew drowsy!" (19:667), and falls asleep at the end
## of the next turn (`effects/drowsiness.gd`). It fails, "But it failed!",
## the ability's banner first, on a target with Sweet Veil, its own or an
## ally's. It fails to affect, "But it failed to affect {pokemon}!"
## (59:2048), a target with a status, drowsy already, behind a doll (the
## substitute's test), with Insomnia, Vital Spirit or Comatose, with Leaf
## Guard in the sun, or Minior in its Meteor form (`METEOR_SPECIES`).
## Electric and Misty Terrain keep it off (`terrain.gd`). The Sweet Veil on
## its target's side, as the main games; the reference's looks at its
## user's foes. Safeguard on its target's side: "But it
## failed!", but for an Infiltrator.
## Why: Better than the reference: an Infiltrator's Yawn goes past
## Safeguard, as Poképédia's and Pokémon Wiki's Infiltrator ignores it; the
## reference's Yawn fails there all the same.
extends WgMoveProcedure

const _Drowsiness := preload("res://addons/wildgrass/battle/effects/drowsiness.gd")

## The abilities that keep it off their holder.
const KEEPING_AWAKE: Array[StringName] = [&"insomnia", &"vital_spirit", &"comatose"]
## Minior in its Meteor form, which it fails to affect at once, as the
## reference's.
const METEOR_SPECIES := &"minior"
const METEOR_FORM := 0


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	for target in targets:
		var veil := _veil(battle, target)
		if veil != null:
			veil.show_banner(battle)
			battle.say("wg.battle.failed")
			return false
	if user.ability != &"infiltrator" and _guarded(battle, targets):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func effect_working(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var target := targets[0]
	if not _kept_off(battle, user, target, move):
		return true
	battle.say("wg.battle.yawn.failed_to_affect", {"pokemon": target.name()}, target)
	return false


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		target.add_effect(_Drowsiness.new(user))
		battle.say("wg.battle.yawn.drowsy", {"pokemon": target.name()}, target)
	return true


## True if `move` of `user` fails to affect `target`.
func _kept_off(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	return (
		not target.status.is_empty()
		or target.effect(&"drowsiness") != null
		or _Substitute.meets(user, target, move)
		or target.ability in KEEPING_AWAKE
		or (
			target.ability == &"leaf_guard"
			and _BattleField.weather_felt(battle, target) == &"sunny"
		)
		or (target.pokemon.species == METEOR_SPECIES and target.form == METEOR_FORM)
	)


## True if a target's side has Safeguard.
static func _guarded(battle: WgBattle, targets: Array[WgBattler]) -> bool:
	for target in targets:
		if _BattleStatuses.side_effect(battle, target.side, &"safeguard") != null:
			return true
	return false


## The Sweet Veil on `target`'s side: its own or an ally's; null if none.
static func _veil(battle: WgBattle, target: WgBattler) -> WgAbilityEffect:
	for one: WgBattler in [target] + battle.allies_of(target):
		var own := _BattleField.ability_of(battle, one)
		if own != null and own.name == &"sweet_veil":
			return own
	return null
