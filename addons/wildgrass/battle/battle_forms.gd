## A battler's form in a battle (design 41, changing form): the form its
## held item gives under Multitype or RKS System, and a change shown and
## told. Its Pokémon keeps its own (`WgBattler.change_form()`).
extends RefCounted

## The `battle` config's table each ability reads (Multitype: the plates,
## RKS System: the memories).
const ITEM_TABLES: Dictionary[StringName, StringName] = {
	&"multitype": &"plate_types",
	&"rks_system": &"memory_types",
}


## `battler`, as the battle starts, takes the form its held item gives
## under one of `ITEM_TABLES`, as the main games: its species' first form
## of the item's type, else form 0 (Normal); silently, before it is seen.
static func by_held_item(battle: WgBattle, battler: WgBattler) -> void:
	if not ITEM_TABLES.has(battler.ability):
		return
	var table: Dictionary = battle.config.get(ITEM_TABLES[battler.ability])
	var type := StringName(table.get(String(battler.held_item), ""))
	var wanted := 0
	for form in battler.pokemon.species_data().forms:
		if not form.types.is_empty() and form.types[0] == type:
			wanted = form.form
			break
	if wanted != battler.form:
		battler.change_form(wanted)


## `battler` takes `form`, after the banner of `ability` if given; the
## screen told (a `form` event), then `said` about it if given.
static func change(
	battle: WgBattle, battler: WgBattler, form: int, said := "", ability: WgAbilityEffect = null
) -> void:
	if ability != null:
		ability.show_banner(battle)
	battler.change_form(form)
	battle.events.append(WgBattleEvent.of(&"form", battler))
	if not said.is_empty():
		battle.say(said, {"pokemon": battler.name()}, battler)
