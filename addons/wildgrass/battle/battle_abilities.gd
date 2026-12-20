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


## True if `launcher` ignores the ability asking (Thick Fat, Clear Body…):
## it has one of `BREAKERS`, whose banner shows once a move, the first time
## asked, as the reference's `can_be_lowered_or_canceled?`; or it is
## playing one of the battle's `BREAKING_MOVES` (Moongeist Beam), with no
## banner, as the main games. False with no launcher.
static func breaks_the_mold(battle: WgBattle, launcher: WgBattler) -> bool:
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


## `battler` takes `ability` for the battle (its effect made anew), as
## Trace (step 6e'''b), its effects told first
## (`on_pre_ability_change`); a new one then comes in as on entering
## (`on_switch_event(battler, battler)`: a traced Intimidate scares). Its
## Pokémon keeps its own, given back as it leaves the field (`enter()` of
## `battle_field.gd`).
static func change_ability(battle: WgBattle, battler: WgBattler, ability: StringName) -> void:
	if battler.ability == ability:
		return
	for told in battle.each_effects([battler]):
		told.on_pre_ability_change(battle, ability, battler)
	battler.ability = ability
	var effect := _BattleField.ability_of(battle, battler)
	if effect != null:
		effect.on_switch_event(battle, battler, battler)
	_BattleField.tell_weather(battle)
	_BattleIllusion.wore_off(battle, battler)


## The name of ability `id` in the words (the game's abilities); its id if
## unknown.
static func ability_name(battle: WgBattle, id: StringName) -> String:
	var abilities := battle.procedures.abilities if battle.procedures != null else null
	var found := abilities.find(id) if abilities != null and abilities.has(id) else null
	return found.name if found != null else String(id)
