## The engine's abilities and held items in battle (feature 33, step 6),
## registered with the battles service by symbol. One not here does
## nothing in battle, as the reference's.
extends RefCounted

const _WeatherSetter := preload("res://addons/wildgrass/battle/abilities/weather_setter.gd")
const _PowerOfAlchemy := preload("res://addons/wildgrass/battle/abilities/power_of_alchemy.gd")
const _AirLock := preload("res://addons/wildgrass/battle/abilities/air_lock.gd")
const _MoldBreaker := preload("res://addons/wildgrass/battle/abilities/mold_breaker.gd")
const _TypeBoost := preload("res://addons/wildgrass/battle/abilities/type_boost.gd")
const _Presence := preload("res://addons/wildgrass/battle/abilities/presence.gd")
const _SilentFactor := preload("res://addons/wildgrass/battle/abilities/silent_factor.gd")
const _TypeChanging := preload("res://addons/wildgrass/battle/abilities/type_changing.gd")
const _Odds := preload("res://addons/wildgrass/battle/abilities/odds.gd")
const _WeatherSpeed := preload("res://addons/wildgrass/battle/abilities/weather_speed.gd")
const _TypeAbsorb := preload("res://addons/wildgrass/battle/abilities/type_absorb.gd")
const _ShedSkin := preload("res://addons/wildgrass/battle/abilities/shed_skin.gd")
const _StatusGuard := preload("res://addons/wildgrass/battle/abilities/status_guard.gd")
const _SapSipper := preload("res://addons/wildgrass/battle/abilities/sap_sipper.gd")
const _Armor := preload("res://addons/wildgrass/battle/abilities/armor.gd")
const _Moxie := preload("res://addons/wildgrass/battle/abilities/moxie.gd")
const _RainDish := preload("res://addons/wildgrass/battle/abilities/rain_dish.gd")
const _KeenEye := preload("res://addons/wildgrass/battle/abilities/keen_eye.gd")
const _SandVeil := preload("res://addons/wildgrass/battle/abilities/sand_veil.gd")
const _StatusImmunity := preload("res://addons/wildgrass/battle/abilities/status_immunity.gd")
const _StatBoost := preload("res://addons/wildgrass/battle/abilities/stat_boost.gd")
const _PowerFactor := preload("res://addons/wildgrass/battle/abilities/power_factor.gd")
const _FlagGuard := preload("res://addons/wildgrass/battle/abilities/flag_guard.gd")
const _PoisonPoint := preload("res://addons/wildgrass/battle/abilities/poison_point.gd")
const _BlowStage := preload("res://addons/wildgrass/battle/abilities/blow_stage.gd")
const _RoughSkin := preload("res://addons/wildgrass/battle/abilities/rough_skin.gd")
const _ItemThief := preload("res://addons/wildgrass/battle/abilities/item_thief.gd")
const _DamageFactor := preload("res://addons/wildgrass/battle/abilities/damage_factor.gd")
const _PlusMinus := preload("res://addons/wildgrass/battle/abilities/plus_minus.gd")
const _EmergencyExit := preload("res://addons/wildgrass/battle/abilities/emergency_exit.gd")
const _Aura := preload("res://addons/wildgrass/battle/abilities/aura.gd")
const _PrimalWeather := preload("res://addons/wildgrass/battle/abilities/primal_weather.gd")
const _QueenlyMajesty := preload("res://addons/wildgrass/battle/abilities/queenly_majesty.gd")
const _ClearBody := preload("res://addons/wildgrass/battle/abilities/clear_body.gd")
const _Defiant := preload("res://addons/wildgrass/battle/abilities/defiant.gd")
const _ShadowTag := preload("res://addons/wildgrass/battle/abilities/shadow_tag.gd")
const _Surge := preload("res://addons/wildgrass/battle/abilities/surge.gd")
const _HealingBerry := preload("res://addons/wildgrass/battle/items/healing_berry.gd")
const _CureBerry := preload("res://addons/wildgrass/battle/items/cure_berry.gd")
const _ChoiceItem := preload("res://addons/wildgrass/battle/items/choice_item.gd")
const _TypePower := preload("res://addons/wildgrass/battle/items/type_power.gd")
const _Schooling := preload("res://addons/wildgrass/battle/abilities/schooling.gd")
const _WeatherForm := preload("res://addons/wildgrass/battle/abilities/weather_form.gd")

## The abilities' effects (`WgAbilityEffect`), by ability.
const ABILITIES: Dictionary[StringName, GDScript] = {
	&"intimidate": preload("res://addons/wildgrass/battle/abilities/intimidate.gd"),
	&"defeatist": _SilentFactor,
	&"rivalry": _SilentFactor,
	&"slow_start": _SilentFactor,
	&"wonder_skin": _SilentFactor,
	&"merciless": _SilentFactor,
	&"drizzle": _WeatherSetter,
	&"drought": _WeatherSetter,
	&"sand_stream": _WeatherSetter,
	&"snow_warning": _WeatherSetter,
	&"air_lock": _AirLock,
	&"cloud_nine": _AirLock,
	&"mold_breaker": _MoldBreaker,
	&"teravolt": _MoldBreaker,
	&"turboblaze": _MoldBreaker,
	&"anticipation": preload("res://addons/wildgrass/battle/abilities/anticipation.gd"),
	&"download": _Presence,
	&"forewarn": _Presence,
	&"pressure": _Presence,
	&"frisk": preload("res://addons/wildgrass/battle/abilities/frisk.gd"),
	&"unnerve": preload("res://addons/wildgrass/battle/abilities/unnerve.gd"),
	&"as_one": preload("res://addons/wildgrass/battle/abilities/as_one.gd"),
	&"regenerator": preload("res://addons/wildgrass/battle/abilities/regenerator.gd"),
	&"shed_skin": _ShedSkin,
	&"hydration": _ShedSkin,
	&"rain_dish": _RainDish,
	&"speed_boost": preload("res://addons/wildgrass/battle/abilities/speed_boost.gd"),
	&"solar_power": preload("res://addons/wildgrass/battle/abilities/solar_power.gd"),
	&"blaze": _TypeBoost,
	&"overgrow": _TypeBoost,
	&"torrent": _TypeBoost,
	&"swarm": _TypeBoost,
	&"steelworker": _TypeBoost,
	&"iron_fist": preload("res://addons/wildgrass/battle/abilities/iron_fist.gd"),
	&"sand_force": preload("res://addons/wildgrass/battle/abilities/sand_force.gd"),
	&"thick_fat": preload("res://addons/wildgrass/battle/abilities/thick_fat.gd"),
	&"swift_swim": _WeatherSpeed,
	&"chlorophyll": _WeatherSpeed,
	&"guts": preload("res://addons/wildgrass/battle/abilities/guts.gd"),
	&"marvel_scale": preload("res://addons/wildgrass/battle/abilities/marvel_scale.gd"),
	&"water_absorb": _TypeAbsorb,
	&"volt_absorb": _TypeAbsorb,
	&"sap_sipper": _SapSipper,
	&"clear_body": _ClearBody,
	&"shield_dust": preload("res://addons/wildgrass/battle/abilities/shield_dust.gd"),
	&"inner_focus": _StatusGuard,
	&"own_tempo": _StatusGuard,
	&"leaf_guard": _StatusGuard,
	&"sweet_veil": _StatusGuard,
	&"hustle": preload("res://addons/wildgrass/battle/abilities/hustle.gd"),
	&"sand_veil": _SandVeil,
	&"keen_eye": _KeenEye,
	&"shell_armor": _Armor,
	&"battle_armor": _Armor,
	&"gale_wings": preload("res://addons/wildgrass/battle/abilities/gale_wings.gd"),
	&"run_away": preload("res://addons/wildgrass/battle/abilities/run_away.gd"),
	&"levitate": preload("res://addons/wildgrass/battle/abilities/levitate.gd"),
	&"sturdy": preload("res://addons/wildgrass/battle/abilities/sturdy.gd"),
	&"oblivious": preload("res://addons/wildgrass/battle/abilities/oblivious.gd"),
	&"aroma_veil": preload("res://addons/wildgrass/battle/abilities/aroma_veil.gd"),
	&"cheek_pouch": preload("res://addons/wildgrass/battle/abilities/cheek_pouch.gd"),
	&"liquid_ooze": preload("res://addons/wildgrass/battle/abilities/liquid_ooze.gd"),
	&"rough_skin": _RoughSkin,
	&"iron_barbs": _RoughSkin,
	&"water_veil": preload("res://addons/wildgrass/battle/abilities/water_veil.gd"),
	&"storm_drain": _SapSipper,
	&"dry_skin": preload("res://addons/wildgrass/battle/abilities/dry_skin.gd"),
	&"effect_spore": preload("res://addons/wildgrass/battle/abilities/effect_spore.gd"),
	&"poison_point": _PoisonPoint,
	&"cursed_body": preload("res://addons/wildgrass/battle/abilities/cursed_body.gd"),
	&"rattled": preload("res://addons/wildgrass/battle/abilities/rattled.gd"),
	&"weak_armor": preload("res://addons/wildgrass/battle/abilities/weak_armor.gd"),
	&"stamina": preload("res://addons/wildgrass/battle/abilities/stamina.gd"),
	&"steadfast": preload("res://addons/wildgrass/battle/abilities/steadfast.gd"),
	&"moxie": _Moxie,
	&"chilling_neigh": _Moxie,
	&"grim_neigh": _Moxie,
	&"schooling": _Schooling,
	&"immunity": _StatusImmunity,
	&"insomnia": _StatusImmunity,
	&"comatose": preload("res://addons/wildgrass/battle/abilities/comatose.gd"),
	&"vital_spirit": _StatusImmunity,
	&"hyper_cutter": _KeenEye,
	&"huge_power": _StatBoost,
	&"pure_power": _StatBoost,
	&"fur_coat": _StatBoost,
	&"flare_boost": _StatBoost,
	&"toxic_boost": _StatBoost,
	&"grass_pelt": _StatBoost,
	&"sand_rush": _WeatherSpeed,
	&"tough_claws": _PowerFactor,
	&"stakeout": _PowerFactor,
	&"heatproof": _PowerFactor,
	&"multiscale": _PowerFactor,
	&"shadow_shield": _PowerFactor,
	&"reckless": _PowerFactor,
	&"fluffy": _PowerFactor,
	&"snow_cloak": _SandVeil,
	&"compound_eyes": preload("res://addons/wildgrass/battle/abilities/compound_eyes.gd"),
	&"tangled_feet": _Odds,
	&"serene_grace": _Odds,
	&"super_luck": _Odds,
	&"simple": preload("res://addons/wildgrass/battle/abilities/simple.gd"),
	&"power_of_alchemy": _PowerOfAlchemy,
	&"receiver": _PowerOfAlchemy,
	&"wonder_guard": preload("res://addons/wildgrass/battle/abilities/wonder_guard.gd"),
	&"prankster": preload("res://addons/wildgrass/battle/abilities/prankster.gd"),
	&"bulletproof": _FlagGuard,
	&"soundproof": _FlagGuard,
	&"overcoat": _FlagGuard,
	&"ice_body": _RainDish,
	&"moody": preload("res://addons/wildgrass/battle/abilities/moody.gd"),
	&"static": _PoisonPoint,
	&"flame_body": _PoisonPoint,
	&"poison_touch": preload("res://addons/wildgrass/battle/abilities/poison_touch.gd"),
	&"gooey": _BlowStage,
	&"water_compaction": _BlowStage,
	&"anger_point": _BlowStage,
	&"synchronize": preload("res://addons/wildgrass/battle/abilities/synchronize.gd"),
	&"strong_jaw": _DamageFactor,
	&"tinted_lens": _DamageFactor,
	&"mega_launcher": _DamageFactor,
	&"neuroforce": _DamageFactor,
	&"filter": _DamageFactor,
	&"solid_rock": _DamageFactor,
	&"prism_armor": _DamageFactor,
	&"technician": _PowerFactor,
	&"water_bubble": preload("res://addons/wildgrass/battle/abilities/water_bubble.gd"),
	&"sheer_force": preload("res://addons/wildgrass/battle/abilities/sheer_force.gd"),
	&"flash_fire": preload("res://addons/wildgrass/battle/abilities/flash_fire.gd"),
	&"contrary": preload("res://addons/wildgrass/battle/abilities/contrary.gd"),
	&"defiant": _Defiant,
	&"arena_trap": preload("res://addons/wildgrass/battle/abilities/arena_trap.gd"),
	&"shadow_tag": _ShadowTag,
	&"pickpocket": _ItemThief,
	&"magician": _ItemThief,
	&"unburden": preload("res://addons/wildgrass/battle/abilities/unburden.gd"),
	&"trace": preload("res://addons/wildgrass/battle/abilities/trace.gd"),
	&"imposter": preload("res://addons/wildgrass/battle/abilities/imposter.gd"),
	&"liquid_voice": preload("res://addons/wildgrass/battle/abilities/liquid_voice.gd"),
	&"aerilate": _TypeChanging,
	&"galvanize": _TypeChanging,
	&"pixilate": _TypeChanging,
	&"refrigerate": _TypeChanging,
	&"normalize": _TypeChanging,
	&"protean": preload("res://addons/wildgrass/battle/abilities/protean.gd"),
	&"battle_bond": preload("res://addons/wildgrass/battle/abilities/battle_bond.gd"),
	&"harvest": preload("res://addons/wildgrass/battle/abilities/harvest.gd"),
	&"symbiosis": preload("res://addons/wildgrass/battle/abilities/symbiosis.gd"),
	&"disguise": preload("res://addons/wildgrass/battle/abilities/disguise.gd"),
	&"stance_change": preload("res://addons/wildgrass/battle/abilities/stance_change.gd"),
	&"telepathy": preload("res://addons/wildgrass/battle/abilities/telepathy.gd"),
	&"plus": _PlusMinus,
	&"minus": _PlusMinus,
	&"emergency_exit": _EmergencyExit,
	&"wimp_out": _EmergencyExit,
	&"dark_aura": _Aura,
	&"fairy_aura": _Aura,
	&"aura_break": _Aura,
	&"victory_star": preload("res://addons/wildgrass/battle/abilities/victory_star.gd"),
	&"battery": preload("res://addons/wildgrass/battle/abilities/battery.gd"),
	&"friend_guard": preload("res://addons/wildgrass/battle/abilities/friend_guard.gd"),
	&"flower_veil": preload("res://addons/wildgrass/battle/abilities/flower_veil.gd"),
	&"queenly_majesty": _QueenlyMajesty,
	&"dazzling": _QueenlyMajesty,
	&"desolate_land": _PrimalWeather,
	&"primordial_sea": _PrimalWeather,
	&"delta_stream": _PrimalWeather,
	&"electric_surge": _Surge,
	&"grassy_surge": _Surge,
	&"misty_surge": _Surge,
	&"psychic_surge": _Surge,
	&"slush_rush": _WeatherSpeed,
	&"surge_surfer": _StatBoost,
	&"quick_feet": _StatBoost,
	&"analytic": preload("res://addons/wildgrass/battle/abilities/analytic.gd"),
	&"parental_bond": preload("res://addons/wildgrass/battle/abilities/parental_bond.gd"),
	&"triage": preload("res://addons/wildgrass/battle/abilities/triage.gd"),
	&"truant": preload("res://addons/wildgrass/battle/abilities/truant.gd"),
	&"magic_bounce": preload("res://addons/wildgrass/battle/abilities/magic_bounce.gd"),
	&"dancer": preload("res://addons/wildgrass/battle/abilities/dancer.gd"),
	&"white_smoke": _ClearBody,
	&"full_metal_body": _ClearBody,
	&"big_pecks": _KeenEye,
	&"competitive": _Defiant,
	&"tangling_hair": _BlowStage,
	&"cute_charm": _PoisonPoint,
	&"magnet_pull": _ShadowTag,
	&"motor_drive": _SapSipper,
	&"lightning_rod": _SapSipper,
	&"limber": _StatusImmunity,
	&"magma_armor": _StatusImmunity,
	&"natural_cure": preload("res://addons/wildgrass/battle/abilities/natural_cure.gd"),
	&"healer": preload("res://addons/wildgrass/battle/abilities/healer.gd"),
	&"bad_dreams": preload("res://addons/wildgrass/battle/abilities/bad_dreams.gd"),
	&"aftermath": preload("res://addons/wildgrass/battle/abilities/aftermath.gd"),
	&"innards_out": preload("res://addons/wildgrass/battle/abilities/innards_out.gd"),
	&"beast_boost": preload("res://addons/wildgrass/battle/abilities/beast_boost.gd"),
	&"soul_heart": preload("res://addons/wildgrass/battle/abilities/soul_heart.gd"),
	&"poison_heal": preload("res://addons/wildgrass/battle/abilities/poison_heal.gd"),
	&"berserk": preload("res://addons/wildgrass/battle/abilities/berserk.gd"),
	&"justified": preload("res://addons/wildgrass/battle/abilities/justified.gd"),
	&"color_change": preload("res://addons/wildgrass/battle/abilities/color_change.gd"),
	&"stench": preload("res://addons/wildgrass/battle/abilities/stench.gd"),
	&"mummy": preload("res://addons/wildgrass/battle/abilities/mummy.gd"),
	&"zen_mode": _Schooling,
	&"shields_down": _Schooling,
	&"power_construct": preload("res://addons/wildgrass/battle/abilities/power_construct.gd"),
	&"forecast": _WeatherForm,
	&"flower_gift": _WeatherForm,
}
## The held items' effects (`WgItemEffect`), by item.
const ITEMS: Dictionary[StringName, GDScript] = {
	&"leftovers": preload("res://addons/wildgrass/battle/items/leftovers.gd"),
	&"life_orb": preload("res://addons/wildgrass/battle/items/life_orb.gd"),
	&"choice_band": _ChoiceItem,
	&"choice_specs": _ChoiceItem,
	&"choice_scarf": _ChoiceItem,
	&"assault_vest": _ChoiceItem,
	&"wide_lens": preload("res://addons/wildgrass/battle/items/wide_lens.gd"),
	&"sea_incense": _TypePower,
	&"sharp_beak": _TypePower,
	&"electric_gem": preload("res://addons/wildgrass/battle/items/gem.gd"),
	&"focus_sash": preload("res://addons/wildgrass/battle/items/focus_sash.gd"),
	&"rocky_helmet": preload("res://addons/wildgrass/battle/items/rocky_helmet.gd"),
	&"safety_goggles": preload("res://addons/wildgrass/battle/items/safety_goggles.gd"),
	&"quick_claw": preload("res://addons/wildgrass/battle/items/quick_claw.gd"),
	&"big_root": preload("res://addons/wildgrass/battle/items/big_root.gd"),
	&"white_herb": preload("res://addons/wildgrass/battle/items/white_herb.gd"),
	&"mental_herb": preload("res://addons/wildgrass/battle/items/mental_herb.gd"),
	&"persim_berry": _CureBerry,
	&"cheri_berry": _CureBerry,
	&"chesto_berry": _CureBerry,
	&"pecha_berry": _CureBerry,
	&"rawst_berry": _CureBerry,
	&"aspear_berry": _CureBerry,
	&"lum_berry": _CureBerry,
	&"leppa_berry": preload("res://addons/wildgrass/battle/items/leppa_berry.gd"),
	&"oran_berry": _HealingBerry,
	&"sitrus_berry": _HealingBerry,
	&"berry_juice": _HealingBerry,
	&"figy_berry": _HealingBerry,
	&"wiki_berry": _HealingBerry,
	&"mago_berry": _HealingBerry,
	&"aguav_berry": _HealingBerry,
	&"iapapa_berry": _HealingBerry,
	&"enigma_berry": preload("res://addons/wildgrass/battle/items/enigma_berry.gd"),
	&"black_sludge": preload("res://addons/wildgrass/battle/items/black_sludge.gd"),
	&"red_card": preload("res://addons/wildgrass/battle/items/red_card.gd"),
	&"eject_button": preload("res://addons/wildgrass/battle/items/eject_button.gd"),
}


static func register(battles: WgBattlesService) -> void:
	for symbol: StringName in ABILITIES:
		battles.register_effect(&"ability", symbol, ABILITIES[symbol])
	for symbol: StringName in ITEMS:
		battles.register_effect(&"item", symbol, ITEMS[symbol])
