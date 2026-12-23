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
## The orbs giving a Primal Reversion, and the species each reverts.
const PRIMAL_ORBS: Dictionary[StringName, StringName] = {
	&"red_orb": &"groudon",
	&"blue_orb": &"kyogre",
}
## The form a Primal Reversion gives, as the reference's.
const PRIMAL_FORM := 1

## The species that take their own form back as they leave the field
## (Meloetta, turned by Relic Song; Morpeko, by Hunger Switch; Cramorant, by
## Gulp Missile), as the reference's.
const BACK_ON_LEAVING: Array[StringName] = [&"meloetta", &"morpeko", &"cramorant"]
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


## `battler`, coming in alive holding its orb (`PRIMAL_ORBS`, the item
## working) and of its species, not primal yet: its Primal Reversion, as
## the reference's. Its primal form (`PRIMAL_FORM`) and that form's first
## ability, kept as it leaves, then the screen told and "{pokemon}'s Primal
## Reversion! It reverted to its primal form!" (19:1241). Nothing if its
## species has no such form.
static func primal_reversion(battle: WgBattle, battler: WgBattler) -> void:
	var species: StringName = PRIMAL_ORBS.get(battler.active_item(battle), &"")
	if species.is_empty() or battler.pokemon.species != species:
		return
	if battler.form == PRIMAL_FORM or not battler.is_alive():
		return
	var found := battler.pokemon.species_data()
	var data := found.find_form(PRIMAL_FORM) if found != null else null
	if data == null:
		return
	if not data.abilities.is_empty():
		battler.ability = data.abilities[0]
		battler.own_ability = data.abilities[0]
	change(battle, battler, PRIMAL_FORM, "wg.battle.primal_reversion")


## True if `battler`, of a species of `PRIMAL_ORBS`, is in its primal
## form (`PRIMAL_FORM`).
static func is_primal(battler: WgBattler) -> bool:
	return battler.pokemon.species in PRIMAL_ORBS.values() and battler.form == PRIMAL_FORM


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
## `BACK_ON_LEAVING`, silently: it is no longer seen. Fainted after a
## Primal Reversion, its own form and ability back, as the reference's;
## switched out, it stays primal.
static func left_field(battler: WgBattler) -> void:
	if not battler.is_alive() and is_primal(battler):
		battler.change_form(battler.pokemon.form)
		battler.ability = battler.pokemon.ability
		battler.own_ability = battler.pokemon.ability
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


## `battler`, just frozen, of a species whose other forms go frozen
## (`WgTemporaryForms.BY_DAY`: Shaymin), in another form: its Pokémon takes
## its first form back, and the battler, not transformed, shows it,
## "{pokemon} changed Forme!" said (22:157), as the reference's.
static func frozen(battle: WgBattle, battler: WgBattler) -> void:
	if not WgTemporaryForms.BY_DAY.has(battler.pokemon.species) or battler.form == 0:
		return
	WgTemporaryForms.back(battler.pokemon)
	if not battler.is_transformed():
		change(battle, battler, 0, "wg.battle.changed_form")


## As a battle ends, after its HP and statuses are written back, each of
## the player's own Pokémon is settled (`WgTemporaryForms.settle()`): a
## Shaymin fainted or frozen in Sky Forme is Land again.
static func settle(battle: WgBattle) -> void:
	for battler: WgBattler in battle.sides[0]:
		if battler.trainer_index == 0:
			WgTemporaryForms.settle(battler.pokemon)
