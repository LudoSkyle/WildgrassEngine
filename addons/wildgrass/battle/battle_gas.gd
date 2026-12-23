## Neutralizing Gas, as the main games: while a holder is on the field, the
## other battlers' abilities there are suppressed (`effects/neutralized.gd`),
## but those of `NEVER_NEUTRALIZED` and one an Ability Shield keeps. It
## starts before anything as the holder comes in: its banner, "Neutralizing
## gas filled the area!". The last holder gone (fainted, its ability changed
## or suppressed) or about to leave: "The effects of the neutralizing gas
## wore off!", then each ability it kept comes in as on entering, the
## fastest first.
## Why: The reference keeps from it the abilities no move changes (Hunger
## Switch, Protosynthesis…), and gives them back once the holder left.
extends RefCounted

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleEnd := preload("res://addons/wildgrass/battle/battle_end.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleIllusion := preload("res://addons/wildgrass/battle/battle_illusion.gd")
const _Neutralized := preload("res://addons/wildgrass/battle/effects/neutralized.gd")

const GAS := &"neutralizing_gas"
## The abilities it leaves working.
const NEVER_NEUTRALIZED: Array[StringName] = [
	GAS,
	&"as_one",
	&"battle_bond",
	&"comatose",
	&"disguise",
	&"gulp_missile",
	&"ice_face",
	&"multitype",
	&"power_construct",
	&"rks_system",
	&"schooling",
	&"shields_down",
	&"stance_change",
	&"zen_mode",
	&"zero_to_hero",
]
## Those that work again without coming in as on entering.
const UNSAID: Array[StringName] = [&"imposter", &"unnerve"]


## The gas filling the field, reaching who came, or gone, by who stands there
## now, but `leaving`.
static func settle(battle: WgBattle, leaving: WgBattler = null) -> void:
	var there := battle.fighting()
	there.erase(leaving)
	var holders := there.filter(func(one: WgBattler) -> bool: return one.ability == GAS)
	if holders.is_empty():
		if battle.gas_out:
			_clear(battle)
		return
	if not battle.gas_out:
		battle.gas_out = true
		(_BattleField.ability_of(battle, holders[0]) as WgAbilityEffect).show_banner(battle)
		battle.say("wg.battle.neutralizing_gas")
	for battler in there:
		if (
			battler.ability.is_empty()
			or battler.ability in NEVER_NEUTRALIZED
			or battler.effect(&"neutralized") != null
			or _BattleAbilities.shielded(battle, battler)
		):
			continue
		for effect in _BattleField.each_effects(battle, [battler], false):
			effect.on_pre_ability_change(battle, &"", battler)
		_BattleIllusion.wore_off(battle, battler)
		battler.add_effect(_Neutralized.new())
	_BattleField.tell_weather(battle)


static func _clear(battle: WgBattle) -> void:
	battle.gas_out = false
	var freed: Array[WgBattler] = []
	for side: Array in battle.sides:
		for battler: WgBattler in side:
			var effect := battler.effect(&"neutralized")
			if effect != null:
				effect.kill()
				if battler.on_field() and battler.is_alive():
					freed.append(battler)
	if not _BattleEnd.able(battle, 0) or not _BattleEnd.able(battle, 1):
		return
	battle.say("wg.battle.neutralizing_gas.ended")
	for battler in _BattleField.by_speed(battle, freed):
		var own := _BattleField.ability_of(battle, battler)
		if own != null and battler.ability not in UNSAID:
			own.on_switch_event(battle, battler, battler)
	_BattleField.tell_weather(battle)
