extends "res://scripts/boss.gd"

# the kingpin, 3-4. it's his roof terrace and he's the fight, up where you can
# hit him the whole time. everything he does he flashes red for first, like
# everyone else. he gets worse as he gets hurt (STAGES):
#   behind his desk: he paces behind it, firing bursts at you and spraying the
#     tommy gun across the terrace. shots go over the desk, yours and his
#   out from behind it: he vaults the desk, whistles up a couple of bodyguards,
#     and walks the terrace throwing dynamite between the bursts and the spray
#   the end: quicker, the spray goes there and back, and he throws two sticks
#     at a time with shrapnel in them
# the chimneys stop his shots, the desk and the planters don't.
# his desk is the level's Cover/Desk marker, he starts behind it

# who comes when he whistles. in more than once comes more often
@export var bodyguards: Array[PackedScene] = []
@export var dynamite_scene: PackedScene

# the next stage starts when his health's down to these fractions of it
const STAGES = [0.66, 0.33]
# what he does in each stage, round and round
const MOVES = [
	["burst", "burst", "spray"],
	["dynamite", "burst", "spray", "dynamite", "burst"],
	["spray", "dynamite", "burst", "dynamite"],
]
# after each one he stands a moment, then walks to his next spot.
# shorter and quicker each stage
const PAUSE = [0.8, 0.6, 0.35]
const WALK_SPEED = [80.0, 120.0, 160.0]
# when you walk in he's looking at you for this long
const INTRO_TIME = 1.5
# a burst: red this long, then a few shots at you
const AIM_TIME = 0.5
const SHOTS = 3
const SHOT_GAP = 0.12
const SHOT_SPEED = 260.0
const SPREAD = 6.0
# the spray: red a bit longer, then the tommy gun swept across this arc (in
# degrees) centred on you. close up you can step out of it, far off the gaps
# between the shots are wide enough to get through
const SPRAY_AIM = 0.7
const SPRAY_ARC = 100.0
const SPRAY_SHOTS = 13
const SPRAY_TIME = 0.8
const SPRAY_SPEED = 240.0
# dynamite: red this long, then he throws it where you are. in the last stage
# a second stick lands this far off the first, and they've shrapnel in them
const THROW_AIM = 0.4
const SECOND_STICK = 100.0
const SHRAPNEL = 6
# behind the desk he paces this far either side of the middle
const PACE = 40.0
# out on the terrace he walks between these, picking one not too near you
const SPOTS = [Vector2i(11, 4), Vector2i(17, 7), Vector2i(23, 4), Vector2i(11, 11), Vector2i(23, 11), Vector2i(14, 15), Vector2i(20, 15)]
const NEAREST = 160.0
# he gives up on a walk after this long, in case something's in his way
const MAX_WALK = 3.0
# how far he comes down over the desk when he vaults it, and how many he whistles up
const VAULT = 80.0
const GUARDS = 2
const SEND_GAP = 0.8

var state = "intro"
var timer := INTRO_TIME
var stage := 0
var moves_done := 0
var next_move = ""
# the middle of his desk, in the level's space
var desk := Vector2.ZERO
var pace_side := 1
var route = []
var shots_left := 0
var spray_shots := 0
var spray_side := 1
var aim_direction := Vector2.ZERO
# his bodyguards, by instance id (they get freed)
var guards = []
var to_send := 0
var send_time := 0.0

func _ready():
	super()
	var level = get_parent()
	if level.has_node("Cover/Desk"):
		position = level.get_node("Cover/Desk").position
	desk = position
	$AnimatedSprite2D.play("up")

func _physics_process(delta):
	if player == null or frozen():
		return
	send_guards(delta)
	if state == "vault":
		return
	# you've just come back, he gives you a moment
	if idle_time > 0:
		idle_time -= delta
		return

	timer -= delta
	match state:
		"intro", "pause":
			if timer <= 0:
				walk_on()
		"walk":
			walk(delta)
		"aim":
			# in the fog he can't see you to shoot
			if lost():
				stop()
				return
			aim_direction = global_position.direction_to(target())
			warn(aim_time() - timer)
			if timer <= 0:
				stop_warning()
				go()
		"burst":
			if timer <= 0:
				var spread = deg_to_rad(randf_range(-SPREAD, SPREAD))
				fire(aim_direction.rotated(spread), SHOT_SPEED, 10.0)
				shots_left -= 1
				timer = SHOT_GAP
				if shots_left == 0:
					stop()
		"spray":
			if timer <= 0:
				spray()

# stands a moment after doing something
func stop():
	stop_warning()
	velocity = Vector2.ZERO
	state = "pause"
	timer = PAUSE[stage]
	$AnimatedSprite2D.play("up")

# off to the other end of the desk, or out on the terrace somewhere not near you
func walk_on():
	if stage == 0:
		pace_side = -pace_side
		route = [get_parent().to_global(desk + Vector2(PACE * pace_side, 0))]
	else:
		route = route_to(pick_spot())
	state = "walk"
	timer = MAX_WALK
	$AnimatedSprite2D.play("walk")

# right onto each corner, so he doesn't cut it and catch on something
func walk(delta):
	var gap = global_position.distance_to(route[0])
	velocity = global_position.direction_to(route[0]) * min(WALK_SPEED[stage], gap / delta)
	move_and_slide()
	if global_position.distance_to(route[0]) < 1:
		route.pop_front()
	if route.is_empty() or timer <= 0:
		velocity = Vector2.ZERO
		aim()

# stops and flashes red for whatever he's doing next
func aim():
	next_move = MOVES[stage][moves_done % MOVES[stage].size()]
	moves_done += 1
	state = "aim"
	timer = aim_time()
	aim_direction = global_position.direction_to(target())
	warn(0.0)
	$AnimatedSprite2D.play("up")

func aim_time():
	return {"burst": AIM_TIME, "spray": SPRAY_AIM, "dynamite": THROW_AIM}[next_move]

func go():
	match next_move:
		"burst":
			state = "burst"
			shots_left = SHOTS
			timer = 0.0
		"spray":
			state = "spray"
			spray_shots = SPRAY_SHOTS * (2 if stage == 2 else 1)
			shots_left = spray_shots
			spray_side = [-1, 1].pick_random()
			timer = 0.0
		"dynamite":
			throw(target())
			if stage == 2:
				throw(target() + Vector2.RIGHT.rotated(randf() * TAU) * SECOND_STICK)
			stop()

# one shot of the spray. it sweeps the arc one way, and back in the last stage
func spray():
	var i = spray_shots - shots_left
	var along = float(i % SPRAY_SHOTS) / (SPRAY_SHOTS - 1)
	if i >= SPRAY_SHOTS:
		along = 1.0 - along
	var angle = lerp(-SPRAY_ARC / 2, SPRAY_ARC / 2, along) * spray_side
	fire(aim_direction.rotated(deg_to_rad(angle)), SPRAY_SPEED, 10.0)
	shots_left -= 1
	timer = SPRAY_TIME / (SPRAY_SHOTS - 1)
	if shots_left == 0:
		stop()

# a stick of dynamite (dynamite.tscn), somewhere on the terrace
func throw(at):
	var level = get_parent()
	var corner = level.tile_position(Vector2i(10, 3))
	var far_corner = level.tile_position(Vector2i(24, 17))
	var stick = dynamite_scene.instantiate()
	stick.from = level.to_local(global_position)
	stick.position = level.to_local(at.clamp(corner, far_corner))
	stick.shrapnel = SHRAPNEL if stage == 2 else 0
	level.add_child(stick)

func pick_spot():
	var level = get_parent()
	var options = []
	for tile in SPOTS:
		var spot = level.tile_position(tile)
		if spot.distance_to(player.global_position) >= NEAREST and spot.distance_to(global_position) > 10:
			if not level.paths.get_id_path(level.cell_at(global_position), tile).is_empty():
				options.append(spot)
	# they're all too near you, or he can't get to any, so he stays put
	if options.is_empty():
		return global_position
	return options.pick_random()

# the way to a spot round anything in the way, as the corners he turns at
func route_to(spot):
	var level = get_parent()
	var way = []
	for cell in level.paths.get_id_path(level.cell_at(global_position), level.cell_at(spot)).slice(1):
		way.append(level.tile_position(cell))
	if way.is_empty():
		way = [spot]
	way[-1] = spot
	return way

# hurt enough and he's into the next stage
func hit(damage):
	super(damage)
	if dead or health <= 0:
		return
	var reached = 0
	for fraction in STAGES:
		if health <= max_health * fraction:
			reached += 1
	if reached > stage:
		var was = stage
		stage = reached
		moves_done = 0
		if was == 0:
			vault()

# out from behind the desk: over it, and he whistles for help
func vault():
	stop_warning()
	velocity = Vector2.ZERO
	state = "vault"
	$AnimatedSprite2D.play("walk")
	var land = position + Vector2(0, VAULT)
	var tween = create_tween()
	tween.tween_property(self, "position", position + Vector2(0, -20), 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "position", land, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(whistle)

func whistle():
	to_send = GUARDS
	send_time = 0.0
	stop()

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

# you died and everything else was cleared away, he gives you a moment
func idle_for(seconds):
	super(seconds)
	if state != "vault":
		stop()

# his bodyguards go down with him, and his dynamite fizzles out
func die(drop = true):
	if health > 0 or dead:
		return
	to_send = 0
	get_tree().call_group("dynamite", "queue_free")
	for id in guards:
		if is_instance_id_valid(id):
			instance_from_id(id).die(false)
	super(drop)
