extends Area2D

@export var SPEED = 350
var damage = 1
# the gun sets these, see guns.gd. how far it goes before it's gone (0 is till
# it hits something), through every enemy, and once off a wall
var reach = 0.0
var pierce = false
var bounce = false
var travelled = 0.0

func _ready():
	# lights up round it on dark levels
	$PointLight2D.visible = get_parent().get("dark") == true

func _process(delta):
	$Sprite2D.rotation = -rotation
	var motion = Vector2(cos(self.rotation), sin(self.rotation)) * SPEED
	position += motion * delta
	travelled += SPEED * delta
	if reach > 0 and travelled >= reach:
		queue_free()

func _on_body_entered(body):
	if body.is_in_group("enemies"):
		if body.dead:
			return
		var health = body.health
		body.hit(damage)
		if pierce:
			return
		# hollow points keep going with whatever damage is left over
		damage -= health
		if damage > 0:
			return
	elif bounce:
		bounce = false
		var surface = wall_facing()
		if surface != Vector2.ZERO:
			rotation = Vector2.from_angle(rotation).bounce(surface).angle()
			return
	queue_free()

# which way the wall it's just hit faces, from a ray along the way it was going.
# it goes through you and the enemies to get to the wall
func wall_facing():
	var way = Vector2.from_angle(rotation)
	var ray = PhysicsRayQueryParameters2D.create(global_position - way * 30, global_position + way * 30, collision_mask)
	var skip: Array[RID] = []
	for i in 4:
		ray.exclude = skip
		var hit = get_world_2d().direct_space_state.intersect_ray(ray)
		if hit.is_empty():
			return Vector2.ZERO
		if not hit.collider is CharacterBody2D:
			return hit.normal
		skip.append(hit.rid)
	return Vector2.ZERO
