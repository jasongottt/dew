extends Node2D

# the arms dealer's van. once the level's cleared it drives in the left gate
# and parks (the level says where, see van_column in level.gd). walk up to the
# side door and press Space, left and right pick, Space buys. it stays till you leave.
# it sells guns, two you haven't got. buying one swaps it for yours (see guns.gd)
const Guns = preload("res://scripts/guns.gd")

@export var top_speed := 300.0
# how fast it slows down to park, and speeds up again if you were in the way
@export var braking := 260.0
# it stomps on the brakes this many times harder if you step out in front of it
const HARD_BRAKING = 4.0

# where it parks, and where the floor starts (it's hidden till it gets there).
# the level sets both
var stop := Vector2()
var gate_x := 0.0
var speed := 0.0
var parked := false
var at_door := false
var player: Node2D
var offers = []
var picked := 0
# the slots you've bought from this visit
var sold = []

func _ready():
	player = get_parent().get_node("Player")
	speed = top_speed
	# its headlights and the lamp at the door, on dark levels
	$Headlights.visible = get_parent().get("dark") == true
	$DoorLight.visible = $Headlights.visible
	$Curtain.global_position = Vector2(gate_x - $Curtain.size.x, global_position.y - $Curtain.size.y / 2)
	show_offers()

func _process(delta):
	if not parked:
		drive(delta)
		return
	# it's solid once it's parked, but not on top of you
	if $Body/CollisionShape2D.disabled and not footprint().intersects(player_box()):
		$Body/CollisionShape2D.set_deferred("disabled", false)

	player.shopping = at_door
	$Front/Prompt.visible = at_door and not $Front/Menu.visible
	if not at_door:
		return
	if Input.is_action_just_pressed("use"):
		if $Front/Menu.visible:
			buy()
		else:
			$Front/Menu.visible = true
	if $Front/Menu.visible:
		if Input.is_action_just_pressed("left"):
			picked = max(picked - 1, 0)
		if Input.is_action_just_pressed("right"):
			picked = min(picked + 1, offers.size() - 1)
		$Front/Menu/Pick.position.x = slots()[picked].position.x - $Front/Menu/Pick.size.x / 2

# slows down to stop right at its spot, and waits if you're standing in front of it
func drive(delta):
	var left = stop.x - position.x
	var most = min(top_speed, sqrt(2 * braking * max(left, 0)))
	if in_the_way():
		speed = move_toward(speed, 0, HARD_BRAKING * braking * delta)
	else:
		speed = move_toward(speed, most, braking * delta)
	position.x = min(position.x + speed * delta, stop.x)
	$Sprite.speed_scale = speed / top_speed
	if stop.x - position.x < 0.5:
		park()

func park():
	parked = true
	position.x = stop.x
	$Sprite.speed_scale = 1
	$Sprite.play("parked")
	$Dealer.visible = true
	$Curtain.queue_free()

# you're in front of it, closer than it needs to stop
func in_the_way():
	var box = footprint()
	var room = speed * speed / (2 * HARD_BRAKING * braking) + 10
	var ahead = Rect2(box.position.x + box.size.x / 2, box.position.y, box.size.x / 2 + room, box.size.y)
	return ahead.intersects(player_box())

# the same as the Body's collision shape
func footprint():
	var shape = $Body/CollisionShape2D
	var size = shape.shape.size
	return Rect2(global_position + shape.position - size / 2, size)

func player_box():
	return Rect2(player.global_position - Vector2(18, 18), Vector2(36, 38))

func slots():
	return [$Front/Menu/Item1, $Front/Menu/Item2]

# two different guns, never the revolver or the one you've got. picked once,
# when it turns up
func show_offers():
	var guns = Guns.ORDER.filter(func(gun): return gun != "revolver" and gun != Game.gun)
	guns.shuffle()
	offers = guns.slice(0, 2)
	var items = slots()
	for i in items.size():
		items[i].get_node("Sprite2D").texture = Guns.icon(offers[i])
		items[i].get_node("Price").text = str(price(offers[i]))

func price(gun):
	return Guns.stats(gun).price

# the gun's yours straight away and that slot's sold. the price flashes if you
# can't pay
func buy():
	if picked in sold:
		return
	var gun = offers[picked]
	var label = slots()[picked].get_node("Price")
	if Game.coins < price(gun):
		label.modulate = Color(1, 0.3, 0.3)
		create_tween().tween_property(label, "modulate", Color(1, 1, 1), 0.4)
		return
	Game.coins -= price(gun)
	Game.gun = gun
	player.show_gun()
	sold.append(picked)
	label.text = "SOLD"

func _on_door_body_entered(body):
	if body == player:
		at_door = true

func _on_door_body_exited(body):
	if body == player:
		at_door = false
		player.shopping = false
		$Front/Menu.visible = false
