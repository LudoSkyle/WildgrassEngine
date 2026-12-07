## The engine's items in a battle (feature 33, step 4), by kind, as the
## reference's battle effects: each kind's `refusal` (a key, "" if the item
## can be used on that battler) and `use` (true if it did something). They
## act on the battler; `write_back()` takes them to its Pokémon at the end.
## `Wildgrass.battles.add_item_use()` registers them; a game adds its own
## kinds, or replaces these.
extends RefCounted

const _FocusEnergy := preload("res://addons/wildgrass/battle/effects/focus_energy.gd")
const _Mist := preload("res://addons/wildgrass/battle/effects/mist.gd")
const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _BattleExperience := preload("res://addons/wildgrass/battle/battle_experience.gd")
const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

## The refusal of an item that cannot be used on that Pokémon.
const NO_EFFECT := "wg.bag.no_effect"


## True if `holder`'s item can change hands (Thief, Trick, Pluck): able
## to fight, holding one, not one the `battle` config's `held_for_good`
## or `held_by_species` keeps on it. Later (step 6): Sticky Hold, a
## Substitute, a Mega Stone.
static func can_lose(battle: WgBattle, holder: WgBattler) -> bool:
	if not holder.is_alive() or holder.held_item.is_empty():
		return false
	var item := String(holder.held_item)
	return (
		item not in battle.config.held_for_good
		and item not in battle.config.held_by_species.get(String(holder.pokemon.species), [])
	)


## The name of `id`, for messages: its item's, else the id.
static func item_name(battle: WgBattle, id: StringName) -> String:
	var item := _BattleBag.item_of(battle, id)
	return item.name if item != null else String(id)


## Registers each kind on `battles`.
static func register(battles: WgBattlesService) -> void:
	battles.add_item_use(&"heal", {"refusal": _heal_refusal, "use": _heal})
	battles.add_item_use(&"pp", {"refusal": _pp_refusal, "use": _pp, "move": true})
	battles.add_item_use(&"all_pp", {"refusal": _pp_refusal, "use": _all_pp})
	battles.add_item_use(&"stat_boost", {"refusal": _boost_refusal, "use": _boost, "active": true})
	battles.add_item_use(&"focus", {"refusal": _focus_refusal, "use": _focus, "active": true})
	battles.add_item_use(&"mist", {"refusal": _mist_refusal, "use": _mist, "active": true})


static func _statuses(item: WgItem) -> Array[StringName]:
	var found: Array[StringName] = []
	for status: Variant in item.data.get("statuses", []):
		found.append(StringName(str(status)))
	return found


## Fainted only for an item that revives, and only then; HP below its most,
## or a status it cures, or confusion: an item that does several (Full
## Restore) is refused only when it does none.
static func _heal_refusal(_battle: WgBattle, battler: WgBattler, item: WgItem) -> String:
	var statuses := _statuses(item)
	if battler.is_alive() == (&"fainted" in statuses):
		return NO_EFFECT
	if not battler.is_alive():
		return ""
	var heals_hp := int(item.data.get("hp", 0)) > 0 or float(item.data.get("hp_rate", 0.0)) > 0.0
	if heals_hp and battler.hp < battler.max_hp:
		return ""
	if not battler.status.is_empty() and battler.status in statuses:
		return ""
	if &"confusion" in statuses and battler.effect(&"confusion") != null:
		return ""
	return NO_EFFECT


## Its HP (`hp`, plus `hp_rate` of its most), its statuses and confusion, as
## feature 23's on a Pokémon.
static func _heal(battle: WgBattle, battler: WgBattler, item: WgItem, _move: int) -> bool:
	var rate := float(item.data.get("hp_rate", 0.0))
	var amount := (
		int(item.data.get("hp", 0)) + (maxi(int(battler.max_hp * rate), 1) if rate > 0.0 else 0)
	)
	var statuses := _statuses(item)
	if amount > 0:
		_BattleHealth.heal(battle, battler, amount)
	if not battler.status.is_empty() and battler.status in statuses:
		battle.cure(battler, true)
	var confused := battler.effect(&"confusion")
	if &"confusion" in statuses and confused != null:
		confused.kill()
		battle.say("wg.battle.snapped_out", {"pokemon": battler.name()}, battler)
	_BattleExperience.change_friendship(battler.pokemon, int(item.data.get("friendship", 0)))
	return true


static func _pp_refusal(_battle: WgBattle, battler: WgBattler, _item: WgItem) -> String:
	return (
		""
		if battler.moves.any(func(slot: WgMoveSlot) -> bool: return slot.pp < slot.max_pp)
		else NO_EFFECT
	)


## `pp` to the move chosen, at most its most.
static func _pp(battle: WgBattle, battler: WgBattler, item: WgItem, move: int) -> bool:
	if (
		move < 0
		or move >= battler.moves.size()
		or battler.moves[move].pp >= battler.moves[move].max_pp
	):
		return false
	var slot := battler.moves[move]
	slot.pp = mini(slot.pp + int(item.data.get("pp", 0)), slot.max_pp)
	_BattleExperience.change_friendship(battler.pokemon, int(item.data.get("friendship", 0)))
	battle.say(
		"wg.use.pp", {"pokemon": battler.name(), "move": _BattleBag.move_name(battle, slot.move)}
	)
	return true


static func _all_pp(battle: WgBattle, battler: WgBattler, item: WgItem, _move: int) -> bool:
	for slot in battler.moves:
		slot.pp = mini(slot.pp + int(item.data.get("pp", 0)), slot.max_pp)
	_BattleExperience.change_friendship(battler.pokemon, int(item.data.get("friendship", 0)))
	battle.say("wg.use.pp", {"pokemon": battler.name()})
	return true


## Able to fight, on the field, its stage below +6.
static func _boost_refusal(_battle: WgBattle, battler: WgBattler, item: WgItem) -> String:
	var stat := StringName(str(item.data.get("stat", "")))
	if not battler.is_alive() or not battler.on_field() or not stat in WgBattler.STAGED:
		return NO_EFFECT
	return NO_EFFECT if battler.stages[stat] >= WgBattler.MOST_STAGE else ""


static func _boost(battle: WgBattle, battler: WgBattler, item: WgItem, _move: int) -> bool:
	var changed := _BattleStatuses.change_stage(
		battle, battler, StringName(str(item.data.get("stat", ""))), int(item.data.get("count", 1))
	)
	if changed:
		_BattleExperience.change_friendship(battler.pokemon, int(item.data.get("friendship", 0)))
	return changed


## Able to fight, on the field, without Focus Energy.
static func _focus_refusal(_battle: WgBattle, battler: WgBattler, _item: WgItem) -> String:
	return (
		NO_EFFECT
		if (
			not battler.is_alive()
			or not battler.on_field()
			or battler.effect(&"focus_energy") != null
		)
		else ""
	)


static func _focus(battle: WgBattle, battler: WgBattler, item: WgItem, _move: int) -> bool:
	battler.add_effect(_FocusEnergy.new(battle, battler))
	battle.say("wg.battle.pumped", {"pokemon": battler.name(), "item": item.name}, battler)
	_BattleExperience.change_friendship(battler.pokemon, int(item.data.get("friendship", 0)))
	return true


## Able to fight, on the field, its side without Mist.
static func _mist_refusal(battle: WgBattle, battler: WgBattler, _item: WgItem) -> String:
	return (
		NO_EFFECT
		if (
			not battler.is_alive()
			or not battler.on_field()
			or _BattleStatuses.side_effect(battle, battler.side, &"mist") != null
		)
		else ""
	)


static func _mist(battle: WgBattle, battler: WgBattler, item: WgItem, _move: int) -> bool:
	_BattleStatuses.add_side_effect(battle, battler.side, _Mist.new(battle, battler.side))
	battle.say("wg.battle.mist" + ("" if battler.side == 0 else ".foe"))
	_BattleExperience.change_friendship(battler.pokemon, int(item.data.get("friendship", 0)))
	return true
