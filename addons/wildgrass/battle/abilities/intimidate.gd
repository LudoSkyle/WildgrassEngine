## Intimidate (feature 33, step 6), as the reference's: on entering, with a
## foe alive in front, its banner; each foe then loses a stage of Attack,
## the holder its launcher (Mist and the guards act). A foe with one of
## `IMMUNE` shows its own banner and keeps its Attack, with no words (the
## reference's generation 8 rule). A foe with Rattled whose Attack fell
## gains a stage of Speed, its banner first (`rattled.gd`); then one with
## an Adrenaline Orb too (`items/adrenaline_orb.gd`).
extends WgAbilityEffect

const _AdrenalineOrb := preload("res://addons/wildgrass/battle/items/adrenaline_orb.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _Rattled := preload("res://addons/wildgrass/battle/abilities/rattled.gd")

const IMMUNE: Array[StringName] = [&"own_tempo", &"oblivious", &"inner_focus", &"scrappy"]
## The ability that raises its holder's Attack a stage instead, its banner first.
const GUARD_DOG := &"guard_dog"


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with != holder:
		return
	var foes := battle.foes_of(with)
	if foes.is_empty():
		return
	show_banner(battle)
	for foe in foes:
		if foe.ability in IMMUNE or foe.ability == GUARD_DOG:
			var banner := WgBattleEvent.of(&"ability", foe)
			banner.what = foe.ability
			battle.events.append(banner)
			if foe.ability == GUARD_DOG:
				_BattleStatuses.change_stage(battle, foe, &"attack", 1, with)
		elif _BattleStatuses.change_stage(battle, foe, &"attack", -1, with):
			var rattled := _BattleField.ability_of(battle, foe) as _Rattled
			if rattled != null:
				rattled.rattle(battle)
			var orb := _BattleField.item_of(battle, foe) as _AdrenalineOrb
			if orb != null:
				orb.intimidated(battle)
