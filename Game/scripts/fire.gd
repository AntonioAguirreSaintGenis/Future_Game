extends Area2D

@onready var animated_sprite = $AnimatedSprite2D
@onready var hitbox = $Hitbox
@onready var timer = $Timer
@onready var col = $CollisionShape2D
var spell_cast = false
var damage = 90
var offset = 50
var cost = 3
var on_floor = false


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	if spell_cast:
		if not on_floor:
			position.y += 1
		else:
			hitbox.hit(damage, 0)

func start_spell(player):
	visible = false
	spell_cast = true
	if not player.animated_sprite.flip_h:
		animated_sprite.flip_h = false
		animated_sprite.offset.x = offset
		hitbox.scale.x = 1
		col.scale.x = 1
		col.position.x = abs(col.position.x)
	else:
		animated_sprite.flip_h = true
		animated_sprite.offset.x = -offset
		hitbox.scale.x = -1
		col.scale.x = -1
		col.position.x = -abs(col.position.x)
	position.y = player.position.y
	position.x = player.position.x

func next():
	animated_sprite.play()
	timer.start(1.8)
	await timer.timeout
	queue_free()

func _on_body_entered(body):
	on_floor = true
	visible = true
	next()
