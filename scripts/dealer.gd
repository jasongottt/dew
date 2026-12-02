extends "res://scripts/shop.gd"

# the arms dealer on foot, for indoors where the van can't get in. once the
# level's cleared he walks in the left gate carrying a crate of gear, puts it
# down on van_column (the level gives him the way there) and sells from behind
# it. the buying is all the same as the van's, see shop.gd.
# top_speed is how fast he walks

# the tiles he walks along, the level fills it in
var path = []

func _ready():
	player = get_parent().get_node("Player")
	# so the doors open for him
	add_to_group("dealer")
	show_offers()

# he walks instead of driving, and goes round anything in the way
func drive(delta):
	if path.is_empty():
		park()
		return
	position = position.move_toward(path[0], top_speed * delta)
	if position == path[0]:
		path.pop_front()

# puts the crate down and gets behind it
func park():
	parked = true
	$Sprite.play("parked")
	$Dealer.visible = true
