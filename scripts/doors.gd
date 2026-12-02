extends Node

# the gates as doors, on levels that have them painted in shut (doors.png on
# the floor layer). a door swings open while anyone's in the doorway or right
# by it, so you can see where the next one's coming in.
# it keeps going while the level's paused or scrolling, so they open for you
# on your way in and out too

const SOURCE = 6
# each gate's door, and which way is outside
const GATES = [
	[[Vector2i(16, 2), Vector2i(17, 2), Vector2i(18, 2)], Vector2i.UP],
	[[Vector2i(16, 18), Vector2i(17, 18), Vector2i(18, 18)], Vector2i.DOWN],
	[[Vector2i(9, 9), Vector2i(9, 10), Vector2i(9, 11)], Vector2i.LEFT],
	[[Vector2i(25, 9), Vector2i(25, 10), Vector2i(25, 11)], Vector2i.RIGHT],
]

var level
# each door: its cells with their shut tiles, where someone has to be to open
# it (two tiles outside to one inside), and whether it's open
var doors = []

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	var tiles = level.get_node("floor")
	for gate in GATES:
		if tiles.get_cell_source_id(gate[0][0]) != SOURCE:
			continue
		var shut = {}
		var near = []
		for cell in gate[0]:
			shut[cell] = tiles.get_cell_atlas_coords(cell)
			for step in [-1, 0, 1, 2]:
				near.append(cell + gate[1] * step)
		doors.append({"shut": shut, "near": near, "open": false})

func _process(_delta):
	var people = [level.get_node("Player")]
	people.append_array(get_tree().get_nodes_in_group("enemies"))
	people.append_array(get_tree().get_nodes_in_group("cats"))
	people.append_array(get_tree().get_nodes_in_group("dealer"))
	for door in doors:
		var open = people.any(func(body): return level.cell_at(body.global_position) in door.near)
		if open != door.open:
			door.open = open
			for cell in door.shut:
				var tile = door.shut[cell]
				if open:
					tile = open_tile(tile)
				level.get_node("floor").set_cell(cell, SOURCE, tile)

# in doors.png the open door is under the shut one for the top and bottom
# gates, and right of it for the side ones
func open_tile(shut):
	if shut.x < 3:
		return shut + Vector2i(0, 1)
	return shut + Vector2i(1, 0)
