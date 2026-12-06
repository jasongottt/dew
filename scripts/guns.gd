extends RefCounted

# the guns. you carry one at a time and start with the revolver, the van and the
# dealer sell the rest. they all fire your own round shot (bullett.tscn).
# each gun only says what's different from the revolver:
#   price   what the van wants for it
#   damage  per shot, or per pellet
#   delay   seconds between shots
#   angles  where each shot goes, in degrees from where you aim
#   wander  each shot's turned a random amount up to this many degrees, either way
#   speed   how fast its shots go
#   reach   how far they go before they're gone, 0 is till they hit something
#   pierce  through every enemy, only a wall stops it
#   bounce  bounces once off the first wall it hits
#   row     its row of frames in player_guns.png, -1 is your own in sheet.png
const REVOLVER = {
	"price": 0,
	"damage": 1,
	"delay": 0.35,
	"angles": [0],
	"wander": 0.0,
	"speed": 350.0,
	"reach": 0.0,
	"pierce": false,
	"bounce": false,
	"row": -1,
}
const GUNS = {
	"revolver": {},
	# one where you aim and one straight behind you
	"akimbo": {"price": 10, "angles": [0, 180], "row": 0},
	"ricochet": {"price": 12, "bounce": true},
	"sawed_off": {"price": 15, "delay": 0.6, "angles": [-30, -15, 0, 15, 30], "reach": 160.0, "row": 1},
	"tommy_gun": {"price": 20, "delay": 0.1, "wander": 8.0, "row": 2},
	"rifle": {"price": 25, "damage": 6, "delay": 0.5, "speed": 900.0, "pierce": true, "row": 3},
}
# the order F10 goes through them in
const ORDER = ["revolver", "akimbo", "ricochet", "sawed_off", "tommy_gun", "rifle"]

static func stats(gun):
	var all = REVOLVER.duplicate()
	all.merge(GUNS[gun], true)
	return all

# its picture in the van and on the HUD. the revolver's is gun.png
static func icon(gun):
	if gun == "revolver":
		return load("res://sprites/items/gun.png")
	return load("res://sprites/items/%s.png" % gun)
