## A Studio project's ribbons (feature 26): the reference's list, in its
## order, each named by its line of Studio's ribbon names, descriptions and
## titles (an empty title line: no title), its picture
## `graphics/interface/ribbons/<id>_ribbon.png`. A source of the ribbons
## service.
extends RefCounted

const _Paths := preload("res://addons/wildgrass/core/paths/paths.gd")

const NAME_TEXTS := 100075
const DESCRIPTION_TEXTS := 100076
const TITLE_TEXTS := 100077
const PICTURES := "interface/ribbons/"
## The reference's ribbons, in the order of their texts' lines.
const IDS: Array[StringName] = [
	&"kalos_champion",
	&"champion",
	&"sinnoh_champion",
	&"best_friends",
	&"training",
	&"skillful_battler",
	&"expert_battler",
	&"effort",
	&"alert",
	&"shock",
	&"downcast",
	&"careless",
	&"relax",
	&"snooze",
	&"smile",
	&"gorgeous",
	&"royal",
	&"gorgeous_royal",
	&"artist",
	&"footprint",
	&"record",
	&"legend",
	&"country",
	&"national",
	&"earth",
	&"world",
	&"classic",
	&"premier",
	&"event",
	&"birthday",
	&"special",
	&"souvenir",
	&"wishing",
	&"battle_champion",
	&"regional_champion",
	&"national_champion",
	&"world_champion",
	&"contest_memory",
	&"battle_memory",
	&"hoenn_champion",
	&"contest_star",
	&"coolness_master",
	&"beauty_master",
	&"cuteness_master",
	&"cleverness_master",
	&"toughness_master",
	&"alola_champion",
	&"battle_royal_master",
	&"battle_tree_great",
	&"battle_tree_master",
	&"galar_champion",
	&"paldea_champion",
	&"cool_normal_hoenn",
	&"cool_super_hoenn",
	&"cool_hyper_hoenn",
	&"cool_master_hoenn",
	&"beauty_normal_hoenn",
	&"beauty_super_hoenn",
	&"beauty_hyper_hoenn",
	&"beauty_master_hoenn",
	&"cute_normal_hoenn",
	&"cute_super_hoenn",
	&"cute_hyper_hoenn",
	&"cute_master_hoenn",
	&"smart_normal_hoenn",
	&"smart_super_hoenn",
	&"smart_hyper_hoenn",
	&"smart_master_hoenn",
	&"tough_normal_hoenn",
	&"tough_super_hoenn",
	&"tough_hyper_hoenn",
	&"tough_master_hoenn",
	&"cool_normal_sinnoh",
	&"cool_great_sinnoh",
	&"cool_ultra_sinnoh",
	&"cool_master_sinnoh",
	&"beauty_normal_sinnoh",
	&"beauty_great_sinnoh",
	&"beauty_ultra_sinnoh",
	&"beauty_master_sinnoh",
	&"cute_normal_sinnoh",
	&"cute_great_sinnoh",
	&"cute_ultra_sinnoh",
	&"cute_master_sinnoh",
	&"smart_normal_sinnoh",
	&"smart_great_sinnoh",
	&"smart_ultra_sinnoh",
	&"smart_master_sinnoh",
	&"tough_normal_sinnoh",
	&"tough_great_sinnoh",
	&"tough_ultra_sinnoh",
	&"tough_master_sinnoh",
	&"twinkling_star",
	&"contest_memory_gold",
	&"winning",
	&"victory",
	&"ability",
	&"great_ability",
	&"double_ability",
	&"multi_ability",
	&"pair_ability",
	&"world_ability",
	&"tower_master",
	&"battle_memory_gold",
	&"master_rank",
	&"hisui",
	&"once_in_a_lifetime",
]

var _paths: _Paths
## True if a line of Studio's texts says something: `func(file, line)`.
var _has_words: Callable


func _init(paths: _Paths, has_words := Callable()) -> void:
	_paths = paths
	_has_words = has_words


## The ribbon `id`; null if the reference has none of that id.
func read(id: StringName) -> WgRibbon:
	var number := IDS.find(id)
	if number < 0:
		return null
	var ribbon := WgRibbon.new()
	ribbon.id = id
	ribbon.number = number
	ribbon.name = "{text:%d:%d}" % [NAME_TEXTS, number]
	ribbon.description = "{text:%d:%d}" % [DESCRIPTION_TEXTS, number]
	if not _has_words.is_valid() or bool(_has_words.call(TITLE_TEXTS, number)):
		ribbon.title = "{text:%d:%d}" % [TITLE_TEXTS, number]
	ribbon.picture_path = _paths.resolve(&"graphics", PICTURES + "%s_ribbon.png" % id)
	return ribbon


func ids() -> Array[StringName]:
	return IDS.duplicate()
