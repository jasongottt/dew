extends Node

const START_LIVES = 3

# the levels in the order you play them. walking out of the last one
# goes back to the first (there's no ending yet)
const LEVELS = [
	"res://scenes/bar1.tscn",
	"res://scenes/bar2.tscn",
	"res://scenes/bar3.tscn",
	"res://scenes/bar4.tscn",
	"res://scenes/alley1.tscn",
	"res://scenes/alley2.tscn",
	"res://scenes/alley3.tscn",
	"res://scenes/alley4.tscn",
	"res://scenes/roof1.tscn",
	"res://scenes/roof2.tscn",
	"res://scenes/roof3.tscn",
	"res://scenes/roof4.tscn",
]
# how long the scroll between levels takes, and how far it scrolls.
# 840 is one map's height (21 tiles), so the old bottom gate meets the new top gate
const SCROLL_TIME = 1.5
const SCROLL_DISTANCE = 840.0
# how fast you walk in to your start spot. if it's a long way the walk
# carries on after the scroll, and the level waits until you're there
const WALK_IN_SPEED = 300.0
# the noir color filter over the game (the HUD stays as it is). false turns it off.
# its settings are in noir_filter.tscn, and F7 flips it while you're testing
const NOIR_FILTER = false
# a thin light outline around enemies so they show up on a dark floor. false turns
# it off. its color is in outline.tscn, and F9 flips it while you're testing
const ENEMY_OUTLINES = true

# how often each drop shows up compared to the others
const DROPS = {
	"coin": 40,
	"coin5": 8,
	"life": 2,
	"coffee": 5,
	"hollow_points": 5,
	"flashbulb": 4,
	"fog": 4,
	"flare": 4,
	"trench_coat": 3,
	"whiskey": 3,
	"lucky_coin": 3,
	"ghost": 2,
	"lightning": 2,
}

var lives = START_LIVES
var coins = 0
var held_item = ""
# the gun you're carrying, see guns.gd. you keep it when you die
var gun = "revolver"

var filter = preload("res://scenes/noir_filter.tscn").instantiate()
var outlines = ENEMY_OUTLINES

func _ready():
	filter.visible = NOIR_FILTER
	add_child(filter)
	# testing shortcuts (F1 to F7, F9, F10), see debug_keys.gd. only when run from the editor
	if OS.is_debug_build():
		add_child(preload("res://scripts/debug_keys.gd").new())

func reset():
	lives = START_LIVES
	coins = 0
	held_item = ""
	gun = "revolver"

func game_over():
	get_tree().change_scene_to_file.call_deferred("res://scenes/game_over.tscn")

# a fresh run from the first level
func start():
	reset()
	get_tree().change_scene_to_file(LEVELS[0])

# where walking out of a level takes you. a level that isn't in the list
# (like a test copy) just plays again
func level_after(path):
	var i = LEVELS.find(path)
	if i == -1:
		return path
	return LEVELS[(i + 1) % LEVELS.size()]

# walking off the bottom: the old level slides up and away while the next one
# slides up into place and the player walks down onto it, like prairie king.
# climbing the ladder out (see climb_out in level.gd) it all goes the other way:
# the next level's above, it comes down and you come up through its bottom gate.
# lives here because the old level gets deleted halfway through
func scroll_to(scene, climbing = false):
	var tree = get_tree()
	var old = tree.current_scene
	var new = scene.instantiate()
	var level_name = new.name
	var way = -1.0 if climbing else 1.0

	# nothing moves, spawns or counts down until the scroll is done
	old.process_mode = Node.PROCESS_MODE_DISABLED
	new.process_mode = Node.PROCESS_MODE_DISABLED
	new.position.y = SCROLL_DISTANCE * way
	tree.root.add_child(new)

	old.get_node("HUD").visible = false

	# swap in the new level's player right where the old one is standing.
	# they walk in to wherever the Player sits in the new level's scene
	var old_player = old.get_node("Player")
	var player = new.get_node("Player")
	var start = player.position
	player.position = old_player.position - Vector2(0, SCROLL_DISTANCE * way)
	old_player.visible = false
	# the old level gets darker away from the player who's walking in, not the hidden one
	if old.has_node("Gloom"):
		old.get_node("Gloom").follow = player
	# over the black border tiles of both levels until they're in
	var z = player.z_index
	player.z_index = new.get_node("border").z_index + 1
	for sprite in [player.get_node("top"), player.get_node("bottom")]:
		sprite.process_mode = Node.PROCESS_MODE_ALWAYS
	player.get_node("bottom").play("walk")

	var tween = create_tween().set_parallel()
	tween.tween_property(old, "position:y", -SCROLL_DISTANCE * way, SCROLL_TIME)
	tween.tween_property(new, "position:y", 0.0, SCROLL_TIME)

	var walk = create_tween()
	var from = player.position
	for point in (new.climb_in(from, start) if climbing else new.walk_in(from, start)):
		walk.tween_callback(player.get_node("top").play.bind(facing(point - from)))
		walk.tween_property(player, "position", point, from.distance_to(point) / WALK_IN_SPEED)
		from = point
	await tween.finished

	# take the old level out first so the new one can have its proper name back
	tree.root.remove_child(old)
	old.queue_free()
	new.name = level_name
	tree.current_scene = new
	if walk.is_running():
		await walk.finished
	player.z_index = z
	for sprite in [player.get_node("top"), player.get_node("bottom")]:
		sprite.process_mode = Node.PROCESS_MODE_INHERIT
	new.process_mode = Node.PROCESS_MODE_INHERIT

# which way the player looks while walking in that direction
func facing(direction):
	if abs(direction.x) > abs(direction.y):
		return "right" if direction.x > 0 else "left"
	return "down" if direction.y > 0 else "up"

func random_drop():
	var total = 0
	for kind in DROPS:
		total += DROPS[kind]
	var roll = randi() % total
	for kind in DROPS:
		roll -= DROPS[kind]
		if roll < 0:
			return kind
