## Mega Evolution in a battle (feature 33, step 11), as the reference's: a
## Pokémon holding the stone its form Mega Evolves with (an evolution of
## its form whose `mega` condition names that item), or knowing the move
## the `battle` config's `mega_moves` names for its species, Mega Evolves
## once its trainer holds an item allowing it (its data's `allows_mega`: a
## Mega Bracelet, Mega Glasses…), once a battle for each trainer. It
## happens in the turn after the switches and the items, before the moves,
## the fastest first. Each takes the battle.
extends RefCounted

const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const _BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")


## The form `battler` would Mega Evolve into; -1 if none: no
## stone of its form held, no move of `mega_moves` known (a Mega form has
## no Mega evolution of its own).
static func mega_form(battle: WgBattle, battler: WgBattler) -> int:
	var by_stone := _stone_of(battler)
	if by_stone >= 0:
		return by_stone
	var by_move: Dictionary = battle.config.mega_moves.get(str(battler.pokemon.species), {})
	if not by_move.is_empty():
		for slot in battler.moves:
			if str(slot.move) == str(by_move.get("move", "")):
				return int(by_move.get("form", 0))
	return -1


## The item of `battler`'s trainer allowing Mega Evolution (the first of its
## bag whose data's `allows_mega` is true): the player's bag, an ally's or a
## foe trainer's; &"" if none (a wild Pokémon).
static func tool_of(battle: WgBattle, battler: WgBattler) -> StringName:
	var held: Array[StringName] = []
	if _BattleTrainer.is_player_s(battler):
		var bag := battle.procedures.bag if battle.procedures != null else null
		if bag != null:
			held = bag.held()
	elif _BattleTrainer.trainer_of(battle, battler) != null:
		held.assign(_BattleTrainer.bag_of(battle, battler).keys())
	for id in held:
		var item := _item(battle, id)
		if item != null and bool(item.data.get("allows_mega", false)):
			return id
	return &""


## True if `battler` may Mega Evolve this turn: on the field, able, a form
## to Mega Evolve into, its trainer's item, its trainer not Mega Evolved yet
## in this battle (the player's other Pokémon's choice counted).
static func can_evolve(battle: WgBattle, battler: WgBattler) -> bool:
	if battler == null or not battler.on_field() or not battler.is_alive():
		return false
	if trainer_key(battler) in battle.mega_used:
		return false
	if _BattleTrainer.is_player_s(battler):
		for own: WgBattler in battle._choices:
			if own != battler and battle._choices[own].mega:
				return false
	return mega_form(battle, battler) >= 0 and not tool_of(battle, battler).is_empty()


## Who Mega Evolves once a battle: the player, the ally, each foe trainer.
static func trainer_key(battler: WgBattler) -> StringName:
	if battler.side == 0:
		return &"player" if battler.trainer_index == 0 else &"ally"
	return StringName("foe%d" % battler.trainer_index)


## The Mega Evolutions of this turn, added to `actions` (each after the
## switches and the items, before the moves): the player's chosen; a
## trainer's AI whose level may (`mega` in its `ai_levels`) whenever it
## can, but with a switch, as the reference's.
static func add_actions(battle: WgBattle, actions: Array[Dictionary]) -> void:
	var added: Array[Dictionary] = []
	for action in actions:
		var battler: WgBattler = action["battler"]
		var choice: WgBattleChoice = action["choice"]
		var wanted := choice.mega
		if not _BattleTrainer.is_player_s(battler):
			wanted = (choice.kind != &"switch" and _BattleAi.can(battle, "mega", battler))
		if not wanted or not can_evolve(battle, battler):
			continue
		var mega := WgBattleChoice.new()
		mega.kind = &"mega"
		(
			added
			. append(
				{
					"battler": battler,
					"choice": mega,
					"move": null,
					"priority": 0,
					"speed": _BattleFormulas.stat_of(battle, battler, &"speed"),
					"tie": battle.random.randf(),
					"first": [],
				}
			)
		)
	actions.append_array(added)


## `battler` Mega Evolves, if it still can: its stone reacting to its
## trainer's item (19:1165), or its trainer's wish reaching it with no
## stone (a move of `mega_moves`, 19:1247); its form, its types, its stats
## (not its HP) and its ability (its new form's first) are its Mega form's
## (a `form` event, `what` `mega`); "{pokemon} has Mega Evolved into Mega
## {species}!" (19:1168); then its ability comes in as on entering.
static func evolve(battle: WgBattle, battler: WgBattler) -> void:
	var form := mega_form(battle, battler)
	var tool := tool_of(battle, battler)
	var key := trainer_key(battler)
	# A trainer's second Pokémon asked this turn: the first went before it.
	if form < 0 or key in battle.mega_used:
		return
	battle.mega_used.append(key)
	var values := {"pokemon": battler.name(), "trainer": _trainer_name(battle, battler)}
	if _stone_of(battler) >= 0:
		values["item"] = _item_name(battle, battler.held_item)
		values["tool"] = _item_name(battle, tool)
		battle.say("wg.battle.mega.reacting", values, battler)
	else:
		battle.say("wg.battle.mega.wish", values, battler)
	battler.mega = true
	battler.change_form(form)
	var data := battler.form_data()
	if data != null and not data.abilities.is_empty():
		battler.ability = data.abilities[0]
		battler.own_ability = battler.ability
	var event := WgBattleEvent.of(&"form", battler)
	event.what = &"mega"
	battle.events.append(event)
	var species := battler.pokemon.species_data()
	battle.say(
		"wg.battle.mega.evolved",
		{
			"pokemon": battler.name(),
			"species": species.name if species != null else String(battler.pokemon.species)
		},
		battler
	)
	var effect := _BattleField.ability_of(battle, battler)
	if effect != null:
		effect.on_switch_event(battle, battler, battler)


## The form the stone `battler` holds Mega Evolves it into; -1 if none.
static func _stone_of(battler: WgBattler) -> int:
	var form := battler.form_data()
	if form == null or battler.held_item.is_empty():
		return -1
	for evolution: Dictionary in form.evolutions:
		for condition: Dictionary in evolution.get("conditions", []):
			if condition.get("type") == "mega" and str(condition.get("value")) == battler.held_item:
				return int(evolution.get("form", 0))
	return -1


## The name of `battler`'s trainer: the player's, the ally's, a foe's.
static func _trainer_name(battle: WgBattle, battler: WgBattler) -> String:
	if _BattleTrainer.is_player_s(battler):
		return battle.setup.player
	var trainer := _BattleTrainer.trainer_of(battle, battler)
	return trainer.name if trainer != null else ""


static func _item(battle: WgBattle, id: StringName) -> WgItem:
	var bag := battle.procedures.bag if battle.procedures != null else null
	return bag.item(id) if bag != null and not id.is_empty() else null


static func _item_name(battle: WgBattle, id: StringName) -> String:
	var item := _item(battle, id)
	return item.name if item != null else String(id)
