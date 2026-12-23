## What the abilities share in battle (feature 33, step 6c): Mold Breaker's
## test, the weather an ability reads, Magic Guard's test (step 6e''b).
extends RefCounted

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleIllusion := preload("res://addons/wildgrass/battle/battle_illusion.gd")
const _MoldBreaker := preload("res://addons/wildgrass/battle/abilities/mold_breaker.gd")

## The abilities that ignore those that can be ignored.
const BREAKERS: Array[StringName] = [&"mold_breaker", &"teravolt", &"turboblaze"]
## The abilities whose holder's types can't change (Trick-or-Treat…), as the
## reference's.
const TYPE_KEEPERS: Array[StringName] = [&"multitype", &"rks_system"]
## The abilities no move takes away nor suppresses (Gastro Acid), as the
## reference's.
const UNCHANGEABLE: Array[StringName] = [
	&"as_one",
	&"battle_bond",
	&"comatose",
	&"commander",
	&"disguise",
	&"gulp_missile",
	&"hadron_engine",
	&"hunger_switch",
	&"ice_face",
	&"imposter",
	&"multitype",
	&"orichalcum_pulse",
	&"power_construct",
	&"protosynthesis",
	&"quark_drive",
	&"rks_system",
	&"schooling",
	&"shields_down",
	&"stance_change",
	&"zen_mode",
	&"zero_to_hero",
]
## The abilities no Pokémon takes from another (Entrainment, Role Play,
## Skill Swap, Power of Alchemy), as the reference's own.
const UNRECEIVABLE: Array[StringName] = [
	&"as_one",
	&"battle_bond",
	&"comatose",
	&"commander",
	&"disguise",
	&"flower_gift",
	&"forecast",
	&"gulp_missile",
	&"hadron_engine",
	&"hunger_switch",
	&"ice_face",
	&"illusion",
	&"imposter",
	&"multitype",
	&"neutralizing_gas",
	&"orichalcum_pulse",
	&"poison_puppeteer",
	&"power_construct",
	&"power_of_alchemy",
	&"prokosynthesis",
	&"protosynthesis",
	&"quark_drive",
	&"receiver",
	&"rks_system",
	&"schooling",
	&"shields_down",
	&"stance_change",
	&"trace",
	&"wonder_guard",
	&"zen_mode",
	&"zero_to_hero",
]
## The abilities each move can't replace, by the move, as the reference's.
const KEPT_FROM: Dictionary[StringName, Array] = {
	&"entrainment": [&"truant"],
	&"simple_beam": [&"simple", &"truant"],
	&"worry_seed": [&"insomnia", &"truant"],
}


## True if `battler` holds a working Ability Shield: its ability can't be
## changed, suppressed nor ignored, as the main games (one suppressed before
## stays so). The item has no effect of its own.
static func shielded(battle: WgBattle, battler: WgBattler) -> bool:
	return battler.active_item(battle) == &"ability_shield"


## True if `launcher` ignores the ability asking (Thick Fat, Clear Body…):
## it has one of `BREAKERS`, whose banner shows once a move, the first time
## asked, as the reference's `can_be_lowered_or_canceled?`; or it is
## playing one of the battle's `BREAKING_MOVES` (Moongeist Beam), with no
## banner, as the main games. False with no launcher, and against the
## ability of `keeper` when it is `shielded()`.
static func breaks_the_mold(
	battle: WgBattle, launcher: WgBattler, keeper: WgBattler = null
) -> bool:
	if keeper != null and shielded(battle, keeper):
		return false
	if launcher != null and battle != null and battle.mold_breaking_user == launcher:
		return true
	if launcher == null or launcher.ability not in BREAKERS:
		return false
	var breaker := (
		_BattleField.ability_of(battle, launcher) as _MoldBreaker if battle != null else null
	)
	if breaker != null and not breaker.shown:
		breaker.shown = true
		breaker.show_banner(battle)
	return true


## The weather `effect`'s holder feels (none under Air Lock, no sun nor rain
## under its Utility Umbrella); none without a battle.
static func weather_of(effect: WgBattleEffect) -> StringName:
	var battle := effect.current_battle
	return _BattleField.weather_felt(battle, effect.holder) if battle != null else &""


## True if `effect`'s holder feels `weather` (`feels()` of
## `battle_field.gd`: snow as hail too); false without a battle.
static func feels(effect: WgBattleEffect, weather: StringName) -> bool:
	var battle := effect.current_battle
	return battle != null and _BattleField.feels(battle, weather, effect.holder)


## True if `battler` loses HP to what is not a move's blow (poison, a
## burn, Wrap, recoil, a crash, Spiky Shield): not with Magic Guard, as
## the reference's tests in each (step 6e''b).
static func hurt_indirectly(battler: WgBattler) -> bool:
	return battler.ability != &"magic_guard"


## `battler` takes `ability` for the battle (its effect made anew), as
## Trace (step 6e'''b), its effects told first
## (`on_pre_ability_change`); a new one then comes in as on entering
## (`on_switch_event(battler, battler)`: a traced Intimidate scares). Its
## Pokémon keeps its own, given back as it leaves the field (`enter()` of
## `battle_field.gd`). Its illusion wears off last (`battle_illusion.gd`).
static func change_ability(battle: WgBattle, battler: WgBattler, ability: StringName) -> void:
	if battler.ability == ability:
		return
	_set_ability(battle, battler, ability)
	_enter(battle, battler)
	_BattleField.tell_weather(battle)
	_BattleIllusion.wore_off(battle, battler)


## True if `receiver` can take the ability of `giver` (design 41, batch
## 22), as the reference's: `giver` has one (none while suppressed), the
## receiver's is not of `UNCHANGEABLE`, the giver's not of `UNRECEIVABLE`,
## and the receiver's is not one `move_id` can't replace (`KEPT_FROM`). No
## giver: an ability the move gives (Simple Beam). A `shielded()` receiver
## keeps its own.
static func can_change(receiver: WgBattler, giver: WgBattler, move_id := &"") -> bool:
	if shielded(null, receiver):
		return false
	if giver != null and (giver.ability.is_empty() or giver.ability in UNRECEIVABLE):
		return false
	return (
		receiver.ability not in UNCHANGEABLE and receiver.ability not in KEPT_FROM.get(move_id, [])
	)


## `receiver` takes `ability` (design 41, batch 22), as the reference's:
## its banner, the new one's, the words `key` with `values`, then it comes
## in as on entering unless it is its Pokémon's own; its illusion wears
## off last. Suppressed (Gastro Acid), it stays so.
static func give_ability(
	battle: WgBattle, receiver: WgBattler, ability: StringName, key: String, values: Dictionary
) -> void:
	_banner(battle, receiver)
	_set_ability(battle, receiver, ability)
	_banner(battle, receiver)
	battle.say(key, values, receiver)
	if receiver.ability != receiver.own_ability:
		_enter(battle, receiver)
	_BattleField.tell_weather(battle)
	_BattleIllusion.wore_off(battle, receiver)


## `user` and `target` swap their abilities (Skill Swap), as the
## reference's: both banners, both changed, both new banners, "{pokemon}
## swapped Abilities with its target!" (19:508), then each comes in, the
## user first, unless it has its Pokémon's own back; last, their
## illusions wear off.
static func swap_abilities(battle: WgBattle, user: WgBattler, target: WgBattler) -> void:
	_banner(battle, user)
	_banner(battle, target)
	var theirs := target.ability
	_set_ability(battle, target, user.ability)
	_set_ability(battle, user, theirs)
	_banner(battle, user)
	_banner(battle, target)
	battle.say("wg.battle.swapped_abilities", {"pokemon": user.name()}, user)
	var both: Array[WgBattler] = [user, target]
	for battler in both:
		if battler.ability != battler.own_ability:
			_enter(battle, battler)
	for battler in both:
		_BattleIllusion.wore_off(battle, battler)


static func _set_ability(battle: WgBattle, battler: WgBattler, ability: StringName) -> void:
	for told in battle.each_effects([battler]):
		told.on_pre_ability_change(battle, ability, battler)
	battler.ability = ability


## Its ability comes in as on entering (a traced Intimidate scares); not a
## fainted one's (Wandering Spirit).
static func _enter(battle: WgBattle, battler: WgBattler) -> void:
	var effect := _BattleField.ability_of(battle, battler)
	if effect != null and battler.is_alive():
		effect.on_switch_event(battle, battler, battler)


## Its ability's banner; none while it has none.
static func _banner(battle: WgBattle, battler: WgBattler) -> void:
	if battler.ability.is_empty():
		return
	var event := WgBattleEvent.of(&"ability", battler)
	event.what = battler.ability
	battle.events.append(event)


## The name of ability `id` in the words (the game's abilities); its id if
## unknown.
static func ability_name(battle: WgBattle, id: StringName) -> String:
	var abilities := battle.procedures.abilities if battle.procedures != null else null
	var found := abilities.find(id) if abilities != null and abilities.has(id) else null
	return found.name if found != null else String(id)
