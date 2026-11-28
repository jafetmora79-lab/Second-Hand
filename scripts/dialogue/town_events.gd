extends RefCounted
class_name TownEvents
## What is happening in Pinecrest, day by day: the weather and the town's events, the same for every caller so nobody contradicts anyone.
## The calendar is fixed by the game's seed (a run is reproducible), shifting a day or two between seeds so no two winters are the same.
## Events feed what people say, and a few of them nudge the shop's day (a storm keeps a caller home, the festival brings Jo in to buy for it).
## Some events are triggered by what has happened rather than the calendar: "fake_rumors" once two copies have been exposed in town.
##
## Weeks (from the design): 1, days 1-7, the new shopkeeper; 2, days 8-14, a difficult winter; 3, days 15-21, a place in the community.
## Past day 21 the calendar keeps turning: the last events wind down and ordinary winter weather carries on, nothing restarts.

## id: [first day, last day, how far the seed may shift it (days)]
const CALENDAR := {
	"estate_sale": [3, 5, 1],          ## the Harlan estate pieces sold off down by the old railway station
	"lodge_prep": [8, 14, 0],          ## the lodge getting ready for its winter guests
	"snowstorm": [9, 11, 1],           ## the big storm of the winter
	"pass_closed": [9, 14, 1],         ## the railway pass shut by the snow: no trains, no deliveries, nobody leaves
	"abandoned_cabin": [10, 99, 1],    ## an old cabin up the north road found broken into
	"power_outage": [12, 12, 1],       ## the lines come down for a night
	"family_moving": [13, 16, 1],      ## the Lindgren family selling up and moving down the valley
	"lodge_open": [15, 99, 0],         ## the lodge open for the season
	"mine_reopening": [16, 99, 1],     ## the old Copper Creek mine taking men on again
	"winter_festival": [18, 20, 0],    ## Pinecrest's winter festival on the green
}

## Plain names, for anything that lists them.
const NAMES := {
	"estate_sale": "the Harlan estate sale", "lodge_prep": "the lodge getting ready for guests", "snowstorm": "the big storm",
	"pass_closed": "the railway pass closed", "abandoned_cabin": "a cabin broken into up the north road", "power_outage": "a power cut",
	"family_moving": "the Lindgrens moving away", "lodge_open": "the lodge open for the season", "mine_reopening": "the old mine reopening",
	"winter_festival": "the winter festival", "fake_rumors": "talk of fake antiques going round",
}

var seed := 0
var days := {}                         ## event id -> [first, last] for this run


func _init(game_seed: int = 0) -> void:
	seed = game_seed
	var r := RandomNumberGenerator.new()
	r.seed = hash("town-events-%d" % game_seed)        ## its own dice: the shop's economy never feels these draws
	for id: String in CALENDAR.keys():
		var c: Array = CALENDAR[id]
		var shift := r.randi_range(-int(c[2]), int(c[2]))
		days[id] = [maxi(2, int(c[0]) + shift), int(c[1]) + shift if int(c[1]) < 99 else 9999]
	# the pass closes when the storm hits and stays shut a few days after; the outage comes in the storm's wake
	var storm: Array = days["snowstorm"]
	days["pass_closed"] = [storm[0], storm[1] + 3]
	days["power_outage"] = [storm[1] + 1, storm[1] + 1]


## The events going on today. `town` adds the ones that come from what has happened.
func active(day: int, town: Dictionary = {}) -> Array:
	var out: Array = []
	for id: String in days.keys():
		var d: Array = days[id]
		if day >= int(d[0]) and day <= int(d[1]):
			out.append(id)
	if int(town.get("fakes_exposed", 0)) >= 2:
		out.append("fake_rumors")
	return out


func is_on(id: String, day: int, town: Dictionary = {}) -> bool:
	return id in active(day, town)


## True once an event has started (it may be over): people can talk about it in the past tense, never before it happens.
func has_happened(id: String, day: int, town: Dictionary = {}) -> bool:
	if id == "fake_rumors":
		return int(town.get("fakes_exposed", 0)) >= 2
	return days.has(id) and day >= int((days[id] as Array)[0])


## Today's weather: "storm" in the storm, otherwise "snow" or "clear", the same for everyone all day.
func weather(day: int) -> String:
	if is_on("snowstorm", day):
		return "storm"
	var r := RandomNumberGenerator.new()
	r.seed = hash("weather-%d-%d" % [seed, day])
	return "snow" if r.randf() < 0.45 else "clear"


## Which week of the winter it is (1, 2, 3, then 4 and on).
static func week(day: int) -> int:
	return (day - 1) / 7 + 1
