extends RefCounted
class_name Visits
## When callers come, how long they wait on the step, and whether the shop is open to them: the one place all of that is decided.
##
## There is one countdown to the next caller. It runs only while nobody is being seen to (main.gd state "idle"), starts afresh when an
## encounter is wholly over (they're back up the lane), and is never stacked: so there is only ever one caller, and the time between
## them is time you can work in. The day's callers themselves (who, and in what order) are main.gd's queue.
##
## Hours: "open"; "paused" (closed for a while: the countdown still runs, and whoever would have come finds the door shut and is lost
## to the day, so closing costs trade); "closed" (for the day: nobody else comes, the bench is yours, and the day ends when you say so).

## Seconds, [least, most]. Starting balance figures (docs/SHOP_EXPANSION.md): change them here.
const PACE := {
	"first": [3.0, 8.0] ,       ## from opening to the first ring
	## from one caller wholly gone to the next ring, by the best equipment delivered: the less there is to do at the bench, the sooner
	"gap": {"idle": [4.0, 8.0], "none": [4.0, 8.0], "cleaning": [15.0, 25.0], "mechanical": [22.0, 35.0], "advanced": [30.0, 45.0], "precision": [40.0, 60.0]},
	"idle": "idle",              ## ...and with equipment but nothing at the bench to use it on, this tier's gap
	"quiet": [60.0, 90.0],       ## ...now and then, a quiet spell instead (only in a fully equipped shop with work waiting)
	"quiet_chance": 0.15,
	"wait": [45.0, 60.0],        ## how long a caller waits on the step before giving up
	"resume": 40.0,              ## taking a job back up: at least this long before the next ring
	"tutorial": 4.0,             ## the guided first caller doesn't keep you waiting
}
const HOURS := ["open", "paused", "closed"]

var scale := 1.0                 ## tests shorten every wait by this (never the game)
var hours := "open"
var next_in := -1.0              ## seconds to the next ring (-1: none counting)
var wait_left := -1.0            ## seconds the caller on the step will still wait (-1: nobody waiting)
var tier := "precision"           ## which "gap" applies (main.gd sets it before each countdown)
var dice := RandomNumberGenerator.new()   ## its own, so the day's callers and goods don't change with the pacing

func _init(seed_value: int = 0) -> void:
	dice.seed = seed_value + 4211

func _between(key: String) -> float:
	var r: Array = PACE["gap"][tier] if key == "gap" else PACE[key]
	return dice.randf_range(float(r[0]), float(r[1])) * scale

## A new day: the door open, the first caller on the way.
func open_day(tutorial: bool) -> void:
	hours = "open"
	wait_left = -1.0
	next_in = float(PACE["tutorial"]) * scale if tutorial else _between("first")

## An encounter is over: the next countdown (none if nobody else is coming).
func schedule(more: bool) -> void:
	wait_left = -1.0
	if not more or hours == "closed":
		next_in = -1.0
		return
	var quiet := dice.randf() < float(PACE["quiet_chance"]) and tier == "precision"
	next_in = _between("quiet") if quiet else _between("gap")

## Nothing left to do at the bench (the last job finished while the next caller was still far off): they come sooner, as soon as a
## shop with no work would have them. Never later than already set.
func hurry() -> void:
	if next_in < 0.0 or tier == String(PACE["idle"]):
		return
	tier = String(PACE["idle"])
	next_in = minf(next_in, _between("gap"))

## They've rung: how long they'll wait.
func ring() -> void:
	next_in = -1.0
	wait_left = _between("wait")

## They've been answered (let in, sent off) or have given up.
func answered() -> void:
	wait_left = -1.0

## A job taken back up at the bench: a little peace first.
func resumed() -> void:
	if next_in >= 0.0:
		next_in = maxf(next_in, float(PACE["resume"]) * scale)

## True once, when the countdown to the next ring runs out.
func tick_next(delta: float) -> bool:
	if next_in < 0.0 or hours == "closed":
		return false
	next_in -= delta
	if next_in > 0.0:
		return false
	next_in = -1.0
	return true

## True once, when the caller on the step gives up.
func tick_wait(delta: float) -> bool:
	if wait_left < 0.0:
		return false
	wait_left -= delta
	if wait_left > 0.0:
		return false
	wait_left = -1.0
	return true
