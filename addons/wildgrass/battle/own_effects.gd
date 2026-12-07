## The engine's abilities and held items in battle (feature 33, step 6),
## registered with the battles service by symbol. One not here does
## nothing in battle, as the reference's.
extends RefCounted

const _WeatherSetter := preload("res://addons/wildgrass/battle/abilities/weather_setter.gd")
const _AirLock := preload("res://addons/wildgrass/battle/abilities/air_lock.gd")

## The abilities' effects (`WgAbilityEffect`), by ability.
const ABILITIES: Dictionary[StringName, GDScript] = {
	&"intimidate": preload("res://addons/wildgrass/battle/abilities/intimidate.gd"),
	&"drizzle": _WeatherSetter,
	&"drought": _WeatherSetter,
	&"sand_stream": _WeatherSetter,
	&"snow_warning": _WeatherSetter,
	&"air_lock": _AirLock,
	&"cloud_nine": _AirLock,
}
## The held items' effects (`WgItemEffect`), by item.
const ITEMS: Dictionary[StringName, GDScript] = {
	&"leftovers": preload("res://addons/wildgrass/battle/items/leftovers.gd"),
}


static func register(battles: WgBattlesService) -> void:
	for symbol: StringName in ABILITIES:
		battles.register_effect(&"ability", symbol, ABILITIES[symbol])
	for symbol: StringName in ITEMS:
		battles.register_effect(&"item", symbol, ITEMS[symbol])
