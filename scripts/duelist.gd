extends "res://scripts/boss.gd"

# the rematch: two pistols, quicker on the draw
@export var second_fight := false

# the six places he dashes between
const SPOTS = [Vector2i(11, 5), Vector2i(17, 4), Vector2i(23, 5), Vector2i(11, 15), Vector2i(17, 16), Vector2i(23, 15)]
const DASH_SPEED = 500.0
# he gives up on a dash after this long, in case something's in his way
const MAX_DASH = 2.0
# before each dash he stands a moment showing the way he'll go (DashLine)
const DASH_WARN = 0.6
const SHOTS = 3
const SHOT_GAP = 0.15
const FOLLOW_COLOR = Color(1, 0.2, 0.2, 0.8)
const LOCKED_COLOR = Color(1, 1, 1, 1)
# on a level with a stage he starts up there playing the sax (play_solo).
# how long he plays, how often a note comes off the horn, and how far down
# he lands when he jumps off into the fight
const SOLO_TIME = 3.0
const NOTE_GAP = 0.45
const JUMP_DROP = 120.0
# a note floats up one art pixel at a time, this many, then it's gone
const NOTE_RISE = 12
const NOTE_STEP = 0.1

var state = "dash"
var dash_to := Vector2.ZERO
# the corners he turns at on the way to dash_to, the last one is dash_to
var route = []
var timer := 0.0
var rounds := 0
var side := 1
var directions = []
var shots_left := 0
var note_time := 0.0

func _ready():
	super()
	pick_spot()
	# in the dark his lines go over it, like his shots do, so you can still see them
	if get_parent().get("dark") == true:
		for line in [$Line1, $Line2, $DashLine]:
			line.z_index = 31

func _physics_process(delta):
	if player == null or frozen():
		return
	if idle_time > 0:
		idle_time -= delta
		hide_lines()
		# a fresh dash once you're back, with its warning
		state = "pause"
		timer = 0.0
		return
	# up on the stage until the solo's done or you shoot him
	if state == "solo":
		solo(delta)
		return
	if state == "jump":
		return
	# can't find you in the fog, wanders like everyone else
	if lost():
		hide_lines()
		state = "pause"
		timer = 0.0
		super(delta)
		return

	timer -= delta
	match state:
		"warn":
			if timer <= 0:
				state = "dash"
				timer = 0.0
		"dash":
			# right onto each corner, so he doesn't cut it and catch on something
			var gap = global_position.distance_to(route[0])
			velocity = global_position.direction_to(route[0]) * min(DASH_SPEED, gap / delta)
			move_and_slide()
			if global_position.distance_to(route[0]) < 1:
				route.pop_front()
			if not route.is_empty() and timer > -MAX_DASH:
				show_route()
			else:
				velocity = Vector2.ZERO
				hide_lines()
				side = [-1, 1].pick_random()
				state = "aim"
				timer = 0.4 if second_fight else 0.5
				aim()
		"aim":
			aim()
			if timer <= 0:
				state = "locked"
				timer = 0.3 if second_fight else 0.4
				for line in lines():
					line.default_color = LOCKED_COLOR
		"locked":
			if timer <= 0:
				rounds += 1
				if rounds % 3 == 0:
					fan()
					end_round()
				else:
					state = "shoot"
					shots_left = SHOTS
					timer = 0.0
		"shoot":
			if timer <= 0:
				for direction in directions:
					fire(direction, shot_speed())
				shots_left -= 1
				timer = SHOT_GAP
				if shots_left == 0:
					end_round()
		"pause":
			if timer <= 0:
				pick_spot()

# follows you with the line(s) until it locks
func aim():
	var direction = global_position.direction_to(target())
	directions = [direction]
	if second_fight:
		# the second gun covers the side you'd dodge to
		directions.append(direction.rotated(deg_to_rad(30) * side))
	var all_lines = lines()
	for i in all_lines.size():
		all_lines[i].visible = true
		all_lines[i].default_color = FOLLOW_COLOR
		all_lines[i].points = [Vector2.ZERO, to_local(wall_in(directions[i]))]

# where a shot that way stops, so the line stops there too. it looks for what
# his bullets hit (their collision_mask in enemyBullet.tscn): walls, not tables
# or the gap. and not you, the line goes on past you to the wall
func wall_in(direction):
	var far = global_position + direction * 2000
	var ray = PhysicsRayQueryParameters2D.create(global_position, far, 4, [player.get_rid()])
	var hit = get_world_2d().direct_space_state.intersect_ray(ray)
	return hit.position if hit else far

# fanning the hammer every third round
func fan():
	var count = 7 if second_fight else 5
	var spread = 45.0 if second_fight else 30.0
	for i in count:
		var angle = lerp(-spread, spread, float(i) / (count - 1))
		fire(directions[0].rotated(deg_to_rad(angle)), shot_speed())

func end_round():
	hide_lines()
	pick_spot()

# the level calls this when there's a Stage marker to put him on
func play_solo():
	state = "solo"
	timer = SOLO_TIME
	hide_lines()
	note_time = 0.0
	$AnimatedSprite2D.play("sax")
	# so he's playing while you walk in
	$AnimatedSprite2D.process_mode = Node.PROCESS_MODE_ALWAYS

func solo(delta):
	timer -= delta
	note_time -= delta
	if note_time <= 0:
		note_time = NOTE_GAP
		play_note()
	if timer <= 0:
		jump_down()

# a note off the horn. it goes in the level so it doesn't follow him
func play_note():
	var note = $Note.duplicate()
	note.visible = true
	note.scale = scale
	note.position = position + $Note.position * scale
	get_parent().add_child(note)
	var tween = note.create_tween()
	for i in NOTE_RISE:
		tween.tween_interval(NOTE_STEP)
		# up a pixel, and drifting right a pixel every third one
		var step = Vector2(1 if i % 3 == 2 else 0, -1) * scale
		tween.tween_property(note, "position", step, 0.0).as_relative()
	tween.tween_callback(note.queue_free)

# shooting him cuts the solo short
func hit(damage):
	super(damage)
	if state == "solo" and not dead:
		jump_down()

# off the front of the stage, then the fight's on
func jump_down():
	state = "jump"
	$AnimatedSprite2D.process_mode = Node.PROCESS_MODE_INHERIT
	$AnimatedSprite2D.play("walk")
	var land = position + Vector2(0, JUMP_DROP)
	var tween = create_tween()
	tween.tween_property(self, "position", position + Vector2(0, -20), 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "position", land, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(pick_spot)

func pick_spot():
	var level = get_parent()
	# not one with something on it, or that he can't get to
	var open = SPOTS.filter(func(tile): return not level.paths.get_id_path(level.cell_at(global_position), tile).is_empty())
	var options = []
	for tile in open:
		var spot = level.tile_position(tile)
		if spot.distance_to(player.global_position) >= 120 and spot.distance_to(global_position) > 10:
			options.append(spot)
	# they're all too near you, so any of them
	if options.is_empty():
		options = open.map(func(tile): return level.tile_position(tile))
	# nowhere he can get to, so he stays put
	if options.is_empty():
		options = [global_position]
	dash_to = options.pick_random()
	route = route_to(dash_to)
	state = "warn"
	timer = DASH_WARN
	show_route()

# the way to a spot round anything in the way, as the corners he turns at
func route_to(spot):
	var level = get_parent()
	var cells = level.paths.get_id_path(level.cell_at(global_position), level.cell_at(spot))
	var corners = []
	var from = global_position
	var i = 1
	while i < cells.size():
		# the furthest tile along that he can get to in a straight line
		var j = cells.size() - 1
		while j > i and not can_dash(from, level.tile_position(cells[j])):
			j -= 1
		from = level.tile_position(cells[j])
		corners.append(from)
		i = j + 1
	# no way round (or he's already there), so straight at it
	if corners.is_empty():
		return [spot]
	corners[-1] = spot
	return corners

# whether he can dash straight from one point to another without catching on
# anything. you don't count, he's happy to run you over
func can_dash(from, to):
	add_collision_exception_with(player)
	var blocked = test_move(Transform2D(0, scale, 0, from), to - from)
	remove_collision_exception_with(player)
	return not blocked

# the way he's dashing, from where he is now
func show_route():
	$DashLine.points = [Vector2.ZERO] + route.map(func(point): return to_local(point))
	$DashLine.visible = true

func shot_speed():
	return 360.0 if second_fight else 300.0

func lines():
	return [$Line1, $Line2] if second_fight else [$Line1]

func hide_lines():
	$Line1.visible = false
	$Line2.visible = false
	$DashLine.visible = false
