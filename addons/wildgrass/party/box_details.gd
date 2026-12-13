## The PC's details panel (feature 37), the reference's box summary: the
## Pokémon under the box screen's cursor, in the box, all at once. Its
## front picture, number, species, name, gender, level, types, marks (shiny,
## Pokérus or cured), nature, ability and item; an egg shows its picture
## and its name only; an empty place, nothing. The box screen shows it and
## hides it (`WgBoxesScreen.details`, `show_panel()`); a look may slide it
## or cycle its last lines (`_show_details()`). Its front picture is read in Godot's threads
## and shown once read.
class_name WgBoxDetails
extends Panel

@export_group("Nodes")
## The `TextureRect` of its front picture.
@export var picture: NodePath = ^"Picture"
## The `Label`s, each filled with what it is named after.
@export var number: NodePath = ^"Number"
@export var species: NodePath = ^"Species"
@export var given_name: NodePath = ^"Name"
@export var gender: NodePath = ^"Gender"
@export var level: NodePath = ^"Level"
@export var types: NodePath = ^"Types"
@export var marks: NodePath = ^"Marks"
@export var nature: NodePath = ^"Nature"
@export var ability: NodePath = ^"Ability"
@export var item: NodePath = ^"Item"

@export_group("Texts")
## The words it shows, by what they say: the summary screen's.
@export var texts_used: Dictionary[String, String] = {
	"dex_number": "wg.summary.dex_number",
	"level": "wg.summary.level",
	"shiny": "wg.summary.shiny",
	"pokerus": "wg.summary.pokerus",
	"cured": "wg.summary.cured",
	"male": "wg.party.male",
	"female": "wg.party.female",
}

## The services it reads names from (the screen's).
var services: WgServices
## The Pokémon shown; null: none.
var pokemon: WgPokemon


## Shows `shown` (null: nothing), as it is now.
func show_pokemon(shown: WgPokemon) -> void:
	pokemon = shown
	_show_details()


func _ready() -> void:
	set_process(false)


## Shows the panel or hides it (the box screen's `details` key): at once;
## a look may slide it.
func show_panel(shown: bool) -> void:
	visible = shown


## Its front picture, once Godot's threads have read it.
func _process(_delta: float) -> void:
	_show_front()


## Fills its nodes with `pokemon`. A look overrides it to show its own way.
func _show_details() -> void:
	_show_front()
	var all := pokemon != null and not pokemon.is_egg()
	var found := pokemon.species_data() if pokemon != null else null
	_put(given_name, _label(pokemon.display_name()) if pokemon != null else "")
	_put(species, _label(_species_name()) if pokemon != null else "")
	_put(number, "%s %03d" % [_word("dex_number"), found.number] if all and found != null else "")
	_put(level, "%s %d" % [_word("level"), pokemon.level] if all else "")
	_put(gender, _gender() if all else "")
	_put(types, " / ".join(_type_names()) if all else "")
	_put(marks, "  ".join(_marks()) if all else "")
	var found_nature := pokemon.nature_data() if all else null
	_put(nature, _label(found_nature.name) if found_nature != null else "")
	var found_ability := _ability() if all else null
	_put(ability, _label(found_ability.name) if found_ability != null else "")
	var held := _item() if all else null
	_put(item, _label(held.name) if held != null else "")


## Shows `pokemon`'s front picture. One not read yet is asked of Godot's
## threads (`Wildgrass.boxes.fetch`) and shown once read: reading it at
## once held a frame 3 to 19 ms.
func _show_front() -> void:
	var shown := get_node_or_null(picture) as TextureRect
	if pokemon != null and services != null and services.boxes != null:
		pokemon.fetch_picture(&"front", services.boxes.fetch)
	var waiting := pokemon != null and pokemon.is_fetching_picture(&"front")
	set_process(waiting)
	if shown != null:
		shown.texture = pokemon.picture(&"front") if pokemon != null and not waiting else null


## Its species' name, a label; an egg's says egg, never what hatches.
func _species_name() -> String:
	if pokemon.is_egg():
		return "wg.pokemon.egg"
	var found := pokemon.species_data()
	return found.name if found != null else String(pokemon.species)


func _ability() -> WgAbility:
	if services == null or services.abilities == null or pokemon.ability.is_empty():
		return null
	return services.abilities.find(pokemon.ability)


func _item() -> WgItem:
	if services == null or services.items == null or pokemon.held_item.is_empty():
		return null
	return services.items.item(pokemon.held_item)


func _gender() -> String:
	var config: Resource = (
		services.config.get_config(&"summary")
		if services != null and services.config != null
		else null
	)
	if (
		config is WgSummaryConfig
		and String(pokemon.species) in (config as WgSummaryConfig).gender_in_name
	):
		return ""
	match pokemon.gender:
		WgPokemon.Gender.MALE:
			return _word("male")
		WgPokemon.Gender.FEMALE:
			return _word("female")
	return ""


func _type_names() -> Array[String]:
	var names: Array[String] = []
	var form := pokemon.form_data()
	if form == null:
		return names
	for id in form.types:
		var type: WgType = (
			services.types.find(id) if services != null and services.types != null else null
		)
		names.append(_label(type.name) if type != null else String(id))
	return names


func _marks() -> Array[String]:
	var found: Array[String] = []
	if pokemon.is_shiny():
		found.append(_word("shiny"))
	if pokemon.pokerus > 0:
		found.append(_word("pokerus") if pokemon.pokerus & 0x0F > 0 else _word("cured"))
	return found


func _word(key: String) -> String:
	return _label(texts_used.get(key, key))


func _label(text: String) -> String:
	return services.texts.label(text) if services != null and services.texts != null else text


func _put(path: NodePath, text: String) -> void:
	var node := get_node_or_null(path) as Label
	if node != null:
		node.text = text
