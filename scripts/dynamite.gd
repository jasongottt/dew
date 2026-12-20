extends Node2D

# a stick of dynamite the kingpin throws. it sits on the spot it's going to land
# and the stick flies in from "from", so its reach is marked out on the floor
# from the moment he throws it. once it's down it flashes red like everyone does
# before they shoot, then it goes off: you're hit if you're inside the mark, so
# is anyone of his, and if he's put shrapnel in it that flies out all round

@export var shrapnel_scene: PackedScene

# how long it's in the air, how high it goes, how long it sits there lit
const FLIGHT = 0.6
const HEIGHT = 40.0
const FUSE = 1.0
# how far it reaches. blast.png is the same size (40 across at 2.5)
const REACH = 50.0
const SHRAPNEL_SPEED = 170.0
# one art pixel on screen. the mark and the stick stay on the art pixels
const PIXEL = 2.5
# the mark's the bullets' red. on while it's in the air, then flashing on and
# off like the warning in basic_enemy.gd, the stick too
const MARK_RED = Color(0.92, 0.25, 0.25)
const WARN_RED = Color(2, 0.4, 0.4)
const WARN_BLINK = 0.1

# where he threw it from, in the level's space
var from := Vector2.ZERO
var shrapnel := 0
var time := 0.0
var gone_off := false

func _ready():
	var corner = get_parent().get_node("floor").position
	position = corner + ((position - corner) / PIXEL).round() * PIXEL
	_process(0.0)

func _process(delta):
	if gone_off:
		return
	# hangs in the air, or doesn't go off, while the flashbulb has everyone frozen
	var player = get_parent().get_node_or_null("Player")
	if player and player.has_effect("flashbulb"):
		return
	time += delta
	if time < FLIGHT:
		var t = time / FLIGHT
		var spot = (from - position) * (1 - t) + Vector2(0, -sin(t * PI) * HEIGHT)
		$Stick.position = (spot / PIXEL).round() * PIXEL
	else:
		if $Stick.animation != "lit":
			$Stick.position = Vector2.ZERO
			$Stick.play("lit")
		$Stick.self_modulate = WARN_RED if flash_on() else Color(1, 1, 1)
	if time >= FLIGHT + FUSE:
		go_off()
	queue_redraw()

func flash_on():
	return int((time - FLIGHT) / WARN_BLINK) % 2 == 0

# its reach, a dotted ring of art pixels
func _draw():
	if gone_off or (time >= FLIGHT and not flash_on()):
		return
	var r = int(REACH / PIXEL)
	for j in range(-r - 1, r + 1):
		for i in range(-r - 1, r + 1):
			if posmod(i + j, 2) == 0 and absf(Vector2(i + 0.5, j + 0.5).length() - r) < 0.5:
				draw_rect(Rect2(Vector2(i, j) * PIXEL, Vector2(PIXEL, PIXEL)), MARK_RED)

func go_off():
	gone_off = true
	queue_redraw()
	$Stick.visible = false
	$Blast.visible = true
	$Blast.play("boom")
	$Blast.animation_finished.connect(queue_free)
	var player = get_parent().get_node_or_null("Player")
	if player and global_position.distance_to(player.global_position) < REACH:
		player.take_hit()
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy.is_in_group("bosses") and global_position.distance_to(enemy.global_position) < REACH:
			enemy.die(false)
	var turn = randf() * TAU
	for i in shrapnel:
		var bullet = shrapnel_scene.instantiate()
		bullet.direction = Vector2.RIGHT.rotated(turn + TAU * i / shrapnel)
		bullet.speed = SHRAPNEL_SPEED
		bullet.global_position = global_position
		get_parent().add_child(bullet)
