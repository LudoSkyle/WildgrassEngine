## The screens the battle screen opens over itself for the player's choice
## (feature 33): the bag in its battle mode, the party screen for an item,
## a switch or a fainted Pokémon's replacement. Each takes the screen; it
## holds nothing.
extends RefCounted

const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _BattleRevive := preload("res://addons/wildgrass/battle/battle_revive.gd")


## The bag in its battle mode (step 4), then for an item used on a Pokémon
## the party screen in its `battle_item` mode; the logic gets the choice
## of the Pokémon choosing. Cancel on the party goes back to the bag, on
## the bag to the menu.
static func bag(screen: WgBattleScreen) -> void:
	var screens := screen.screens
	if screens == null or str(screens.scene_path(&"bag")).is_empty():
		screen._sound(&"buzzer")
		return
	var choosing := screen._choosing
	while still(screen, choosing):
		var refusal := func(id: StringName) -> String:
			return _BattleBag.item_refusal(screen.battle, id)
		var bag_screen := (
			screens.open(&"bag", {"mode": &"battle", "refusal": refusal}) as WgBagScreen
		)
		if bag_screen == null:
			return
		if not bag_screen.is_closed():
			await bag_screen.closed
		var id := bag_screen.result
		if id.is_empty():
			return
		await use(screen, id)


## The player's Pokémon choosing uses `id`: at once for a ball or a fleeing
## item, on itself for an item on the one on the field, else on the one
## the party screen chooses; the logic gets the choice, none if the party
## screen was left.
static func use(screen: WgBattleScreen, id: StringName) -> void:
	var battle := screen.battle
	var choice: WgBattleChoice = null
	match _BattleBag.item_target(battle, id):
		&"none":
			choice = WgBattleChoice.use_item(id)
		&"active":
			choice = WgBattleChoice.use_item(id, screen._choosing.party_index)
		_:
			choice = await _item_on_party(screen, id)
	if choice != null:
		await screen._play(battle.choose(choice))


## The party screen in its `battle` mode: the index of the Pokémon chosen,
## -1 if none; those on the field refused. `forced`: its Pokémon fainted,
## Cancel is refused. `trapped`: the party index of the Pokémon switching
## out while held in (Wrap, Mean Look), every Pokémon then refused, said.
static func party(screen: WgBattleScreen, forced: bool, trapped := -1) -> int:
	var screens := screen.screens
	if screens == null or str(screens.scene_path(&"party")).is_empty():
		return -1
	var battle := screen.battle
	# The party shows what the battle did so far.
	battle.write_back_party()
	var out: Array[int] = []
	for position in battle.places():
		var own := battle.active(0, position)
		if own != null and own.is_alive():
			out.append(own.party_index)
	# A rotation battle's back (feature 46): already out.
	for back: WgBattler in battle.ring(0).slice(1):
		if back != null:
			out.append(back.party_index)
	var opened := (
		(
			screens
			. open(
				&"party",
				{
					"mode": &"battle",
					"leave": not forced,
					"out": out[0] if not out.is_empty() else -1,
					"outs": out,
					"trapped": trapped,
					"fighting": fighting(battle),
				}
			)
		)
		as WgPartyScreen
	)
	if opened == null:
		return -1
	if not opened.is_closed():
		await opened.closed
	var chosen := opened.chosen
	if chosen < 0:
		await back(screen)
	return chosen


## The battle screen back a tick after a screen over it closed with nothing
## chosen: false if it is being freed then. Screens close before it as the
## game quits; it then opens, says and plays nothing more.
static func back(screen: WgBattleScreen) -> bool:
	await screen._await(screen.ticked, 0.0)
	return not screen._freed


## The player's Pokémon fainted: they send another, the party screen asked
## until one can come.
static func replace(screen: WgBattleScreen) -> void:
	var battle := screen.battle
	while not screen._freed and battle.needs()["kind"] == &"replace":
		var index := await party(screen, true)
		var events := battle.replace(index)
		if not events.is_empty():
			await screen._play(events)
		elif screen.screens == null or str(screen.screens.scene_path(&"party")).is_empty():
			# No party screen: the first that can.
			for battler: WgBattler in battle.sides[0]:
				if battler.is_alive() and not battler.on_field():
					await screen._play(battle.replace(battler.party_index))
					break


## The player's Pokémon used Revival Blessing (`needs()`' `revive`): the
## party screen in its `battle_item` mode, which can't be left, until they
## choose a fainted one; the first that can be with no party screen.
static func revive(screen: WgBattleScreen) -> void:
	var battle := screen.battle
	while not screen._freed and battle.needs()["kind"] == &"revive":
		var able: Array[int] = []
		for battler in _BattleRevive.fainted(battle, battle.needs()["battler"]):
			able.append(battler.party_index)
		var index := able[0]
		if screen.screens != null and not str(screen.screens.scene_path(&"party")).is_empty():
			battle.write_back_party()
			var args := {
				"mode": &"battle_item",
				"leave": false,
				"refusal": func(at: int) -> String: return "" if at in able else "wg.bag.no_effect",
				"fighting": fighting(battle),
			}
			var opened := screen.screens.open(&"party", args) as WgPartyScreen
			if opened != null and not opened.is_closed():
				await opened.closed
			index = opened.chosen if opened != null else -1
			if index < 0 and not await back(screen):
				return
		var events := battle.replace(index)
		if not events.is_empty():
			await screen._play(events)


## The player's own Pokémon in `battle`, by their index there: the team it
## was given (not the party's whole), a level cap's copies; not an ally's.
static func fighting(battle: WgBattle) -> Array[WgPokemon]:
	var found: Array[WgPokemon] = []
	for battler: WgBattler in battle.sides[0]:
		if battler.trainer_index == 0:
			found.append(battler.pokemon)
	return found


## True while `own` is still to choose.
static func still(screen: WgBattleScreen, own: WgBattler) -> bool:
	var battle := screen.battle
	return (
		not screen._freed
		and not battle.is_over()
		and not battle.has_chosen()
		and battle.needs().get("battler") == own
	)


## The party screen choosing the Pokémon the item `id` is used on, and its
## move if it asks one; null if cancelled.
static func _item_on_party(screen: WgBattleScreen, id: StringName) -> WgBattleChoice:
	var screens := screen.screens
	var battle := screen.battle
	if str(screens.scene_path(&"party")).is_empty():
		var own := battle.active(0)
		return WgBattleChoice.use_item(id, own.party_index if own != null else 0, 0)
	battle.write_back_party()
	var refusal := func(index: int) -> String:
		return _BattleBag.item_refusal(screen.battle, id, index)
	var args := {
		"mode": &"battle_item",
		"item": id,
		"asks_move": _BattleBag.item_asks_move(battle, id),
		"refusal": refusal,
		"battle_moves": screen._battle_moves,
		"fighting": fighting(battle),
	}
	var opened := screens.open(&"party", args) as WgPartyScreen
	if opened == null:
		return null
	if not opened.is_closed():
		await opened.closed
	if opened.chosen < 0:
		await back(screen)
		return null
	return WgBattleChoice.use_item(id, opened.chosen, opened.chosen_move)
