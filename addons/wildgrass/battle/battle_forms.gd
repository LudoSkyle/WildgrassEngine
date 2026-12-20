## A battler's form in a battle (design 41, changing form): the form its
## held item gives under Multitype or RKS System, a change shown and told,
## and a form given back as it leaves the field. Its Pokémon keeps its
## own (`WgBattler.change_form()`).
extends RefCounted

## The `battle` config's table each ability reads (Multitype: the plates,
## RKS System: the memories).
const ITEM_TABLES: Dictionary[StringName, StringName] = {
	&"multitype": &"plate_types",
	&"rks_system": &"memory_types",
}

## The species that take their own form back as they leave the field
## (Meloetta, turned by Relic Song), as the reference's.
const BACK_ON_LEAVING: Array[StringName] = [&"meloetta"]
## Burmy's forms by its cloak, as the reference's: Plant, Sandy, Trash.
const PLANT_CLOAK := 0
const SANDY_CLOAK := 1
const TRASH_CLOAK := 2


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


## `battler` leaving the field (switched out, or replaced once fainted)
## takes its Pokémon's own form back if its species is one of
## `BACK_ON_LEAVING`, silently: it is no longer seen.
static func left_field(battler: WgBattler) -> void:
	if battler.pokemon.species in BACK_ON_LEAVING:
		battler.change_form(battler.pokemon.form)


## As a battle ends, whatever its result, each Burmy of the player's own
## party (fought or not, as the reference's) takes the cloak of where it was
## fought: Plant in grass, or outside on regular ground; Trash inside on
## regular ground; Sandy anywhere else (a cave, sand, water…). Its Pokémon
## keeps it (`WgPokemon.set_form()`); a species without that form keeps its
## own.
static func cloak(battle: WgBattle) -> void:
	var cloak_form := SANDY_CLOAK
	match battle.setup.place:
		&"grass":
			cloak_form = PLANT_CLOAK
		&"":
			cloak_form = PLANT_CLOAK if battle.setup.outside else TRASH_CLOAK
	for battler: WgBattler in battle.sides[0]:
		if battler.trainer_index == 0 and battler.pokemon.species == &"burmy":
			battler.pokemon.set_form(cloak_form)
