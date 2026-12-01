extends RefCounted
class_name TillCalc
## The cash register's sums (for fidgeting: they touch nothing in the shop). Worked as a desk adding machine is: each operator settles
## the one before it, from left to right. Keys: "0".."9", "00", "dot", "add", "sub", "mul", "div", "eq", "clear", "back".

const DIGITS := 8                          ## what can be typed into the window
const LIMIT := 99999999.0                  ## a result past this doesn't fit: "Error"

var active := false                        ## a sum is in the window (otherwise the register shows the money in the till)
var entry := ""                            ## the number being typed
var total := 0.0                           ## the sum so far
var pending := ""                          ## the operator waiting for its second number
var error := false
var _shown := 0.0                          ## the number in the window while nothing is being typed

func clear() -> void:
	active = false
	entry = ""
	total = 0.0
	pending = ""
	error = false
	_shown = 0.0

## What the window reads while a sum is on.
func text() -> String:
	if error:
		return "Error"
	return entry if entry != "" else number(_shown)

## A number as the window writes it: no more places than it needs, four at most.
static func number(v: float) -> String:
	var s := "%.4f" % v
	s = s.rstrip("0").rstrip(".")
	return "0" if s in ["", "-0"] else s

func press(key: String) -> void:
	if key == "clear":
		clear()
		active = true
		return
	if error:
		clear()
	active = true
	if key.is_valid_int() or key == "dot":
		_type("." if key == "dot" else key)
	elif key == "back":
		entry = entry.left(-1)
		if entry == "":
			_shown = 0.0
	elif key in ["add", "sub", "mul", "div"]:
		if entry != "" or pending == "":
			_settle()
		pending = key
	elif key == "eq":
		_settle()
		pending = ""

func _type(c: String) -> void:
	if pending == "" and entry == "":
		total = 0.0                                          ## a new number after "=" starts a new sum
	if c == ".":
		if not "." in entry:
			entry = (entry if entry != "" else "0") + "."
		return
	for d in c:                                              ## ("00" is two noughts)
		if entry == "0":
			entry = d
		elif entry.replace(".", "").length() < DIGITS:
			entry += d

## Works the waiting operator with the number typed (or takes that number as the start of the sum).
func _settle() -> void:
	var v := entry.to_float() if entry != "" else (total if pending != "" else _shown)
	if entry == "" and pending != "":
		v = _shown                                           ## "2 + =" adds the number in the window again
	match pending:
		"add": total += v
		"sub": total -= v
		"mul": total *= v
		"div":
			if v == 0.0:
				error = true
				total = 0.0
			else:
				total /= v
		_: total = v
	entry = ""
	if absf(total) > LIMIT:
		error = true
		total = 0.0
	_shown = total
