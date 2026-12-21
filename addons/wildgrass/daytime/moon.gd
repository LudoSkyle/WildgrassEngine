## The moon as the reference reckons it: the day of its cycle on a date,
## from the Julian day, and the phase that day shows. The day of the game's
## moon: `Wildgrass.daytime.moon_day()`.
class_name WgMoon
extends RefCounted

## The phases, as the reference names them, from their first day of the
## cycle: the new moon on days 0 and 29.
const PHASES: Array[Array] = [
	[1, &"waxing_crescent"],
	[7, &"first_quarter"],
	[10, &"waxing_gibbous"],
	[13, &"full_moon"],
	[17, &"waning_gibbous"],
	[21, &"last_quarter"],
	[25, &"waning_crescent"],
	[29, &"new_moon"],
]
## The reference's lunar cycle, in days, and the Julian day of a new moon.
const SYNODIC_MONTH := 29.530588853
const NEW_MOON := 2451550.1


## The phase on day `day` of the cycle, as `PHASES` names it.
static func phase(day: int) -> StringName:
	var named: StringName = &"new_moon"
	for each: Array in PHASES:
		if day >= int(each[0]):
			named = each[1]
	return named


## The day of the cycle on `date` (`year`, `month`, `day`), 0 to 29: its
## Julian day from a new moon, modulo the cycle.
static func day_of(date: Dictionary) -> int:
	var cycle := fposmod((julian_day(date) - NEW_MOON) / SYNODIC_MONTH, 1.0)
	return int(cycle * SYNODIC_MONTH) % 30


## The Julian day of `date` (`year`, `month`, `day`), as the reference
## reckons it.
static func julian_day(date: Dictionary) -> int:
	var month := int(date["month"])
	var year := int(date["year"]) - int((12 - month) / 10.0)
	month = (month + 9) % 12
	var day := int(365.25 * (year + 4712)) + int(30.6 * month + 0.5) + int(date["day"]) + 59
	if day > 2299160:
		day -= int((year / 100.0 + 49.0) * 0.75) - 38
	return day
