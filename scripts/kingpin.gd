extends "res://scripts/boss.gd"

# the kingpin, 3-4. he's behind his desk out on his roof terrace while his
# bodyguards come in the gates. down behind it your shots go over his head,
# so he can only be hit when he comes up to shoot. once a lot of bodyguards are
# all down he gets up and goes over to other cover, and the next lot come.
# where he takes cover is the level's Cover node: a Marker2D for each spot,
# just behind something you can shoot over. he starts at the first

# who comes when he sends for them. in more than once comes more often
@export var bodyguards: Array[PackedScene] = []

# how many in each lot, the last one over and over
const WAVES = [3, 4, 5]
# a bodyguard comes in this often until the lot's all in
const SEND_GAP = 0.8
# when you walk in he's up looking at you for this long
const INTRO_TIME = 1.5
# he stays down somewhere between these, then comes up
const DOWN_TIME = [1.2, 2.0]
# up and red, taking aim (you can hit him from now), then the burst
const AIM_TIME = 0.5
const AIM_COLOR = Color(2, 0.4, 0.4)
const SHOTS = 3
const SHOT_GAP = 0.12
const SHOT_SPEED = 260.0
const SPREAD = 6.0
# every third time up he sprays the whole terrace instead
const FAN = 7
const FAN_SPREAD = 40.0
# he stays up a moment after he's fired
const UP_TIME = 0.4
const RUN_SPEED = 150.0
# if something's stopped him getting to his cover, he gives up and is just there
const MAX_RUN = 4.0

var state = "intro"
var timer := INTRO_TIME
# his cover spots, in the level's own space
var spots = []
var spot := 0
var route = []
var run_time := 0.0
var rounds := 0
var shots_left := 0
var aim_direction := Vector2.ZERO
# this lot of bodyguards, by instance id (they get freed)
var guards = []
var waves_sent := 0
var to_send := 0
var send_time := 0.0

func _ready():
	super()
	var level = get_parent()
	if level.has_node("Cover"):
		for marker in level.get_node("Cover").get_children():
			spots.append(marker.position)
	if spots.is_empty():
		spots = [position]
	position = spots[0]
	take_cover()
	$AnimatedSprite2D.play("up")

func _physics_process(delta):
	if player == null or frozen():
		return
	send_guards(delta)
	if state == "run":
		run(delta)
		return
	# you've just come back, he keeps his head down a moment
	if idle_time > 0:
		idle_time -= delta
		if state != "down":
			duck()
		return

	timer -= delta
	match state:
		"intro":
			if timer <= 0:
				next_wave()
				duck()
		"down":
			if wave_down():
				leave()
			elif timer <= 0:
				# in the fog he can't see you to come up and shoot
				if lost():
					timer = randf_range(DOWN_TIME[0], DOWN_TIME[1])
				else:
					aim()
		"aim":
			if lost():
				duck()
				return
			aim_direction = global_position.direction_to(target())
			if timer <= 0:
				$AnimatedSprite2D.self_modulate = Color(1, 1, 1)
				rounds += 1
				if rounds % 3 == 0:
					fan()
					up()
				else:
					state = "fire"
					shots_left = SHOTS
					timer = 0.0
		"fire":
			if timer <= 0:
				var spread = deg_to_rad(randf_range(-SPREAD, SPREAD))
				fire(aim_direction.rotated(spread), SHOT_SPEED, 10.0)
				shots_left -= 1
				timer = SHOT_GAP
				if shots_left == 0:
					up()
		"up":
			if timer <= 0:
				duck()

# down behind his cover, your shots go over his head
func duck():
	state = "down"
	timer = randf_range(DOWN_TIME[0], DOWN_TIME[1])
	$AnimatedSprite2D.self_modulate = Color(1, 1, 1)
	$AnimatedSprite2D.play("down")
	set_collision_layer_value(2, false)

# up over it and taking aim, red like the gunsel
func aim():
	state = "aim"
	timer = AIM_TIME
	aim_direction = global_position.direction_to(target())
	$AnimatedSprite2D.self_modulate = AIM_COLOR
	$AnimatedSprite2D.play("up")
	set_collision_layer_value(2, true)

func up():
	state = "up"
	timer = UP_TIME

func fan():
	for i in FAN:
		var angle = lerp(-FAN_SPREAD, FAN_SPREAD, float(i) / (FAN - 1))
		fire(aim_direction.rotated(deg_to_rad(angle)), SHOT_SPEED, 10.0)

func next_wave():
	to_send = WAVES[min(waves_sent, WAVES.size() - 1)]
	waves_sent += 1
	guards = []
	send_time = 0.5

# one at a time, out of whichever gate's clear
func send_guards(delta):
	if to_send <= 0 or bodyguards.is_empty():
		return
	send_time -= delta
	if send_time > 0:
		return
	var spawner = get_parent().get_node("EnemySpawner")
	var free = []
	for gate in spawner.open_gates():
		for tile in gate:
			if spawner.is_free(spawner.tile_position(tile)):
				free.append(tile)
	# every gate's busy, try again in a moment
	if free.is_empty():
		return
	var guard = bodyguards.pick_random().instantiate()
	spawner.place(guard, spawner.tile_position(free.pick_random()))
	guards.append(guard.get_instance_id())
	to_send -= 1
	send_time = SEND_GAP

func wave_down():
	return to_send == 0 and guards.all(func(id): return not is_instance_id_valid(id))

# up and over to the cover furthest from you, the long way round anything in the way
func leave():
	var level = get_parent()
	var options = range(spots.size()).filter(func(i): return i != spot)
	if options.is_empty():
		next_wave()
		duck()
		return
	options.sort_custom(func(a, b): return level.to_global(spots[a]).distance_to(player.global_position) > level.to_global(spots[b]).distance_to(player.global_position))
	spot = options[0]
	give_up_cover()
	var to = level.to_global(spots[spot])
	route = []
	for cell in level.paths.get_id_path(level.cell_at(global_position), level.cell_at(to)).slice(1):
		route.append(level.tile_position(cell))
	if route.is_empty():
		route = [to]
	route[-1] = to
	run_time = 0.0
	state = "run"
	$AnimatedSprite2D.self_modulate = Color(1, 1, 1)
	$AnimatedSprite2D.play("walk")
	set_collision_layer_value(2, true)

func run(delta):
	run_time += delta
	var gap = global_position.distance_to(route[0])
	velocity = global_position.direction_to(route[0]) * min(RUN_SPEED, gap / delta)
	move_and_slide()
	if global_position.distance_to(route[0]) < 1:
		route.pop_front()
	if run_time > MAX_RUN:
		route = []
	if route.is_empty():
		velocity = Vector2.ZERO
		position = spots[spot]
		take_cover()
		next_wave()
		duck()

# the mob walk round him while he's in his spot
func take_cover():
	get_parent().paths.set_point_solid(get_parent().cell_at(global_position), true)

func give_up_cover():
	get_parent().paths.set_point_solid(get_parent().cell_at(global_position), false)

# you died and his bodyguards were all cleared away, so the same lot come again
func idle_for(seconds):
	super(seconds)
	if state == "run" or state == "intro":
		return
	to_send = WAVES[min(waves_sent - 1, WAVES.size() - 1)]
	guards = []
	send_time = seconds

# his bodyguards go down with him
func die(drop = true):
	if health > 0 or dead:
		return
	to_send = 0
	give_up_cover()
	for id in guards:
		if is_instance_id_valid(id):
			instance_from_id(id).die(false)
	super(drop)
