## Pickpocket and Magician (feature 33, step 6e'''a), as the reference's:
## after a blow, the holder holding nothing and standing takes the other's
## item (`steal()` of `battle_items.gd`, the player's Pokémon keeping one
## taken from a wild Pokémon), its banner then its words:
## - Pickpocket: another's contact move hit it; the user, standing, can
##   lose its item to it, and its Sheer Force did not take the move's
##   added effects off. "It stole {pokemon}'s {item}!", by the user's side
##   (19:460-462);
## - Magician: its own move hit another that can lose its item to it; not
##   when the move's recoil would knock it out, nor when a contact move
##   meets a Sticky Barb, or a Rocky Helmet that would knock it out.
##   Thief's words.
## The blow's effects asked by raw Speed, a faster Magician takes an item a
## Pickpocket target takes back.
extends WgAbilityEffect

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")


func on_post_damage(
	battle: WgBattle, target: WgBattler, lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if launcher == null or launcher == target or move == null or not holder.held_item.is_empty():
		return
	match name:
		&"pickpocket":
			if target == holder and _picks(battle, launcher, move):
				show_banner(battle)
				battle.say(
					"wg.battle.pickpocketed",
					{
						"pokemon": launcher.name(),
						"item": _Items.item_name(battle, launcher.held_item)
					},
					launcher
				)
				_Items.steal(battle, holder, launcher, launcher, move)
		&"magician":
			if launcher == holder and _conjures(battle, target, lost, move):
				show_banner(battle)
				_Items.say_stolen(battle, holder, target)
				_Items.steal(battle, holder, target, holder, move)


func _picks(battle: WgBattle, launcher: WgBattler, move: WgMove) -> bool:
	if not _BattleField.makes_contact(launcher, move):
		return false
	if not _can_take(battle, launcher):
		return false
	return not (
		launcher.ability == &"sheer_force"
		and battle.procedures.procedure_for(move).has_added_effect(launcher, move)
	)


func _conjures(battle: WgBattle, target: WgBattler, lost: int, move: WgMove) -> bool:
	if not holder.is_alive() or not _can_take(battle, target):
		return false
	if move.effect == &"recoil":
		var factor: float = battle.config.recoil_factors.get(
			String(move.id), battle.config.recoil_factor
		)
		if lost / factor >= holder.hp:
			return false
	if _BattleField.makes_contact(holder, move):
		if target.active_item(battle) == &"sticky_barb":
			return false
		if (
			target.active_item(battle) == &"rocky_helmet"
			and _Items.helmet_damage(holder) >= holder.hp
		):
			return false
	return true


## True if the holder can take the item of `victim`.
func _can_take(battle: WgBattle, victim: WgBattler) -> bool:
	return (
		_Items.can_lose(battle, victim, holder)
		and _Items.can_receive(battle, holder, victim.held_item)
	)
