extends CanvasLayer

const Guns = preload("res://scripts/guns.gd")

func _process(_delta):
	var level = get_parent()
	var player = level.get_node("Player")
	# the top bar is the clock, or the boss's health in a boss fight
	var boss_fight = level.boss_scene != null
	var bar = max(level.time_left, 0) / level.wave_time
	if boss_fight:
		bar = 0.0
		if is_instance_valid(level.boss):
			bar = max(level.boss.health, 0) / float(level.boss.max_health)
	$Clock.visible = not boss_fight
	$TimeBar/Time.visible = not boss_fight
	$TimeBar/Boss.visible = boss_fight
	# it goes down a whole art pixel at a time. the frame's edges are 2 wide
	var fill = $TimeBar/Boss if boss_fight else $TimeBar/Time
	fill.size.x = floor(($TimeBar.size.x - 4) * min(bar, 1.0))
	$Whiteout.color.a = player.whiteout
	$Fog.visible = player.has_effect("fog")
	$Fog.material.set_shader_parameter("center", player.global_position)
	$Lives/Count.text = "x" + str(Game.lives)
	$Coins/Count.text = "x" + str(Game.coins)
	if Game.held_item == "":
		$Item/Icon.texture = null
	else:
		$Item/Icon.texture = load("res://sprites/items/%s.png" % Game.held_item)
	# the gun you've got, under your coins
	$Gun.texture = Guns.icon(Game.gun)

	if Input.is_action_just_pressed("pause") and not level.frozen:
		get_tree().paused = not get_tree().paused
		$Paused.visible = get_tree().paused
